app [init, launch, loaded, step, view] { linalg: "../rocco-engine/packages/linalg/main.roc", mesh: "../rocco-engine/packages/mesh/main.roc", pf: platform "../rocco-engine/platform/main.roc", roc: "0.1.0-rc1" }

import Antialias
import Assets
import BackRoom
import Campfire
import Chapters
import Daylight
import Drink
import DustDevil
import Gaze
import Grass
import Kangaroo
import Lattice
import Pond
import Roadside
import PushIn
import Roost
import Switches
import Tavern
import Walk
import Warm
import Zebra
import linalg.Vec3
import pf.Config
import pf.Emitter
import pf.Input
import pf.Key
import pf.Launch
import pf.Post
import pf.QueryResults
import pf.Scene
import pf.Shadow
import pf.Vocabulary exposing [Command, Manifest]

## The walk so far. `walked` sets the place and the hour; `seconds` is the
## walk's own clock, which drives what moves on its own: the wind in the
## grass, the zebras' legs and the aviation lamps. Both stop while the
## walker stands, so Space freezes the whole picture. `switches` are what
## the page's URL turned off (Switches). `held` is the page holding the walk
## at its start while the loading screen is up (the 0 key, which the page
## presses when the first frame is drawn and again when the frames come
## steadily); while held, nothing moves, and Warm draws one of everything.
## `clock` is how fast the particles run this step (the walk's clock while
## it walks or steps a frame on, 0 while it stands), and `fresh` says the
## walk has just jumped to a chapter or a moment, so the particles left
## from where it was are cleared (`cleared_sources`).
Model : { ids : Assets.Ids, walked : F32, seconds : F32, walking : [Walking, Standing], held : Bool, switches : Switches.Choices, clock : F32, fresh : Bool }

## The page draws to a 960 by 600 surface, as the canvas Safari does, and
## scales it to the window (game/web/index.html): `high_dpi` lets the page
## set the pixel ratio that pins the surface at that size.
launch : Vocabulary.Config -> Vocabulary.Launch
launch = |config| {
	..Launch.default,
	window: { ..Launch.default.window, title: "Safari Walk", width: 960, height: 600, high_dpi: Bool.True, samples: Switches.from_args(config.args).samples },
	step_hz: 60,
	# Two 1024 maps: the shadows that show are the trees' within about 70 m.
	shadow_cascades: 2,
	# Two of the Roost's bar lamps cast Spot shadows (Roost.spot_lamps).
	shadow_spots: 2,
	shadow_map: 1024,
	# The walk reads no scene depth or Selection and draws no UI, so a browser
	# compiles none of their programs before the first frame. Its particles
	# are the dust devil's (DustDevil) and the Roost's smoke, unless the URL
	# turns them off.
	programs: { coverage: Bool.False, particles: Switches.from_args(config.args).particles, ui: Bool.False },
}

init : Vocabulary.Config -> { model : Model, commands : List(Command) }
init = |config| {
	model: { ids: Assets.unloaded, walked: start_at(Switches.from_args(config.args)), seconds: 0.0, walking: Walking, held: Bool.False, switches: Switches.from_args(config.args), clock: Walk.tempo / Switches.from_args(config.args).slow, fresh: Bool.False },
	commands: [Load({ pack: Assets.pack, assets: Assets.names_for(Switches.from_args(config.args)) })],
}

## Where `?start=` begins the walk: on the road, short of its last metre,
## or with the interior anywhere short of the visit's end; else the start.
start_at : Switches.Choices -> F32
start_at = |switches| {
	end = if (switches.interior) Walk.ride_end(Bool.True) - 1.0 else 319.0
	if (switches.start < end) switches.start else 0.0
}

loaded : Model, Str, Manifest -> Model
loaded = |model, _pack, manifest| { ..model, ids: Assets.ids_from_manifest(manifest) }

## B, Z, K, D, W, A, R, O and P jump to the start of each chapter (Chapters):
## the ride's start, the first zebra crossing in front of the duck pond, the
## kangaroo bounding toward the road, the dust devil, the robots' campfire, the walk up to the tavern, the Roost's
## doors, on foot, the bar a moment before the barkeep serves, and the bar
## as the walker leaves it for the back room's prize fight (or with
## `?interior=0`, A, R, O and P all, the first sight of its sign). 1, 2 and 3 jump to the first
## zebra's crossing, sunset and dusk, and 4 to the near radio mast. Space stops
## and starts the walk, and with it the walk's clock: the
## grass, the zebras and the aviation lamps stand still until it walks on.
## A jump while paused shows the new place and stays paused.
##
## A jump starts its chapter fresh, the same every time: the walk's clock
## is set to what it reads there on the walk from its start
## (Walk.clock_at), so the camp's round, its fire, the grass and the lamps
## are where they are on that walk, and every particle left from where the
## walk was is cleared, so the fire's flames, sparks and smoke rise anew.
##
## Right and Left step one frame on or back (a sixtieth of a second of real
## time, Walk.tempo of that on the walk's clock), pausing the walk first if
## it is walking. All of the picture but the particles is worked out from
## the walk's place and clock, so a step back shows exactly the frame
## before; the particles cannot run backward, so a step back holds them
## where they are, and a step on runs them one frame as walking does.
##
## Each time Space or an arrow stops or starts the walk, the step logs it (`walk_said`),
## and the page reads that line to show or take down its paused notice: the
## game owns the paused state, and the page never guesses it from the keys.
step : Model, Vocabulary.Input, Vocabulary.QueryResults, F32 -> { model : Model, commands : List(Command) }
step = |model, input, _results, dt| {
	interior = model.switches.interior
	frame = if (Key.pressed(input, Right)) On else if (Key.pressed(input, Left)) Back else Still
	walking =
		if (Key.pressed(input, Space)) toggle(model.walking)
		else if (frame != Still) Standing
		else model.walking
	held = if (Key.pressed(input, Num0)) !model.held else model.held
	moving = if (held) Standing else walking
	# The walk's clock runs at Walk.tempo, a fifth faster than real time
	# (`?slow=` slows it for a probe).
	walk_dt = dt * Walk.tempo / model.switches.slow
	running = Walk.tempo / model.switches.slow
	stepped_on = { walked: Walk.walked_after(model.walked, walk_dt, interior), seconds: model.seconds + walk_dt, clock: running }
	now = match jump(input, interior) {
		To(place) => { walked: place, seconds: Walk.clock_at(place), clock: running }
		Stay =>
			if (moving == Walking or frame == On) stepped_on
			else if (frame == Back) { walked: Walk.walked_before(model.walked, walk_dt, interior), seconds: model.seconds - walk_dt, clock: 0.0 }
			else { walked: model.walked, seconds: model.seconds, clock: if (walking == Walking) running else 0.0 }
	}
	fresh = jump(input, interior) != Stay
	said = if (walking == model.walking) [] else [Log(walk_said(walking))]
	commands = if (model.switches.trace) List.append(said, Log("at ${now.walked.to_str()} ${now.seconds.to_str()}")) else said
	{ model: { ..model, walked: now.walked, walking, held, seconds: now.seconds, clock: now.clock, fresh }, commands }
}

## Where a key pressed this step jumps the walk to (B, Z, K, D, W, A, R, O
## and P a chapter's start, 1 to 4 a moment), or nowhere.
jump : Vocabulary.Input, Bool -> [To(F32), Stay]
jump = |input, interior|
	if (Key.pressed(input, Num1)) To(44.0)
	else if (Key.pressed(input, Num2)) To(170.0)
	else if (Key.pressed(input, Num3)) To(215.0)
	else if (Key.pressed(input, Num4)) To(95.0)
	else if (Key.pressed(input, B)) To(Chapters.begin)
	else if (Key.pressed(input, Z)) To(Chapters.zebra_and_ducks)
	else if (Key.pressed(input, K)) To(Chapters.kangaroo)
	else if (Key.pressed(input, D)) To(Chapters.dust_devil)
	else if (Key.pressed(input, W)) To(Chapters.campfire)
	else if (Key.pressed(input, A)) To(Chapters.approach(interior))
	else if (Key.pressed(input, R)) To(Chapters.roost(interior))
	else if (Key.pressed(input, O)) To(Chapters.order(interior))
	else if (Key.pressed(input, P)) To(Chapters.back_room(interior))
	else Stay

## What the step after a jump sends in place of the particle sources: every
## id the walk's sources use (DustDevil's, the Roost's, the back room's and
## the campfire's are all under 80), each emitting nothing, with a lifetime
## shorter than the step and a seed none of them has. Rocco ages each
## source's particles by its config of that step, so every particle left
## from where the walk was dies at once, wherever it was; and on the next
## step each real source starts its random sequence again from its own
## seed. The particles are gone for that one frame, then rise anew.
## Each stands where this step's real source of its id stands: Rocco spreads
## a step's new particles along the line from where the source stood the step
## before, so the next step's rise starts there, not on a line from the origin.
cleared_sources : List(Vocabulary.Emitter) -> List(Vocabulary.Emitter)
cleared_sources = |sources| List.repeat({}, 80).map_with_index(
	|_, i| {
		id = i.to_u64() + 1
		pos = match sources.find_first(|source| source.id == id) {
			Ok(source) => source.pos
			Err(_) => Emitter.default.pos
		}
		{ ..Emitter.default, id, pos, rate: 0.0, lifetime: 0.001, time_scale: 1.0, seed: 0 }
	},
)

## The Emitters among a Scene's root Nodes. The walk's Emitters all stand at
## the root, so each `pos` is a place in the world.
emitters_of : Vocabulary.Scene -> List(Vocabulary.Emitter)
emitters_of = |scene| scene.nodes.join_map(
	|node| match node {
		Emitter(emitter) => [emitter]
		_ => []
	},
)

## The line the page reads for the walk's state, which the engine writes to
## the console as `game: walk paused` or `game: walk walking`
## (game/web/index.html, walkSaid).
walk_said : [Walking, Standing] -> Str
walk_said = |walking| match walking {
	Walking => "walk walking"
	Standing => "walk paused"
}

## The angle one pixel of the 960 by 600 picture spans, for the Lattice
## shader: twice the tangent of half the camera's 1-radian field, over 600.
pixel_angle : F32
pixel_angle = 2.0 * half_field.tan() / 600.0

half_field : F32
half_field = 0.5

## How long before the cut to the porch the Roost's smoke starts to rise:
## as the jeep turns into the lot, so the wisps are up by the doors.
smoke_lead : F32
smoke_lead = -6.0

toggle : [Walking, Standing] -> [Walking, Standing]
toggle = |walking| match walking {
	Walking => Standing
	Standing => Walking
}

view : Model -> Vocabulary.Scene
view = |model| {
	interior = model.switches.interior
	# The road's things stand by the jeep's place, which stops at the tavern.
	along = Walk.along(model.walked)
	moment = Daylight.moment_at(Walk.fraction(along))
	since_cut = Walk.since_cut(model.walked)
	# What the walker looks at and what is in focus: the campfire's crew as
	# he passes, then the late model's stare, then the barkoo (Gaze).
	focus = Gaze.at(model.walked, interior)
	# At the bar, the walker drinks his beer, seen from his eyes (Drink).
	walk_camera = PushIn.focused(Walk.camera(model.walked, interior), focus)
	camera = if (interior) Drink.view(walk_camera, { since_cut, landing: Roost.landing }) else walk_camera
	indoors = if (interior) Roost.indoors(camera.eye) else 0.0
	# Through the curtain, the back room's thicker smoke comes in, and the
	# hall behind, never seen again, is left out but for its walls.
	back = if (interior) BackRoom.inside(camera.eye) else 0.0
	hall_shown = !BackRoom.hall_hidden(camera.eye)
	# Half a metre past the doors the walker never looks back out (Walk.roc's
	# path faces down the hall), so the road's things are left out from
	# there: that keeps the frames just inside within the room's draw budget.
	# The pond stays while the walk warms up at a start inside (Warm), since
	# Warm draws no water and its pipelines are made at the first draw.
	outside = indoors < 0.5
	smoke_clock = model.clock
	# The dust devil's dust runs on the walk's clock: still while paused or
	# held. The campfire's fire and the Roost's smoke run while held too, so a start inside (or
	# the loading screen's hold) shows it already risen; it starts as the
	# jeep turns into the lot, so it has risen by the doors.
	sources = List.join([
		if (outside) DustDevil.emitters({ walked: along, walking: model.clock > 0.0 and !model.held, eye: camera.eye, moment }) else [],
		if (outside and model.switches.campfire) Campfire.emitters({ seconds: model.seconds, clock: smoke_clock, eye: camera.eye, puff: model.ids.puff }) else [],
		if (interior and hall_shown and since_cut > smoke_lead) Roost.emitters({ smoke: model.ids.smoke, puff: model.ids.puff, clock: smoke_clock, seconds: model.seconds }) else [],
		if (interior and since_cut > smoke_lead) BackRoom.emitters({ smoke: model.ids.smoke, puff: model.ids.puff, clock: smoke_clock, seconds: model.seconds, since_cut, eye: camera.eye }) else [],
		if (Warm.warming(model.seconds, model.held)) [DustDevil.warm(camera.eye), Campfire.warm(camera.eye)] else [],
	])
	# Every Emitter is a root Node, so its place is in the world.
	particles =
		if (!model.switches.particles) []
		else if (model.fresh) cleared_sources(sources)
		else sources
	{
		..Scene.empty,
		camera,
		nodes: List.join([
			# The bar lamp's shadow light comes first once inside: the host
			# gives a shadow to the first directional light alone.
			Roost.shadow_light(indoors * (1.0 - 0.6 * back), model.switches.shadows),
			Daylight.lights(moment, model.switches.shadows),
			[Daylight.sun_disc(moment, camera.eye), Roadside.ground(model.switches.ground)],
			if (outside) Roadside.trees(model.ids, moment, along) else [],
			if (outside and model.switches.grass) Roadside.grass(model.ids, along) else [],
			if (outside and model.switches.towers) Roadside.towers(model.ids, moment, { seconds: model.seconds, lattice: model.switches.lattice, eye: camera.eye }) else [],
			if (outside and model.switches.zebras) Zebra.nodes(model.ids, { walked: along, seconds: model.seconds, moment }) else [],
			Warm.nodes(model.ids, { seconds: model.seconds, held: model.held, eye: camera.eye, on: model.switches }),
			if ((outside or Warm.warming(model.seconds, model.held)) and model.switches.pond) Pond.nodes({ seconds: model.seconds, moment }) else [],
			if (outside and model.switches.kangaroo) Kangaroo.nodes({ walked: along, eye: camera.eye, moment }) else [],
			if (outside and model.switches.campfire) Campfire.nodes({ seconds: model.seconds, moment, eye: camera.eye }) else [],
			if (outside and model.switches.tavern) Tavern.nodes({ seconds: model.seconds, moment, hollow: interior }) else [],
			if (interior) Roost.nodes({ seconds: model.seconds, moment, doors: Walk.doors_open(model.walked), eye: camera.eye, since_cut, hall_shown }) else [],
			if (interior and hall_shown) Drink.nodes({ camera, since_cut, landing: Roost.landing }) else [],
			if (interior) BackRoom.nodes({ moment, since_cut, seconds: model.seconds, curtain: Walk.curtain_open(model.walked), eye: camera.eye }) else [],
			particles.map(|source| Emitter(source)),
		]),
		environment: Daylight.environment(moment, model.ids, { shown: Walk.shown(model.walked, interior), bloom: model.switches.bloom, skyblend: model.switches.skyblend, indoors, back_room: back, focus: { share: focus.share, distance: Vec3.length(Vec3.sub(focus.on, camera.eye)) } }),
		# Past 70 m a tree's shadow is lost in the haze, so the maps stop there.
		shadow: { ..Shadow.balanced, distance: 70.0, normal_bias: 0.08 },
		# Values only for the shaders the walk loaded (Assets.names_for).
		shader_values: List.join([
			if (model.switches.grass) [Grass.scene(Assets.pack, { wind: 1.0, clock: model.seconds })] else [],
			if (model.switches.towers and model.switches.lattice) [Lattice.scene(Assets.pack, { eye: camera.eye, pixel_angle })] else [],
			if (model.switches.pond) [Pond.values(model.seconds)] else [],
		]),
		post: if (model.switches.antialias) [Post.after_tone_map(Antialias.draw(Assets.pack, Antialias.draw_default))] else [],
	}
}

expect init(Config.empty).commands.len() == 1

# O starts the walker a moment before his eyes meet the barkoo's, so her
# serve plays from the top.
expect {
	since = Walk.since_cut(Chapters.order(Bool.True))
	since < Walk.eye_contact and since > Walk.eye_contact - 1.5
}

# The walker turns from the bar just as he has finished his beer.
expect (Roost.landing.at + Drink.lasts - Walk.leaves_bar).abs() < 0.01

# The key steps the tests below take: one step of the game at 60 a second
# with `keys` pressed.
pressing : Model, List(Key) -> Model
pressing = |model, keys| (step(model, { ..Input.empty, pressed: keys.map(Key.code) }, QueryResults.empty, 1.0 / 60.0)).model

walking_model : Model
walking_model = (init(Config.empty)).model

# W starts the Worker Campfire chapter the same way from anywhere, at any
# time, walking or paused: the same place and the same clock, the
# particles cleared.
expect {
	from_start = pressing(walking_model, [W])
	later = pressing({ ..walking_model, walked: 290.0, seconds: 123.4 }, [W])
	inside = pressing({ ..walking_model, walked: 700.0, seconds: 300.0, walking: Standing }, [W])
	same = |a, b| a.walked == b.walked and a.seconds == b.seconds
	same(from_start, later) and same(from_start, inside) and from_start.walked == Chapters.campfire and from_start.fresh and !(pressing(from_start, [])).fresh
}

# The clock W sets is the one the walk reads there on its way from the
# start.
expect {
	there = pressing(walking_model, [W])
	(there.seconds - Walk.clock_at(Chapters.campfire)).abs() < 0.0001 and there.seconds > Chapters.campfire / Walk.pace
}

# The step after a jump clears the particles, and the next brings them
# back. Each clearer stands where that step's own source of its id stands.
expect {
	jumped = pressing(walking_model, [W])
	cleared = emitters_of(view(jumped))
	sources = emitters_of(view({ ..jumped, fresh: Bool.False }))
	stood = sources.all(|source| cleared.any(|clearer| clearer.id == source.id and clearer.pos == source.pos))
	cleared.len() == 80 and cleared.all(|clearer| clearer.rate == 0.0) and !sources.is_empty() and stood and emitters_of(view(pressing(jumped, []))) != cleared
}

# Right pauses the walk and steps one frame on; Left steps back to where
# it was, its clock with it; the particles run for the step on and hold for
# the step back.
expect {
	start = { ..walking_model, walked: 270.0, seconds: 80.0 }
	paused = pressing(start, [Space])
	on = pressing(paused, [Right])
	back = pressing(on, [Left])
	on_from_walking = pressing(start, [Right])
	stepped = on.walked > paused.walked and on.seconds > paused.seconds and on.clock > 0.0
	undone = (back.walked - paused.walked).abs() < 0.0005 and (back.seconds - paused.seconds).abs() < 0.0001 and back.clock == 0.0
	still = pressing(back, []).walked == back.walked and pressing(back, []).clock == 0.0
	stepped and undone and still and on_from_walking.walking == Standing
}
