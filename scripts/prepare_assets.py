"""Writes game/assets from the sources: the trees, the grass, the zebra and the two skies.

Run it from the repository root, after `git submodule update --init`:

    python3 scripts/prepare_assets.py

- The conifers and the grass are Quaternius's (CC0), as Rocco's village example
  ships them. The bark textures there are 2048 pixels square; they are cut to
  512 here, which takes each tree from 8 MB to well under 1 MB.
- The zebra is Quaternius's Farm Animals pack (CC0), as threejsfundamentals
  converted it to glTF. source/zebra holds the .gltf and .bin; this packs them
  into one .glb, the form Rocco loads.
- The skies are painted here: a late-afternoon sky and a dusk sky, each six
  PNG faces, with a far mountain range low in the north. The game cross-fades
  them with `sky_blend` as the sun drops.

It needs numpy and Pillow.
"""

import io
import json
import math
import os
import struct

import numpy as np
from PIL import Image

VILLAGE = "rocco-engine/examples/village/assets/meshes"
OUT = "game/assets"
TREES = ["Pine_1", "Pine_3", "Pine_5"]
GRASS = ["Grass_Common_Tall", "Grass_Wispy_Tall", "Grass_Common_Short"]
BARK_SIDE = 512
SKY_SIDE = 512

# The direction toward the setting sun, in the world: ahead of the walker (-z)
# and a little to the right (+x). game/Sky.roc keeps the same azimuth.
SUN_AZIMUTH = (0.35, -1.0)


def read_glb(path):
    data = open(path, "rb").read()
    json_len = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + json_len])
    at = 20 + json_len
    bin_len = struct.unpack_from("<I", data, at)[0]
    return doc, bytearray(data[at + 8:at + 8 + bin_len])


def write_glb(path, doc, chunks):
    """chunks holds each bufferView's bytes, in order. Each starts on a 4-byte boundary."""
    blob = bytearray()
    for i, chunk in enumerate(chunks):
        blob += b"\0" * (-len(blob) % 4)
        doc["bufferViews"][i]["byteOffset"] = len(blob)
        doc["bufferViews"][i]["byteLength"] = len(chunk)
        doc["bufferViews"][i]["buffer"] = 0
        blob += chunk
    blob += b"\0" * (-len(blob) % 4)
    doc["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(blob)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + blob)


def view_bytes(doc, blob, view):
    v = doc["bufferViews"][view]
    start = v.get("byteOffset", 0)
    return bytes(blob[start:start + v["byteLength"]])


def shrink_png(data, side):
    image = Image.open(io.BytesIO(data))
    if max(image.size) <= side:
        return data
    image = image.resize((side, side), Image.LANCZOS)
    out = io.BytesIO()
    image.save(out, format="PNG", optimize=True)
    return out.getvalue()


def prepare_tree(name):
    doc, blob = read_glb(os.path.join(VILLAGE, name + ".glb"))
    chunks = [view_bytes(doc, blob, i) for i in range(len(doc["bufferViews"]))]
    for image in doc.get("images", []):
        chunks[image["bufferView"]] = shrink_png(chunks[image["bufferView"]], BARK_SIDE)
    write_glb(os.path.join(OUT, "meshes", name + ".glb"), doc, chunks)


def copy_mesh(name):
    data = open(os.path.join(VILLAGE, name + ".glb"), "rb").read()
    open(os.path.join(OUT, "meshes", name + ".glb"), "wb").write(data)


def prepare_zebra():
    doc = json.load(open("source/zebra/Zebra.gltf"))
    blob = open("source/zebra/" + doc["buffers"][0]["uri"], "rb").read()
    chunks = [view_bytes(doc, blob, i) for i in range(len(doc["bufferViews"]))]
    write_glb(os.path.join(OUT, "meshes", "Zebra.glb"), doc, chunks)


# The face directions match engine/shaders/basic.glsl's face_direction: u runs
# across each face and v down it, both from -1 to 1.
def face_directions(face, side):
    t = (np.arange(side) + 0.5) / side * 2.0 - 1.0
    u, v = np.meshgrid(t, t)
    one = np.ones_like(u)
    d = {
        "px": (one, -v, -u),
        "nx": (-one, -v, u),
        "py": (u, one, v),
        "ny": (u, -one, -v),
        "pz": (u, -v, one),
        "nz": (-u, -v, -one),
    }[face]
    d = np.stack(d, axis=-1)
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def value_noise(x, seed):
    """Smooth 1D noise over x, from 0 to 1."""
    i = np.floor(x)
    f = x - i
    def hash_(n):
        return np.modf(np.sin(n * 127.1 + seed * 311.7) * 43758.5453)[0] % 1.0
    a, b = hash_(i), hash_(i + 1.0)
    f = f * f * (3.0 - 2.0 * f)
    return a + (b - a) * f


def ridge(azimuth):
    """The mountain top's elevation (radians) at an azimuth, 0 where there are none."""
    # The range stands to the walker's left (-x), the "north" of Safari's map.
    left = np.cos(azimuth + math.pi / 2)
    present = np.clip((left + 0.2) / 0.6, 0.0, 1.0)
    x = azimuth * 9.0
    height = 0.6 * value_noise(x, 1.0) + 0.3 * value_noise(x * 2.7, 2.0) + 0.1 * value_noise(x * 7.9, 3.0)
    return present * (0.015 + 0.11 * height ** 1.6)


def srgb(linear):
    linear = np.clip(linear, 0.0, 1.0)
    return np.where(linear <= 0.0031308, linear * 12.92, 1.055 * np.power(linear, 1 / 2.4) - 0.055)


SKIES = {
    "afternoon": {
        "zenith": (0.07, 0.22, 0.68),
        "horizon": (0.48, 0.60, 0.80),
        "sun_glow": (1.00, 0.80, 0.52),
        "ground": (0.16, 0.15, 0.12),
        "mountain": (0.26, 0.34, 0.52),
        "snow": (0.88, 0.88, 0.90),
    },
    "dusk": {
        "zenith": (0.025, 0.03, 0.10),
        "horizon": (0.30, 0.15, 0.17),
        "sun_glow": (0.95, 0.36, 0.10),
        "ground": (0.03, 0.025, 0.03),
        "mountain": (0.09, 0.07, 0.12),
        "snow": (0.40, 0.26, 0.30),
    },
}


def paint_sky(colours, d):
    elevation = np.arcsin(np.clip(d[..., 1], -1.0, 1.0))
    azimuth = np.arctan2(d[..., 0], -d[..., 2])
    sun_az = math.atan2(SUN_AZIMUTH[0], -SUN_AZIMUTH[1])
    up = np.clip(elevation / (math.pi / 2), 0.0, 1.0)[..., None]
    zenith, horizon = np.array(colours["zenith"]), np.array(colours["horizon"])
    sky = horizon + (zenith - horizon) * np.power(up, 0.45)
    toward_sun = (np.cos(azimuth - sun_az) * 0.5 + 0.5)[..., None]
    glow = np.power(toward_sun, 6.0) * np.exp(-np.clip(elevation, 0.0, None) / 0.25)[..., None]
    sky = sky + (np.array(colours["sun_glow"]) - sky) * np.clip(glow, 0.0, 1.0) * 0.85
    below = elevation < 0.0
    ground = np.array(colours["ground"])
    sky = np.where(below[..., None], ground + (horizon - ground) * np.exp(elevation / 0.05)[..., None], sky)
    # Each edge fades over a few thousandths of a radian, so it doesn't stair-step.
    top = ridge(azimuth)
    edge = 0.003
    mountain = np.clip((top - elevation) / edge, 0.0, 1.0) * (elevation >= 0.0)
    snow_line = np.maximum(top * 0.78, 0.055)
    snow = np.clip((elevation - snow_line) / edge, 0.0, 1.0) * mountain
    sky = sky + (np.array(colours["mountain"]) - sky) * mountain[..., None]
    sky = sky + (np.array(colours["snow"]) - sky) * snow[..., None]
    return sky


def prepare_sky(name, colours):
    folder = os.path.join(OUT, "sky", name)
    os.makedirs(folder, exist_ok=True)
    for face in ["px", "nx", "py", "ny", "pz", "nz"]:
        linear = paint_sky(colours, face_directions(face, SKY_SIDE))
        pixels = (srgb(linear) * 255.0 + 0.5).astype(np.uint8)
        Image.fromarray(pixels, "RGB").save(os.path.join(folder, face + ".png"), optimize=True)


def main():
    os.makedirs(os.path.join(OUT, "meshes"), exist_ok=True)
    for name in TREES:
        prepare_tree(name)
    for name in GRASS:
        copy_mesh(name)
    prepare_zebra()
    for name, colours in SKIES.items():
        prepare_sky(name, colours)


if __name__ == "__main__":
    main()
