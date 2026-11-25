"""Writes the Roost's two cigarette smoke sprites: game/assets/images/smoke.png,
the thin wisp off a cigarette's tip, and game/assets/images/puff.png, the
round puff a smoker breathes out.

Run it from the repository root:

    python3 scripts/prepare_smoke.py

Each sprite is painted here, white with the shape in its alpha, so an
Emitter's colours tint it. The wisp is two thin strands that curl up the
middle, fuller toward the top, broken up by a little value noise, and faded
to nothing at every edge so no square shows. The puff is a soft round
cloud: a few overlapping lobes whose edge frays a little with the noise,
densest a little off its middle and thinning to nothing well inside the
square, so a clump of them reads as a breath of smoke, rounded, not a disc. It is made the way Rocco's village
example makes its chimney smoke (rocco-engine/examples/village/source/
prepare_effects.py): a PNG written by hand, with only Python's standard
library, so the same bytes come out every time.
"""

import math
import os
import struct
import zlib

OUT = "game/assets/images/smoke.png"
PUFF_OUT = "game/assets/images/puff.png"
SIDE = 128


def png(path, side, alpha):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    rows = bytearray()
    for row in range(side):
        rows.append(0)
        for col in range(side):
            # x across, y up, each from -1 to 1 over the image.
            x = (col + 0.5) / side * 2 - 1
            y = 1 - (row + 0.5) / side * 2
            opacity = max(0.0, min(1.0, alpha(x, y)))
            rows.extend((255, 255, 255, round(opacity * 255)))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", side, side, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b""))


def lattice(i, j):
    """A fixed pseudo-random value from 0 to 1 at each whole point."""
    n = (i * 374761393 + j * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF


def noise(x, y):
    """Smooth value noise, about one bump a unit."""
    i, j = math.floor(x), math.floor(y)
    fx, fy = x - i, y - j
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    top = lattice(i, j) + (lattice(i + 1, j) - lattice(i, j)) * sx
    bottom = lattice(i, j + 1) + (lattice(i + 1, j + 1) - lattice(i, j + 1)) * sx
    return top + (bottom - top) * sy


def strand(x, y, sway, phase, width):
    """One curling strand: its centre line wanders across as it climbs."""
    centre = sway * math.sin(2.4 * y + phase) + 0.35 * sway * math.sin(5.3 * y + 2 * phase)
    across = (x - centre) / (width * (1.0 + 0.6 * (y + 1) / 2))
    return math.exp(-across * across)


def smoke(x, y):
    body = strand(x, y, 0.2, 0.4, 0.17) + 0.55 * strand(x, y, 0.28, 2.3, 0.11)
    broken = 0.55 + 0.45 * noise(3.0 * x + 7.0, 4.0 * y + 3.0) + 0.2 * (noise(7.0 * x, 9.0 * y + 11.0) - 0.5)
    ends = max(0.0, 1 - y * y) ** 1.2
    edge = max(0.0, 1 - x * x) ** 1.5
    return 0.85 * body * broken * ends * edge


# The puff's lobes: each a centre and a radius, in the image's -1 to 1.
LOBES = [(0.0, 0.0, 0.5), (-0.24, 0.12, 0.34), (0.22, 0.16, 0.32), (0.06, -0.22, 0.3), (-0.12, 0.3, 0.26)]


def puff(x, y):
    # A soft union of the lobes, each a Gaussian.
    density = 0.0
    for cx, cy, r in LOBES:
        dx, dy = (x - cx) / r, (y - cy) / r
        density = max(density, math.exp(-1.4 * (dx * dx + dy * dy)))
    # The edge frays: the noise eats into the thin outer part most.
    fray = 0.7 + 0.3 * noise(4.0 * x + 13.0, 4.0 * y + 5.0) + 0.15 * (noise(9.0 * x + 2.0, 9.0 * y) - 0.5)
    shaped = max(0.0, density * fray - 0.08) / 0.92
    reach = math.sqrt(x * x + y * y)
    edge = max(0.0, 1 - reach * reach) ** 2
    return 0.8 * shaped * edge


if __name__ == "__main__":
    png(OUT, SIDE, smoke)
    png(PUFF_OUT, SIDE, puff)
