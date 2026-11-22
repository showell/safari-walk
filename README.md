# Safari Walk

A jog down a straight dirt road across a dry savanna at golden hour,
built on [Rocco](https://github.com/Pixelsprout/rocco-engine), Braeden
Foster's 3D engine whose games are written in Roc. It is a spike: it tries
the look that a 3D [Safari](https://github.com/showell/roc-apps/tree/master/canvas_apps/safari)
could have, not its story.

The walk starts as soon as the page shows it, with no key or click. As you
walk, the sun sets ahead of you. The sky blends from late afternoon to dusk,
the light turns orange, the shadows of the conifers stretch across the road,
and haze in the horizon's colour softens the far trees and the mountains.
Grass bends in the wind, a zebra walks across the road ahead about ten
seconds in and another at sunset, and three broadcast towers stand along the
way: a guyed mast beside the road, a self-supporting tower with microwave
dishes farther on, and a tall mast far ahead against the sunset. Each is a
red and white steel lattice whose aviation lamps blink and bloom at the top
and down its legs. The walker jogs at 4 metres a second, so one walk down
the 400 m road takes 100 seconds; at its end the picture fades to black and
the walk starts again in the afternoon. It plays no sound.

The code was written by AI agents (Claude), under Steve Howell's supervision.

## Running it

The page needs WebGPU: Chrome or Edge, Safari 26, or Firefox 141 or later on
Windows (Firefox on Apple Silicon Macs too; on Linux, only with
`dom.webgpu.enabled` set). It has to be served from `https://` or from
`localhost`; plain `http://` to another host gets no WebGPU.

| Key | What it does |
| --- | --- |
| 1, 2, 3 | Jump to the first zebra's crossing, sunset and dusk |
| 4 | Jump to the near radio mast |
| Space | Stop walking, or walk on |
| F | Show or hide the frame rate (frames in the last second, and the longest) |

## Building

Rocco is the submodule `rocco-engine`, on the `firefox-fixes` branch of
[showell/rocco-engine](https://github.com/showell/rocco-engine), Braeden's
main plus two fixes that let the sky blend run in Firefox, one that leaves
the compiled shader sources out of the page, and one that opens the audio
device only when a game first plays a sound (so this page, which plays none,
makes no AudioContext and draws no browser warning).

1. `git submodule update --init --recursive`
2. Install Rocco's pinned tools once, from `rocco-engine/`:
   `sh scripts/toolchain.sh install` and `sh scripts/toolchain.sh install-emsdk`
   (Odin, Roc `0.1.0-rc1`, emscripten).
3. Build the web host: `shale scripts/build_web_host.shale`.
4. Build the page: `shale scripts/build_web.shale`. It writes `build/web/`,
   a static folder, and a zip of it.

`scripts/prepare_assets.py` remakes `game/assets/` (the trees, the grass, the
zebra and the two skies) from the sources; it needs numpy and Pillow. The
built assets are committed, so a build doesn't need it.

The towers are this repository's own: `scripts/tower/make_towers.roc`, a Roc
program on Shale's Roc platform, builds each from a few numbers (height, face
widths, taper, section height, member sizes, bracing, guy levels, lamp
levels, dishes, panels) and writes it as a GLB with four materials: red
paint, white paint, grey steel and the lamps, which the game makes glow by
that slot. `shale scripts/make_towers.shale` remakes
`game/assets/meshes/RadioMast.glb` and `RadioTower.glb`, and
`shale scripts/make_towers.shale check=1` fails if either is stale. They need
the shale checkout beside this one and `xxd`, since the platform writes text
and the program writes each GLB as hex.

`shale scripts/capture_frames.shale label=NAME` loads the page in headless
Firefox 160 with WebGPU forced on. It times the load by phase (the downloads,
the wasm compile, the WebGPU calls, the first frame), then saves a frame at
each of `moments=` (seconds after the first frame) with how much the picture
changed since the last. `probe=capture` presses 4, 1, 2 and 3 instead and saves
two frames of each moment, 2.5 s apart so the aviation lamps show on and off,
with its frame times, then presses F and records what the frame-rate readout
says. `web=` loads another page folder than `build/web`. The box has no GPU, so Firefox
draws on Mesa's software Vulkan at about one frame a second, and the walk's
clock, which takes at most a quarter second a frame, runs slowly there.

`game/web/index.html` is the page: Rocco's own, plus a loading line that
names the stage (the download, the engine preparing the trees and the sky's
light, the GPU readying its shaders) and stays up until frames come steadily.

## Layout

| Module | What it holds |
| --- | --- |
| `game/main.roc` | the Model, the keys, and the Scene each step |
| `game/Walk.roc` | the walker: pace, the bobbing eye, the fade at each end of the road |
| `game/Daylight.roc` | the sun's height over the walk, the lights, sky blend, fog, bloom and the sun's disc |
| `game/Roadside.roc` | the ground and road, the conifers and grass (repeating every 200 m of road, so a longer road costs no more draws), and the towers |
| `game/Zebra.roc` | the two zebras' crossings |
| `game/Assets.roc` | the Pack and the ids `loaded` finds |
| `game/Ground.roc`, `game/Grass.roc` | generated by Rocco's shader tools from `game/shaders.json` |
| `game/shaders/` | the ground's Surface shader, and the grass's wind, surface and lighting hooks |

## Credits

| Asset | Source | Licence |
| --- | --- | --- |
| Conifers (`Pine_1`, `Pine_3`, `Pine_5`) and grass (`Grass_Common_Tall`, `Grass_Wispy_Tall`, `Grass_Common_Short`) | [Quaternius](https://quaternius.com), as Rocco's village example ships them (`rocco-engine/examples/village`); bark textures cut to 512 pixels here | CC0 1.0 |
| Zebra, with its Walk, WalkSlow, Idle, Jump and Death clips | Quaternius's [Farm Animals pack](https://opengameart.org/content/lowpoly-animated-farm-animal-pack), in the glTF conversion from [threejsfundamentals](https://github.com/gfxfundamentals/threejsfundamentals/tree/master/threejs/resources/models/animals); `source/zebra/` holds it and the pack's licence | CC0 1.0 |
| Skies, ground and road | painted by `scripts/prepare_assets.py` and `game/shaders/ground.frag.glsl` | this repository's |
| Radio mast and tower | built by `scripts/tower/make_towers.roc` | this repository's |
| Grass wind shader | adapted from Rocco's village example (`examples/village/shaders/grass.vert.glsl`), by Braeden Foster | UPL 1.0, Rocco's licence |

No CC0 rigged giraffe or elephant turned up: Quaternius's Ultimate Animated
Animal pack (CC0) has deer, stag, horse, cow and bull, but no savanna animals;
the rigged giraffes and elephants found were paid or under other licences.
