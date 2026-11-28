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
seconds in, in front of a duck pond on the right verge where four ducks
paddle and the low sun glints, another zebra crosses at sunset, and three broadcast towers stand along the
way: a guyed mast beside the road, a self-supporting tower with microwave
dishes farther on, and a tall mast far ahead against the sunset. Each is a
red and white steel lattice whose aviation lamps blink and bloom at the top
and down its legs. The viewer rides down the road at 7.68 metres a second, easing off to a quarter of that as the robots' campfire comes into view and pulling away again past it (`Camp.pace_share`, below), so one ride down the 320 m road takes about 60 seconds: the walk's own clock
runs 1.2 times real time (`Walk.tempo`), so the drive, the walk inside, the
wind and the cast all run a fifth faster together, and the times given for
the Roost below are on that clock (the late model's stare, 3.6 s after the
cut, comes 3 real seconds after it). At its end the jeep pulls up at a roadside tavern, the Roo's Roost, and the walker goes in on foot
(below), and on through a curtain to a boxing ring in the back room; after about 72 seconds inside the picture fades to black and the walk starts again in the afternoon. It plays no sound.

The code was written by AI agents (Claude), under Steve Howell's supervision.

## Running it

The page needs WebGPU: Chrome or Edge, Safari 26, or Firefox 141 or later on
Windows (Firefox on Apple Silicon Macs too; on Linux, only with
`dom.webgpu.enabled` set). It has to be served from `https://` or from
`localhost`; plain `http://` to another host gets no WebGPU.

| Key | What it does |
| --- | --- |
| B | Begin: jump to the start of the ride |
| Z | Zebra and ducks: jump to the first zebra crossing in front of the duck pond |
| K | Kangaroo: jump to the kangaroo bounding toward the road |
| D | Dust devil: jump to the dust devil rising on the right, before it crosses the road |
| W | Worker Campfire: jump to the road 46 m short of the robots' campfire on the left verge |
| A | Approach tavern: jump to the road 20 m short of its end, the tavern ahead: the drive on, the turn into the lot, parking and the cut to the porch, about 16 seconds before the doorway (with `?interior=0`, as R) |
| R | Roo's Roost: jump to the Roost's doors, on foot (with `?interior=0`, to the first sight of the tavern's sign) |
| O | Order drink: jump to the walker coming up to the bar, a second before the barkeep starts to serve, so the order plays from the top (with `?interior=0`, as R) |
| P | Prize fight: jump to the bar as the walker leaves it, his beer drunk, for the curtain and the back room's boxing ring (with `?interior=0`, as R) |
| C | Hide or show the chapter key (below) |
| 1, 2, 3 | Jump to the first zebra's crossing, sunset and dusk |
| 4 | Jump to the near radio mast |
| Space | Pause, or walk on: the walk's own clock stops, so the grass, the zebras and the aviation lamps stand still too, and a notice over the picture says "Paused. Press Space to continue." until the walk walks on |
| F | Show or hide the frame readout (below) |
| Right, Left | Step one frame on or back: a sixtieth of a second of real time, on the walk's clock and at its pace there; if the walk is walking, the arrow pauses it first. A step back shows exactly the frame before, but for the particles (the fire, the dust devil, the smoke), which cannot run backward and hold where they are; a step on runs them one frame, as walking does |

Every jump key (B to P and 1 to 4) starts its place fresh, the same way every time: the walk's clock is set to what it reads there on the walk from the start (`Walk.clock_at`), so the camp's round of the evening, the stoker's stokes, the fire's flicker, the grass and the lamps are where that walk has them, and every particle left from where the walk was is cleared for one frame (`cleared_sources` in main.roc), so the fire's flames, sparks and smoke rise anew (its smoke takes about 7 s to stand at full height again).

**The chapter key** sits at the picture's top-right corner once the walk
shows: B Begin, Z Zebra and ducks, K Kangaroo, D Dust devil, W Worker Campfire, A Approach tavern, R Roo's
Roost, O Order drink, P Prize fight, ←→ step a frame back or on, and C hide this, with the chapter the walk is in marked. The chapters
start at 0, 36, 83, 135, 240, 300, 400, 561 and 637 m down the walk's line (A, R, O and P all 150 m
with `?interior=0`): 0, 4.7, 10.8, 17.6, 31.3, 56.8, 69.9, 90.9 and 100.8 s into the ride. `game/Chapters.roc` names them; the page keeps a
copy, and of the campfire's slow stretch (WALK_SLOW), which
`scripts/build_web.shale` checks, and marks the last start the
walk has passed by its own reckoning of the walk's place (the engine's
clock as the frames and the keys move it, as the console report places its
long frames). The key is HTML over the canvas, not Rocco's UI, which the
walk leaves out of the build; it takes no clicks or keys and never
animates.

**The paused notice.** Whenever the walk is paused, however it got there,
"Paused. Press Space to continue." sits over the middle of the picture, and
it goes when the walk walks on. A chapter key pressed while paused shows
that chapter's first frame and stays paused, the notice still up. The page
knows the state from the game, not from the keys: each time Space or an
arrow stops or starts the walk, main.roc logs `walk paused` or `walk walking`, and the page
takes those two lines out of the console. The notice is HTML, takes no
clicks or keys and never animates.

**The frame readout** (F) says, over the last five seconds: the frames a
second, the longest frame, and how many frames took over 33 ms, with that
count since F was pressed; the GPU's time a frame and each kind of render
pass's share (main, shadow, bloom, post, blit, sky-blend), where the browser
gives the page WebGPU's timestamp queries (Firefox 160 does); the engine's
own CPU time a frame (Roc's steps and views and the host's drawing calls);
the draw calls, instances, triangles and passes a frame; and the canvas's
size and MSAA. Paused frames never count.

**The console report.** Every 20 seconds of walking (paused time, the first
frame after each resume and the loading frames left out), the page writes a
plain-text report to the browser console, to paste into a chat: the fps; the
frame time's p50, p90, p99 and longest; a histogram of frame lengths; the
five longest frames, each with where the walk was and what it was passing;
the GPU's time a frame by pass, where the browser gives timestamp queries;
the engine's CPU time; the draws, instances, triangles and passes; the
canvas; the URL's switches; the GPU adapter and the browser. The page counts
all this by wrapping WebGPU's calls before the engine starts.

**The picture's size.** The walk draws to 960 by 600 pixels, as the canvas
Safari does, whatever the window or its pixel ratio, and the page scales the
picture to at most 960 by 600 CSS pixels, the window's width and 88 percent
of its height.

**Switches** in the URL turn one thing off, to find what a frame's time goes
to (Rocco passes the URL's query to the game as its `Config.args`):
`?msaa=4` (4x MSAA in place of the post anti-alias pass, as rounds 1 to 4
drew; WebGPU offers only 1 or 4 samples), `?fxaa=0` (no anti-aliasing at
all), `?lattice=0` (the towers without the Lattice shader), `?zebras=0`, `?pond=0`,
`?kangaroo=0`, `?campfire=0` (the robots' campfire, their truck and the fire's light), `?particles=0` (the dust devil, the campfire's flames, sparks and smoke, and the Roost's smoke), `?tavern=0`, `?interior=0` (the ride as it was before the Roost: it fades out
short of the tavern and starts again), `?start=300` (begin the walk 300 m down the road; with the interior on, up to the visit's end, about 860),
`?grass=0`, `?shadows=0`, `?bloom=0`, `?towers=0`, `?ground=0` (a plain
ground in place of the Ground shader), `?skyblend=0` (the afternoon sky
throughout), and `?scale=0.5` (draw 480 by 300, scaled up the same way).
Two are for probes: `?slow=10` runs the walk's clock ten times slower, so a
probe on a slow box reads frames a few centimetres apart, and `?trace=1`
logs the walk's place and clock each frame.
They combine, `?msaa=4&grass=0`, and the report names those in force.

**Switches that measure the pipelines.** A game shader that the switches
leave unused (Ground, Grass, Lattice, Water, Antialias) is not loaded, so
none of its shader modules or pipelines is made. Rocco itself reads
`?shadows=0`, `?bloom=0`, `?skinned=0` (the zebras' skinned meshes; the walk
then leaves out the zebras), `?coverage=0`, `?particles=0` and `?ui=0`, and
makes none of that group's shaders or pipelines. `?pipelines=min` turns off
everything optional at once. The walk itself never makes coverage or UI
programs: its Launch (main.roc) tells Rocco it draws no depth or selection
coverage and no UI. It asks for the particle programs, for the dust devil,
unless `?particles=0`, and Warm draws a few faint motes while the page
holds the walk, so the particle pipeline is finished before the walk. The report's `programs` line counts the pipelines
and shader modules made by the first frame, by group, so each switch's
effect shows there, and the distinct WGSL sources among the modules.

**Anti-aliasing.** The walk draws without MSAA and smooths its edges after
tone mapping with FXAA 3.11's quality algorithm (`game/shaders/antialias.glsl`,
a Rocco Post shader). FXAA alone made the towers flicker: a lattice member
or guy thinner than a pixel was hit in one frame and missed in the next. So
the towers draw with their own Surface shader, Lattice (after Humus's
"phone-wire anti-aliasing"): its vertex hook widens each member to at least
a pixel at its distance and makes it as faint as it is thin, and the towers
blend. `scripts/tower/make_towers.roc` gives each member's vertices, as their
tangents, the direction out from the member's centre line and half its
width. `probe=flicker` measures it on the near mast's guys while walking: the
share of pixels whose second difference in time passes 32 was 0.76 percent
with Lattice, 1.36 with plain FXAA and 1.03 with 4x MSAA.

**While it loads**, the page shows a few paragraphs about the walk and its
keys, with the stage and a progress bar. From the first frame the page holds
the walk at its start (it presses 0, which main.roc takes as the hold) and
keeps the loading screen up until 30 frames in a row come in under 40 ms, or
30 s pass: in Firefox on Windows the second frame came about 10 s after the
first, while the browser's GPU process compiled the engine's pipelines.
Then it lets the walk go from its start. While held, the walk draws one of
everything (Warm.roc) in front of the eye, so any pipeline a driver finishes
on first use is finished then. Each console report has a `load` line (the
seconds to the files, the engine's first and last shader, the first frame,
the walk shown, and how long the walk waited and why), a `programs` line (the
render pipelines and shader modules made by the first frame, in all and by
the group that owns them), a line naming every
GPU object the engine made after the first frame, by label, and a `stalls` line:
every frame over 250 ms since the first frame, loading and paused included,
each split into the wait for the browser to start the engine's frame and the
frame's own time, with its slowest WebGPU call. A `render targets` line says
each time the engine made its render targets and why: the first time, a
change of the drawing size, or a change of the pixel ratio sokol read at a
window resize, with each resize's window sizes. The page answers a pixel ratio
that keeps the drawing 960 by 600, so a resize that changes the canvas's CSS
width changes the ratio, not the canvas's pixels; Rocco used to remake every
target then, and now remakes only the bloom mips, which the ratio sizes.

## Building

Rocco is the submodule `rocco-engine`, on the `walk/v0.17` branch of
[showell/rocco-engine](https://github.com/showell/rocco-engine): Rocco
v0.17.1, Braeden's release, which already holds every fix this walk sent
upstream (the sky blend in Firefox, the page's URL query as `Config.args`,
the audio device opened at the first sound, and the rest) and the Emitter's
outdoor fields the dust devil uses, plus a few commits of the fork's own, each
saying why in its message: one that labels a game shader's GPU objects by its
name and lets the URL leave out whole groups of Rocco's pipelines, for
measuring; one that lets a game's Launch leave out the coverage, particle
and UI programs it never draws; one that makes one WebGPU shader module
for each distinct WGSL source (sokol made one for each stage of each shader,
86 for this walk from 48 sources); and Spot lamps and their shadows, for the
Roost (ADR 0048 on the fork).

1. `git submodule update --init --recursive`
2. Install Rocco's pinned tools once, from `rocco-engine/`:
   `sh scripts/toolchain.sh install` and `sh scripts/toolchain.sh install-emsdk`
   (Odin, emscripten). Rocco v0.17 pins Roc `0.1.0-RC2`, but the walk
   still builds with `0.1.0_RC1` (`scripts/build_web.shale`'s `roc=`); RC2
   built the walk's wasm byte for byte the same when it was tried.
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
with its frame times, then presses F and records what the frame readout
says. `probe=perf` walks for 20 seconds, then presses 4, 1, 2 and 3 and
watches each for 12, and prints a line a stretch: the frame gaps, the
engine's CPU time and the GPU's (by timestamp queries) a frame, the passes,
draws, instances, triangles, pipeline switches and bytes written a frame,
each kind of pass's GPU time, and every shader, pipeline, texture or buffer
made after the first frame (a likely long frame on a real GPU).
`probe=readout` presses F and records the readout every second.
`probe=campfire`, with a `start=` query up the road from the campfire and
`marks=` (metres walked, `|` apart; `--args-stdin`), saves a frame as the
walk passes each mark, and with `crop=X,Y,W,H` that part enlarged three
times; `pause=1` pauses at once and saves one still instead.
`probe=chapters` presses B, Z, K, A, R and O, lets the walk pass the Zebra and
ducks start by itself, then presses C, and saves a frame at each with the
chapter key laid over it (a canvas's frame leaves out the page's HTML, so
the probe has the browser draw the key's elements, with their computed
styles, over the frame).
`probe=pause` presses Space, then R while paused, then Space again, and
saves a frame at each with the chapter key and the paused notice laid over
it. `probe=cardtable`, with a `start=` query inside the Roost
(`--args-stdin`, `query=start=507` for the doorway), pauses and saves the
room from there, then walks 15 s and posts the interior line.
`probe=poollamp`, with `query=start=490`, reads 24 frames in a row down the
hall and sums the light at the foot of the pool table's lamp in each, so a
lamp that comes and goes from frame to frame shows as a jump.
`probe=backroom`, with `query=start=` in the back room's stretch (726 comes
through the curtain, 781 stands at the ring, 801 sees the red's tail kick),
pauses and saves a frame, then reads 32 frames in a row as the walk goes on,
saves five of them, and measures the brightness of a grid of 4 by 3 regions
in each, with each region's jump (its second difference in time), so a light
or a sliver that comes and goes between frames shows.
`probe=snout`, with `query=start=549`, reads 24 frames in a row as the walker
comes down the bar to the barkeep and she turns to serve, and sums the hot
light (warm pixels past 200 of 255) round her head in each, with maps of
where it falls, so a glint off her snout, or a halo behind her, shows up.
`probe=drink`, with `query=start=595` (a moment before the beer lands;
`slow=2` for twice as many frames) and `until=` the page's metres to stop
at, saves every frame it draws, named by the page's own reckoning of the
walk's place, so the drink can be looked at frame by frame.
`probe=approach`, best with `query=start=386&slow=4&trace=1&frames=100`,
reads frames in a row from the tavern's lot through the doors and sums the
brightness in a grid of twelve regions, the whole frame and the neon's blue,
with each frame's jump (its second difference) and the game's own place and
clock. It found the blink at the doors: the near mast's aviation lamp light,
200 m behind the eye, came into the Scene for 0.6 s of every 1.6, and while
it was there Rocco dropped the porch light's pool on the ground in front of
the porch (the bottom of the picture 31 to 49 percent darker). The light is
now in the Scene only within 160 m of the mast, its colour switched on and
off rather than the light added and removed, and the ground holds steady.
`probe=resize` narrows the canvas 2 s after the first frame and sends a resize
event, as a browser bar opening over the page would, then keeps the first
console report, whose `render targets` line says what the engine made again.
`probe=programs` posts the page's programs line five seconds after the first
frame, and `shale scripts/count_programs.shale` runs it once for each of a
list of URL queries, to check what each switch leaves unmade.
`web=` loads another page folder than `build/web`. The box has no GPU, so Firefox
draws on Mesa's software Vulkan at about one frame a second, and the walk's
clock, which takes at most a quarter second a frame, runs slowly there.

`game/web/index.html` is the page: Rocco's own, plus a loading line that
names the stage (the download, the engine preparing the trees and the sky's
light, the GPU readying its shaders) and stays up until frames come steadily.

## What a frame costs

Measured with `probe=perf` in headless Firefox on software Vulkan, so as
shares, not times: the main pass takes 85 to 90 percent of the GPU's time,
the two shadow cascades about 10, bloom about 5, and the sky blend under 1.
Drawing no grass cuts the main pass by about two thirds, and drawing without
MSAA by about half. A frame sends about 55 draw calls (the grass is three
instanced draws, one a tuft shape), 450,000 triangles and 790 instances, in
16 render passes, plus 18 small sky-blend passes while the sky is changing.
Every shader, pipeline and render target is made before the first frame,
which the loading line waits for.

The first report from a real GPU (Firefox 160 on Windows, 960 x 600, 4x
MSAA) gave 36 ms of GPU a frame: main 21, shadows 11, bloom 1.9, post 1.8.
The shadows were mostly the ground plane drawn into both maps, and trees out
to 110 m in 2048 maps; the ground now casts none, and the maps are 1024 and
reach 70 m, which headless cuts the shadow passes by about 65 percent. The
ground's noise has fewer octaves.

The next reports (4x MSAA 27 ms of GPU, without MSAA 17, without grass 18)
put MSAA and grass at about 9 ms each. MSAA is now replaced by the post pass
(headless, the main pass falls from 10.8 to 4.6 of the bloom, post and blit
passes' time, and the post pass costs 0.3 of it), and past 45 m every other
pair of tufts shrinks away, so the far verge holds half as many.

## The duck pond

The pond lies on the right verge just past the first zebra's crossing, so
the zebra crosses in front of it 44 m down the road, and toward the low sun, so
the water takes its glint. The water is a flat plane drawn by the Water
Surface shader (`game/shaders/water.frag.glsl`): dark, smooth and not
metallic, so Rocco's image-based light reflects the sky into it, most at a
grazing angle (its Fresnel term), with the sky's blend from afternoon to
dusk, fog and the trees' shadows. The reflection is held to about two
fifths, and a lighting hook (`water.light.glsl`) cuts the sun's highlight
to a twentieth under the bloom's threshold, so the pond reads as dark water
with a soft sheen and a little glitter, not a white sheet. A few moving
waves and rings spreading from each duck bend its normal; the game sends
the ducks' places as Scene values, and the waves run on the walk's clock,
so a pause stills them. The shore is a ragged circle that thins over a
metre. It reflects only the sky: Rocco has no planar reflections. The
ground shader lays wet mud round it (nearly matte: glossier mud caught the
low sun as a white glare bigger than the pond), Roadside leaves out the trees within 3
m of it and the tufts in it and in a strip down to the road, so the water
shows over the verge. No CC0 duck model turned up (Quaternius's and Kenney's
packs, the farm animals the zebra came from; Poly Pizza refused the fetch),
and a second search (OpenGameArt and Poly Pizza refused the fetch, and
Quaternius's CC0 animated pack does not list its twelve animals), so each
duck is Rocco's primitives, drawn 1.3 times life size: a sphere for the
body and the head, boxes for the beak and the tail and a disc for the
drake's white neck ring, in a mallard drake's or hen's light colours,
drifting in loops, bobbing and dipping to feed. Headless, at the shared
moment (key Z), the pond and its ducks add about 4 percent to the main
pass and 7 to the shadow passes (`?pond=0` to compare).

## The kangaroo

Past the pond a kangaroo bounds across the road from the left (it is not
mentioned on the loading screen: a surprise). Halfway, with the walker 20 m
away, it sits up on its tail and turns its whole body to face the walker's
real place, holds 1.75 seconds, and turns back to bound off to the right
when the walker is about 9 m away. Its body narrows from heavy hips and
thighs to a narrow chest and shoulders, leaning a little forward as it
sits up, with a pale cream belly; she is a female, with a pouch on her
lower belly: a soft bulge of pale fur, its lip a roll of fur folding over
into the opening, and the opening's shadow, warm brown deepening to dark
(`game/PouchArt.roc`). Her fur and nose are matte,
so a lamp over her head leaves no glint on the snout. It has a narrow skull and a long face
tipped a little nose-down, as a deer's, the muzzle a little paler and
greyer than its fur and tapering to a dark nose over a pale chin; tall,
narrow ears leaning back and out, with dark inner faces; two round, glossy
dark brown eyes; a slender neck and a cream throat and chest; short arms
ending in dark paws; darker feet; and a three-segment tapering tail,
darker toward its tip. No
CC0 kangaroo model could be fetched, so it is Rocco's primitives, drawn
1.25 times the plan's size: spheres for the belly, the chest, the two
thighs and the head, cylinders for the long thick tail and the arms, boxes for the long
feet and the shins, narrow upright spheres for the ears, and spheres for
the muzzle and its tip, the nose, the chin, the eyes, the paws, the pale
front and the pouch. The pouch's lip was once one even band of pinker
skin round the bulge, which read like a tyre; it is now a roll of seven
long, low, overlapping clumps of fur along the bulge's top, each a little
its own size and shade, proud of the bulge, with a darker crease under
the roll, and behind it two flat ellipsoids for the opening, brown at the
edge and dark within, so no edge is hard. Each hop is
worked out in Roc each frame on the walk's clock (so Space holds it
mid-air): a parabola 0.55 m high every 0.62 s at 6 m/s, the feet kicking
back in the air and coming forward to land, a squash at the ground and a
stretch after take-off, and the tail swinging up as the body rises. Trees
keep 3 m off its path.

## The dust devil

As the kangaroo bounds off, a dust devil rises out on the right verge
(`game/DustDevil.roc`; not on the loading screen: a surprise), wanders
across the road 14 m ahead of the jeep against the setting sun, and passes
a few metres off its left side before it falls apart in the grass. It is
three of Rocco's particle sources that move with it: a column of dust that
spins, lifts and flares into a funnel as it rises, a low skirt kicked out
round its foot, and dark flecks of dry grass whirled fast round and up and
falling back. Rocco's particles could only drift in a straight line from
one point, so the walk added five fields to Rocco's Emitter, which Rocco
v0.17 took in: `acceleration`
(the column's lift, the flecks' fall), `spawn_radius` (a disc round the
foot), `swirl` (the spin about the upright line through the source),
`outward` (the funnel's flare) and `time_scale` (the source's own clock).
Each particle carries the devil's travel, so the whirl stays round it as
it moves. Its particles run on the walk's clock: the tempo while walking,
and 0 while paused, so Space holds the whirl still in the air, which Rocco's
host-stepped particles could not do before. The dust takes its colour from
the sun's height and the haze at its distance, since Rocco's particles are
unlit and unfogged. It adds three draws while it is up and no pipeline
but Rocco's two particle ones, made at load.

## The campfire

A little before the tavern, 286 m down the road and 6 m off its middle on
the left verge, three worker robots of the radio company sit round a
campfire after a day on the towers (`game/Campfire.roc`; not on the
loading screen: a surprise). Their utility truck is parked behind them,
nose toward the road: white, a red stripe down each side and the
company's emblem on both doors (a red lattice tower on a white disc, the
towers' colours), a ladder on its rack, lockers along its back, a coil of
cable, a whip antenna, an amber beacon (off) and two traffic cones by its
tailgate (`game/WorkTruckArt.roc`). The robots are modern machines in the
line of the Roost's late model, lean and muscular and very humanoid, 1.4
times the size of a man (`game/WorkRobot.roc`, `game/WorkRobotArt.roc`): a V
of a chest over a narrow waist, rounded deltoids, biceps, forearms, thighs
and calves swelling along the bone, ball joints at the elbows and knees,
rounded boots and work gloves, smooth enamelled paint scuffed to bare steel
on one shoulder, and a smooth head with a dark visor and two bright eyes
that bloom, so they read from the road. They are dressed for work: a hi-vis
vest with reflective bands and the emblem on its back, a tool belt with a
hammer and a tape, rubber knee pads, and a white hard hat with the
company's red stripe. A robot is drawn from a pose (where its pelvis, head,
hands and feet are); its elbows and knees are worked out from those. Each
has its own paint, vest and eyes, and its own habit (`game/CampCrew.roc`),
and they keep one round of the evening together, every 9.5 s of the walk's
clock: the drinker, olive in an orange vest, stands with a fist on its hip
and tips up a brown bottle of beer (its glass glinting amber) and drinks,
head back, then tells the others something, the bottle wagging; as the
walker comes by, 24 m from the fire, it lowers the bottle and turns its
head to the walker with a small nod, neutral, and turns back to the others
by 12 m; the laugher, in worn safety yellow, sits on an empty cable reel,
and at the punch line chuckles, leaning back a little with a hand to its
belly, its shoulders shaking and its grille glowing; the stoker, steel blue
in a lime vest, kneels just behind the fire, between the other two, and
stokes the fire every 7.2 s with a long stick, slow and big so it reads
from the road: it sits up and draws the stick back and up, lunges to drive
it down into the middle of the fire, presses its end down to lever the logs
up on the tip, lets them drop and draws the stick back out, its tip glowing
from the coals. The fire answers the blow with a flare of flame and light
to nearly twice its heat and a shower of big sparks, and the logs' drop with
a smaller one; the logs' tops lift and lurch as they are levered and bounce
a little as they settle. Between stokes it looks up at the laugher when it
chuckles. The walk slows for the camp (`Camp.pace_share`): from 238
m, as the camp comes into view, the jeep eases to a quarter of its pace by
252 m, holds it past the fire, and from 288 m pulls away as a vehicle does
(the square of its speed eases up along a smoothstep over 20 m, so it leaves
the low speed at once and pulls hardest, about 2 m/s², in the middle), back
to its full pace by 308 m, 4.6 s after the fire, where it cruises. As the
drinker looks back, the walker glances at the crew (`game/Gaze.roc`): from
30 m before the fire his eyes turn a little toward the robots (never more
than about 10 degrees, never faster than 9 degrees a second) and the view
draws in on them, its field a tenth narrower and the dusk haze drawn in
from 4 m past them, so the camp stands clear and the trees behind it
soften; he lets go as the fire comes abreast. All three keep to the fire's far side from the walker, spread so
none hides another or the fire. A red cooler with a bottle on it
stands by the drinker, and an empty bottle lies by the reel.

The fire is a ring of sooty stones round a glowing bed of embers, five logs
leaned together with their feet aglow, a little pile of firewood, and five
of Rocco's particle sources, built as the dust devil's are (a state of
ours, then one builder per source from `Emitter.default`): tongues of flame
and the hot core at their foot, both added light; sparks, a few always and
more while the logs are levered up; a shower of bigger sparks at each
stoke's blow and the logs' drop; and wood smoke in round puffs drifting
away from the road. They run on the walk's clock, so Space holds the flames,
the sparks in the air and the crew mid-laugh. One warm point light
flickers with the fire (a sum of three waves, and a flare at each stoke),
11 m in reach, 0.9 m over the hearth. The camp, its light and its
particles are in the Scene only while the eye is from 160 m before the fire
to 12 m past it (`Camp.is_in_view`), so the light comes into the Scene once
and leaves once, far from the tavern's lot, and never comes and goes there
(in the lot the Scene is the same with `?campfire=0`). Nothing of it
casts a shadow: the sun has set by the time the walker is within the
shadows' 70 m. Trees and tufts keep clear of the camp and of the verge up
the road from it, so the fire shows from the road. `probe=campfire` saves
frames at marks along the walk (`marks=` in the query), with enlarged
crops (`crop=`), named by the metres walked and the walk's clock.

## The tavern

Past the road's end, on the left verge, stands a roadside tavern, ROO'S
ROOST, its neon sign on a frame by the road (not on the loading screen: a
surprise). The sign is a speck of blue from about 190 m, legible from about
100 m. It is Rocco's primitives: boxes for the walls, the two
roof slopes, the porch, posts and rail, the door, the chimney and the lamp
post; glowing boxes for the warm windows and the lamp;
and 39 thin glowing boxes for the letters, an electric blue, hot enough to
bloom, which reads against the dusk's orange and violet. On the walk's
clock the sign glows steadily, and its seventh letter (the first O of ROOST,
where the E of its old name, ROO'S REST, stood) misfires for about 1.6 s
every 6.5 s. Three point lights spill its blue and the windows' warmth on
the forecourt.

**The Roost** (`game/Roost.roc`, round three: the drive in, the stare's
focus, smokers and lamps by the cast). Past the road's end the jeep cruises
on 8 m, then eases off as a driver slowing to turn in does: its speed falls
along a smoothstep over 8 s (at most 1.4 m/s²), so it is down to 5 m/s as it
turns left off the road into the tavern's lot (a quadratic curve, driven by
its length, so its speed round it is the jeep's own) and rolls round to a
soft stop side on to the porch, the eye turning to the doors over its last
2.5 s. It stands parked a second and a
half, its sway easing off; then the picture cuts to the walker on the
porch, just short of a pair of batwing doors, which swing open, back and
forth behind. As the late model (below) turns back to its cards, the
walker moves off down the long hall between the tables at a brisk walk
(1.5 m/s), past the booths (`game/HallWalk.roc`). His path runs straight,
then bears left in one long bend that tightens as it goes (its heading
grows with the square of the way round, so the turn eases in from
nothing, and his heading never turns more than 0.31 radians a metre),
bringing him round in front of the barkeep and in to the bar at a slant;
his eyes go to the barkoo and close on her slowly (under 9 degrees a
second), and the pool table at the back stays off the path. She is in
focus from the moment he sets off (`game/Gaze.roc`): the view draws in on
her, its field about a tenth narrower, and the hall's thin smoke stands
back past her, so nothing in front of her is veiled.
**The barkoo** (`game/Barkoo.roc`) heard him come in: from the first frame
she shows she is turned toward him, watching him come down the hall. He
slows a little as he bears left looking for her (to 1.1 m/s); as his eye
settles on hers (`Walk.eye_contact`, 23.2 s after the doorway, 19.3 real
seconds), the focus on her tightening over the second before it, she turns away to the back bar, closes her paws on a glass there,
turns back with it, leans over the counter and sets it down in front of
him, while he quickens, eager and thirsty, to a stride twice that pace
(2.3 m/s within half a second), crosses the last 3.5 m at her and pulls up
at the bar just as the beer lands, 25.8 s after the doorway (21.5 real
seconds); then she
lets go and straightens up, and he goes straight into the drink with no
wait. The O key starts the walk a second before the eyes meet, so the
order plays from the top. The beer, amber under a white head of
foam, stands on the counter. **The drink** (`game/Drink.roc`), seen
from the walker's own eyes: half a second after the beer lands he steps
up to the bar (1.4 s), looking down at it; his right hand comes up into
the picture from below in a khaki sleeve with a rolled cuff and a leather
watch strap (`game/WalkerHandArt.roc`), closes on the glass, palm on its
right, fingers round its far side and thumb across its near side, and
raises it to his mouth (1.2 s) as his head tips back. He drains it in
one long gulp (2.4 s), three swallows rippling through it: the head of
foam goes with the first draught, and the beer sinks away down the glass,
a ring of foam clinging round its surface, as the glass tips further and
its bottom comes up into view. Then he lowers the empty glass to the bar
(1.2 s), lets go, his hand drops out of the picture, and he looks up and
stands a satisfied moment, a small sigh lifting his eye, before he steps
back and turns to leave, 8.4 s after the beer landed. The glass
(`game/BeerGlassArt.roc`) is opaque, since Rocco's primitives have no
blended pipeline: the beer's column, the foam and a ring of sixteen thin
staves for the bare glass above the beer, open at the top so the eye
looks into it as it drains. Everything near the eye stays past Rocco's
near plane, 10 cm out, which Drink.roc's checks hold frame by frame, and
casts no shadow. It is shot on rails (`Walk.roc`'s visit: a
cubic through a few keys, each slope the slope between its neighbours, so
the eye never jerks) but for the one cut; about 9 s from the road's end
to parking and 72 inside: 29 to the bar, 9.5 there for the beer and the drink, then on to the
back room and its ring (below), the last 14 watching the bout; then it fades. A neon ROO'S ROOST hangs over the
porch as well as by the road, since the road's sign faces back up the
road. The hall is 36 m deep and 16 m wide, under a low beamed ceiling with
posts down either side of the walk: the bar down the left wall, 26 m long,
with nine stools, four lamps, and bottles on two shelves and a small copy
of the neon sign at its far end behind the barkeep; six booths on the
right under hanging lamps; seven small tables crowding the floor between,
each with a mug, a candle and two stools; the card table near the doors
under its own lamp; a pool table under a long green lamp, its glass a lit
panel 10 cm deep under the shade (a thinner glow showed only as a sliver
under a pixel from the walker's eye, above the shade's foot, and flickered),
and a glowing jukebox at the back; two open front windows. The room reads clearly: only a
thin fog the dark colour of lamplit smoke (it comes in as the walker comes
through the doors) dims the far end a little, and the corners, which no
lamp lights, stay dark. The smoke is the smokers' own. Two
smokers, seen from behind (one at the first small table on the booths'
side, one in a hat on the bar's last stool), each hold a cigarette by the face, its tip
glowing; so does the smoking robot. Each smokes in two of Rocco's particle
sources (`Roost.emitters`), as Rocco's village example smokes its chimney,
both Alpha blend. A faint trickle leaves the tip (3.5 thin wisps a second,
each living 4 s, growing from 5 cm to 70 cm, starting at a fifth opaque),
drawn with the walk's own wisp sprite, `game/assets/images/smoke.png`: two
soft strands curling up the middle, broken by a little noise, faded to
nothing at every edge. And every 5.5 s each figure breathes out (each at its
own point in the cycle, so no two together): for 0.9 s puffs leave the
mouth forward and a little up, about nine to a breath (`Roost.puff_rate`, a
raised sine peaking at 20 a second), quick at first and slowing in the air,
then rising, swelling from 10 cm to 75 cm and thinning to nothing over 3.4
s, so each breath is a round clump that spreads and fades. They are drawn
with a round puff sprite, `game/assets/images/puff.png`: a few overlapping
soft lobes whose edge frays a little. A pulsing rate on one source cannot
make a round puff from the strand sprite (every particle of a source shares
its sprite, size and colour), hence the second source. Both sprites are
painted by `scripts/prepare_smoke.py` with Python's standard library alone,
as the village's `prepare_effects.py` paints its puff. The sources start as
the jeep turns into the lot, so the smoke is up by the doors; they run while
the page holds the walk at its start (so a start inside shows it risen) and
stand still while the walk is paused. They add a draw each and no pipeline:
the particle pipeline is the dust devil's, made at load. Particles take no light or fog, so the smoke is the lamplit room's
warm grey. The light is motivated: a lamp hangs by each figure the walker
should see, over Rivet, the zebra, the barkeep and the bar's smoker along
the bar, over the card table, and the pool table's long lamp over the
players, with blue spill from the neon behind the barkeep. The barkeep's
lamp, its bulb and the back bar's glow behind her are kept low, so she is
lit from behind without going to a silhouette in a white halo. Rocco gives one
shadow-casting light, a directional one, so the bar lamp's shadow light
shines down across the whole room, faintly; the room's 22 other lights,
and the porch sign's blue spill, are point lights. The cast: the kangaroo
from the road as the barkeep, she with her pouch (below); Rivet, a barrel-bodied robot on
a bar stool, his one orange eye lit; a zebra standing upright at the bar
in a red waistcoat and shirt sleeves, a hoof on its mug, its head
following the walker in (below, "The animals inside"); at the card table, three friendly
early-model robots of different builds and a later model, the room's
jaded, suspicious one (below); a prospector asleep in the first booth, his
hat tipped forward; a hooded stranger in the far booth; the two smokers;
a second robot of the late model's make, nine tenths its size, smoking on
a bar stool under its own bar lamp with its back to the hall;
and two humans at the pool table, one bent low over a shot down the table,
his bridge hand on the cloth, the other waiting at the far corner in a hat
with his cue upright. Only the late model, the barkeep, the zebra's head
and the smoke move.
All of it is the walk's own primitives and materials, and the smoke Rocco's
particles, so it makes no new pipeline or shader module. Half a metre past the doors the walker never
looks back out, so the road's things (trees, grass, towers, animals, the
pond and the tavern's sign) are left out from there, which keeps every
frame inside within 120 draws. The console report's `interior` line gives the
draws a frame inside against the road's, and the room's lights;
`probe=roost` presses R and saves a frame every 6 s of the walk-in, named
by the metres walked, then posts that line.

**The card table's late model.** Rivet and the three early-model robots at
the card table are boxy, friendly first models, and stay so. The fourth
player is a later model, the room's jaded, suspicious one, built big, 1.42
times the others' scale, broad in the shoulders and filling its side of
the table on a stool of its own: a humanoid in smooth dark gunmetal, a
capsule of a torso on a rounded pelvis, heavy rounded shoulders, cylinders
for the upper and lower arms and legs, ball joints at the elbows and
knees, its forearms on the table, and a head on a neck with a dark visor
and two narrow, cold blue-white eyes slanted into a scowl, tipped down at
the cards. It sits on the side of the table away from the doors, facing
into the room, so from the doorway it shows about in profile, the doors
about 70 degrees to its left. **Its look** is the room's first motion
(`game/MenacingRobot.roc`), in four beats: as the walker comes through the doors,
3.6 s after the cut to the porch, its head turns from the cards to look
straight at the walker's eye (0.65 s); it stares him down, menacing, for
1.6 s, its red eyes narrowing by a third and burning half again as
bright, its head tipping to one side and its chin dropping as it checks
him out; it decides he is harmless (0.45 s), the eyes dimming back, the
tilt easing off and the chin lifting a touch; and it turns back to the
cards (0.85 s), each move eased at both ends so it reads as deliberate.
Its eyes are thin slits of laser red (`game/GunmetalRobotArt.roc`, which
draws its make). **The walker** does not stare back: he comes through the
doors glancing over the room toward the card table, slows as its head
comes round, and stops 0.8 s into the look, the robot at the right of his
view, about half a radian off his eyes' line; he stands still through the
whole stare while his eyes go slowly the other way, toward the bar, and
walks on as it starts to turn back. **The focus** (`game/Gaze.roc`) feels
the stare lightly: as its eyes find his, the view draws in on the robot a
little (`MenacingRobot.focus`, at 0.4 of a full draw-in), its field 8
percent narrower and the smoke closing in thinly from a metre past it; as
it decides he is harmless the focus glides, over 2.5 s, from the robot to
the barkoo at the bar, where it stays. Rocco
has no depth of field, so this is the camera and the fog, with no new
pipeline. Both are worked out in Roc each
frame from the walk's place (`Walk.since_cut`), so Space freezes them and R
replays them.

**The back room** (`game/BackRoom.roc`). The tavern's front is twice as
wide as it was: the hall stands behind the left door, the one the walker
uses, and the right half, under a second pitched roof beside the hall's,
has a door of its own, shut, a little light at its edges, and two
shuttered windows. Once the barkeep has set the beer down, the walker
stands at the bar a few seconds more, then turns slowly away (never faster
than 17 degrees a second) and crosses the floor behind the tables to a red
velvet curtain in the booths' wall near the back, by the jukebox
(`Walk.curtain_open`: it parts as the walker comes up, 48.2 s after the
cut, and falls closed behind). The table that stood in the way moved
toward the jukebox. Through the curtain, the back room: darker, smokier,
and shadier than the hall. A low boxing ring stands in its middle under one
square lamp on chains, its underside a glowing panel: a platform with a dark
skirt, a pale canvas, four posts padded red, white, blue and white, and three
ropes a side, red over white over blue. The walker comes to rest 4.6 m from
its near side, 57.7 s after the cut, and watches 14 s before the fade. In the
ring two kangaroo bucks spar (`game/BoxingKangaroos.roc`, each drawn by `Kangaroo.boxer`): the road's red kangaroo in
red gloves and trunks, and an eastern grey (the same build, its coat tinted
grey) in blue. They stand tall on their tails, gloves up before their chins,
bouncing a few centimetres on their toes, swaying round each other but kept
side on to the walker so neither hides the other, closing in and backing
off, each jabbing now and then out of step with the other. Every 11 s,
first 3 s after the walker stops, the red rocks back onto its tail and
thrusts both feet out at the grey, which hops back out of reach. A robot
referee in a shirt of black and white stripes and a black bow tie, its head
a steel ball with one pale green visor, keeps to the side of the boxers away
from the walker and raises a hand at the kick. The crowd stands round the
ring: eight humans in dark coats, most in hats, three smoking, three
punching the air now and then and all of them at the kick, two framing the
ring from its near corners with their backs to the walker; an old olive
robot with two round yellow eyes on the far side; and the bookie, an
upright zebra in a green waistcoat and a bowler, on the left. The light is the ring lamp's Spot, which casts
the boxers' and the referee's shadows on the canvas once the walker is past
the curtain (the hall's two Spot lamps then turn to point lights, and the
hall's draws and lights are left out but for its walls, since the walker
never looks back), a dim warm spill that just reaches the crowd's faces, a
red bulb inside the curtain and a small bulb over a slate; the corners stay
dark. Smoke is everywhere: each smoker's trickle and puffs, two layers of
large faint haze over the ring and the crowd, and a fog that thickens as the
walker comes through the curtain, from 2.5 m off (`Daylight.environment`).
Two touches are not in the brief: the zebra keeps the book, beside a slate
on an easel chalked with the two corners' colours and a tally under each
(three for the red, five for the grey; 2.5 s after the red's first kick
the bookie turns to it and chalks the red a fourth); and a ceiling fan
over the far side of the crowd turns slowly, on the walk's clock, through
the haze. Everything is the walk's own primitives and materials, and the
smoke Rocco's particles, so the room makes no new pipeline; its sources
are 31 to 51.

**The animals inside** (`game/Patron.roc`). Outside, the animals are
animals: the zebras cross the road on four legs, in their skinned mesh.
In the Roost they live among the human crowd as patrons, in the spirit of
Orwell's pigs in their suits, though not corrupt: they stand on two legs,
tend bar, drink and gamble. The barkeep and the boxers are kangaroos up
on their tails (`game/Kangaroo.roc`); the zebras inside are an upright
zebra built from primitives as the kangaroo is: hind legs in dark
trousers down to a striped cannon and a black hoof; a shirt and a
waistcoat with brass buttons, a watch chain and a cravat; sleeves rolled
to the elbow over striped forearms, with hooves for hands; a long banded
neck and a short, stiff mane striped light and dark; and a zebra's head
(`game/ZebraHeadArt.roc`), hanging nose-down from the poll: a broad brow
with the dark eyes on its sides, round cheeks over the jaw, a long face
narrowing down the nasal bone to a soft dark muzzle with its two nostrils
and a lower lip, tall rounded ears, pale inside, with a dark band at the
root and dark tips, and stripes that follow it, narrow bands across the
face closing up toward the muzzle, wider ones over the brow and bands
curving down and back over the cheeks; and, for the bookie, a bowler the
ears come up through and a cigar. The stripes are thin dark
rings a touch wider than the limb they ring, so they need no texture, and
they and the other small parts cast no shadow. The head turns toward a
gaze point, within the neck's reach. The zebra at the bar, in red, its
hoof on its mug, watches the walker come in through the doors. The
bookie stands on the ring's left, half turned to ringside, and looks a
little to the ring's side of the walker, so its long face shows three
quarters on; it holds its ledger in its right hoof and a stick of chalk
in its left. Every 8 s it glances at the fight; 2.5 s after the red's
first kick it turns to the slate and chalks the red's fourth stroke, and
its cigar smokes as the crowd's cigarettes do (sources 34 and 44). At
ringside a frame sends 97 draws (93 with the old zebra) and about 1.16
million triangles (1.0 million), since the primitive sphere is finely
tessellated; in the hall, 118 draws (116) as the walker comes down it.

## What Rocco v0.17 offers next

Rocco v0.17.0 brought three packages and a new place for the Emitter. None
of the packages is used yet; this list is for choosing what to try.

| Package or change | What it offers |
| --- | --- |
| `collide` (new) | Same-step collision in Roc, with no host round trip. `Solids` files static yawed boxes and spheres in a grid on x and z, and pushes a standing capsule out of them. `Ground` answers the height and normal under a point: a flat plane, a height grid blended between its points, the tops of the Solids (so a figure can walk under a platform), the higher of two Grounds, and a fast fall that lands on a thin platform. |
| `controller` (new) | A third-person character over a Ground and round Solids: walk and gallop by stick tilt, turn, accelerate, jump with coyote time and a jump buffer, glide while jump is held, step up onto boxes, stand only on slopes below a limit and slide on steeper ones, all tuned for a 1.5 m figure. It needs `collide`. |
| `camera` (updated) | `Orbit`, a third-person camera that circles a character, swings behind its heading at speed and trails a jump so the view doesn't shake; `to_world`, a stick turned into a world move relative to the camera; and `project` and the pointer's ray (already there) for picking. |
| Emitters as Nodes | An Emitter can now sit under a Group or an Attach: it moves and turns with it, aims its velocity by the Group's turn, and leaves its particles in the world as a trail, its gravity, spawn disc and swirl still level. The walk's Emitters all stand at the root, as before. |
| `examples/third-person`, `guide/third-person.md` | The three packages together: a character, its camera and a level to run in. |

## Layout

Story code stays small and reads as the story: what happens, where and when,
as `game/BoxingKangaroos.roc` does. A module that only draws things is named
for it, ending in `Art` (`game/WorkRobotArt.roc`), and holds the looks the
story module calls on.

| Module | What it holds |
| --- | --- |
| `game/main.roc` | the Model, the keys, and the Scene each step |
| `game/Chapters.roc` | where each chapter starts, for the keys B, Z, K, D, A, R, O and P and the page's chapter key |
| `game/Walk.roc` | the walker: pace, the bobbing eye, the fade at each end of the road, and the visit to the Roost: the jeep's stop, the path on foot and the swinging doors |
| `game/HallWalk.roc` | the walk down the Roost's hall to the bar: its path, one long bend that eases in, where his eyes go, and his pace, quickening as his eyes meet the barkoo's |
| `game/Daylight.roc` | the sun's height over the walk, the lights, sky blend, fog, bloom and the sun's disc |
| `game/Roadside.roc` | the ground and road, the conifers (repeating every 200 m of road, so a longer road costs no more draws), the grass (repeating every 100 m, out to 90 m ahead, listed nearest first), and the towers |
| `game/Zebra.roc` | the two zebras' crossings |
| `game/ZebraHeadArt.roc` | how the upright zebra's head looks: brow, cheeks, the long face and its dark muzzle, nostrils, eyes, ears, the striped mane, and the bands that follow its shape |
| `game/Patron.roc` | the Roost's animal patrons, upright on two legs: the zebra at the bar and the back room's bookie, built of primitives, its head turning to a gaze point |
| `game/Assets.roc` | the Pack and the ids `loaded` finds |
| `game/Switches.roc` | what the URL's switches turn off |
| `game/Warm.roc` | one of everything, drawn while the page holds the walk at its start |
| `game/Pond.roc` | the duck pond: the water, the four ducks and where they drift, and the places where no tree or tuft stands |
| `game/DustDevil.roc` | the dust devil: its path across the road, its strength over its life, and its three particle sources |
| `game/Camp.roc` | where the radio crew camps: the fire's place, the truck's, when the camp is in view, the ground kept clear of trees and tufts, and the company's colours and emblem |
| `game/Campfire.roc` | the campfire: its heat over the walk's clock, when the camp is drawn, its light, and the camp's draws |
| `game/CampfireArt.roc` | how the campfire looks: the hearth, its logs as the stoke shifts them, and its five particle sources |
| `game/CampCrew.roc` | the three robots round the fire, where each sits or stands, and their round of the evening: the drink, the chuckle and the stoke, and the drinker's look at the walker |
| `game/CampCrewArt.roc` | how the crew's things look: each robot's paint, vest and eyes, the beer bottles, the reel, the cooler and the stick |
| `game/WorkRobot.roc` | the worker robot's pose and skeleton: its elbows and knees bent to reach the hands and feet |
| `game/WorkRobotArt.roc` | how the worker robot looks, drawn from a pose |
| `game/WorkTruckArt.roc` | the crew's utility truck, its ladder rack and its cones |
| `game/Kangaroo.roc` | the kangaroo: its crossing, its hops, its sit and look, worked out each frame from the walk's clock, and the primitives it is built of |
| `game/Tavern.roc` | the tavern, its neon sign ROO'S ROOST and its buzz, and the light they spill |
| `game/Room.roc` | the Roost's building blocks, shared by the hall and the back room: where a place in the building lies, primitives set down and turned, figures in their own frame, easing and cycles, and a smoker's smoke |
| `game/BackRoom.roc` | the tavern's right half and its back room behind the curtain: the ring and its lamp, the referee, the crowd, the bookie and its slate, the fan, the smoke and haze, and the room's lights |
| `game/BoxingKangaroos.roc` | the bout in the ring: the two kangaroo boxers, where each stands and what it throws over the bout's timeline, and the red's tail kick every 11 s |
| `game/Sparring.roc` | how a sparring boxer moves, each move a curve over the clock: the circling footwork, the bounce, a jab and a tail kick |
| `game/Ring.roc` | where the ring stands and its corners' colours, shared by the ring, the bout and the slate |
| `game/Drink.roc` | the walker drinking his beer at the bar, seen from his eyes: its timeline, the eye's step and tilt, and where the glass and his hand go |
| `game/BeerGlassArt.roc` | how the glass of beer looks, from full to drained |
| `game/WalkerHandArt.roc` | how the walker's hand, wrist and sleeve look as he takes the glass |
| `game/PouchArt.roc` | how the barkeep's pouch looks: the bulge, the lip of fur and the opening |
| `game/Roost.roc` | the tavern's hall: the hollow building and its doors, the bar, the booths, the tables, the pool table and the jukebox, the cast, the smokers' smoke, and the room's lights |
| `game/MenacingRobot.roc` | the late model's stare at the walker coming in, in four beats, and how far it pulls the view |
| `game/Gaze.roc` | what the walker looks at and what is in focus along the walk: the campfire's crew, the late model's stare, then the barkoo |
| `game/PushIn.roc` | the camera's slow push-in on what the view focuses on |
| `game/Barkoo.roc` | the barkoo watching the walker come in, and her serve from the moment their eyes meet |
| `game/GunmetalRobotArt.roc` | how the late model and its make look: the gunmetal body and the red laser eyes |
| `game/Water.roc` | the Water shader's helper (as Rocco's shader tools write them) |
| `game/Antialias.roc` | the post anti-alias pass's helper (as Rocco's shader tools write them) |
| `game/Ground.roc`, `game/Grass.roc` | generated by Rocco's shader tools from `game/shaders.json` |
| `game/shaders/` | the ground's Surface shader, and the grass's wind, surface and lighting hooks |

## Credits

| Asset | Source | Licence |
| --- | --- | --- |
| Conifers (`Pine_1`, `Pine_3`, `Pine_5`) and grass (`Grass_Common_Tall`, `Grass_Wispy_Tall`, `Grass_Common_Short`) | [Quaternius](https://quaternius.com), as Rocco's village example ships them (`rocco-engine/examples/village`); bark textures cut to 512 pixels here | CC0 1.0 |
| Zebra, with its Walk, WalkSlow, Idle, Jump and Death clips | Quaternius's [Farm Animals pack](https://opengameart.org/content/lowpoly-animated-farm-animal-pack), in the glTF conversion from [threejsfundamentals](https://github.com/gfxfundamentals/threejsfundamentals/tree/master/threejs/resources/models/animals); `source/zebra/` holds it and the pack's licence | CC0 1.0 |
| Skies, ground and road | painted by `scripts/prepare_assets.py` and `game/shaders/ground.frag.glsl` | this repository's |
| The Roost's smoke sprite | painted by `scripts/prepare_smoke.py`, after the way Rocco's village example paints its chimney smoke | this repository's |
| Radio mast and tower | built by `scripts/tower/make_towers.roc` | this repository's |
| Grass wind shader | adapted from Rocco's village example (`examples/village/shaders/grass.vert.glsl`), by Braeden Foster | UPL 1.0, Rocco's licence |

No CC0 rigged giraffe or elephant turned up: Quaternius's Ultimate Animated
Animal pack (CC0) has deer, stag, horse, cow and bull, but no savanna animals;
the rigged giraffes and elephants found were paid or under other licences.
