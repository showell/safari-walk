app [init, launch, loaded, step, view] { linalg: "../rocco-engine/packages/linalg/main.roc", mesh: "../rocco-engine/packages/mesh/main.roc", pf: platform "../rocco-engine/platform/main.roc", roc: "0.1.0-rc1" }

import Antialias
import Assets
import BackRoom
import Campfire
import Chapters
import Daylight
import Drink
import DustDevil
import Grass
import Kangaroo
import Lattice
import Pond
import Roadside
import Roost
import Switches
import Tavern
import Walk
import Warm
import Zebra
import linalg.Vec3
import pf.Config
import pf.Key
import pf.Launch
import pf.Post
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
Model : { ids : Assets.Ids, walked : F32, seconds : F32, walking : [Walking, Standing], held : Bool, switches : Switches.Choices }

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
	model: { ids: Assets.unloaded, walked: start_at(Switches.from_args(config.args)), seconds: 0.0, walking: Walking, held: Bool.False, switches: Switches.from_args(config.args) },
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
## `?interior=0`, A, R, O and P all, the first sight of its sign); 5, 6 and 7, the keys they
## replace, still jump to the last three. 1, 2 and 3 jump to the first
## zebra's crossing, sunset and dusk, and 4 to the near radio mast. Space stops
## and starts the walk, and with it the walk's clock: the
## grass, the zebras and the aviation lamps stand still until it walks on.
## A jump while paused shows the new place and stays paused.
##
## Each time Space stops or starts the walk, the step logs it (`walk_said`),
## and the page reads that line to show or take down its paused notice: the
## game owns the paused state, and the page never guesses it from the keys.
step : Model, Vocabulary.Input, Vocabulary.QueryResults, F32 -> { model : Model, commands : List(Command) }
step = |model, input, _results, dt| {
	walking = if (Key.pressed(input, Space)) toggle(model.walking) else model.walking
	held = if (Key.pressed(input, Num0)) !model.held else model.held
	moving = if (held) Standing else walking
	# The walk's clock runs at Walk.tempo, a fifth faster than real time
	# (`?slow=` slows it for a probe).
	walk_dt = dt * Walk.tempo / model.switches.slow
	walked =
		if (Key.pressed(input, Num1)) 44.0
		else if (Key.pressed(input, Num2)) 170.0
		else if (Key.pressed(input, Num3)) 215.0
		else if (Key.pressed(input, Num4)) 95.0
		else if (Key.pressed(input, B)) Chapters.begin
		else if (Key.pressed(input, Z) or Key.pressed(input, Num5)) Chapters.zebra_and_ducks
		else if (Key.pressed(input, K) or Key.pressed(input, Num6)) Chapters.kangaroo
		else if (Key.pressed(input, D)) Chapters.dust_devil
		else if (Key.pressed(input, W)) Chapters.campfire
		else if (Key.pressed(input, A)) Chapters.approach(model.switches.interior)
		else if (Key.pressed(input, R) or Key.pressed(input, Num7)) Chapters.roost(model.switches.interior)
		else if (Key.pressed(input, O)) Chapters.order(model.switches.interior)
		else if (Key.pressed(input, P)) Chapters.back_room(model.switches.interior)
		else match moving {
			Walking => Walk.walked_after(model.walked, walk_dt, model.switches.interior)
			Standing => model.walked
		}
	seconds = match moving {
		Walking => model.seconds + walk_dt
		Standing => model.seconds
	}
	said = if (walking == model.walking) [] else [Log(walk_said(walking))]
	commands = if (model.switches.trace) List.append(said, Log("at ${walked.to_str()} ${seconds.to_str()}")) else said
	{ model: { ..model, walked, walking, held, seconds }, commands }
}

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
	# Inside, the late model's stare draws the view in on it (Roost.focus).
	focus = if (interior) Roost.focus(since_cut) else 0.0
	# At the bar, the walker drinks his beer, seen from his eyes (Drink).
	walk_camera = Roost.focused(Walk.camera(model.walked, interior), focus)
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
	smoke_clock = if (model.walking == Walking) Walk.tempo / model.switches.slow else 0.0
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
		]),
		# The dust devil's dust runs on the walk's clock: still while paused or
		# held. The campfire's fire and the Roost's smoke run while held too, so a start inside (or
		# the loading screen's hold) shows it already risen; it starts as the
		# jeep turns into the lot, so it has risen by the doors.
		emitters: if (!model.switches.particles) []
		else List.join([
			if (outside) DustDevil.emitters({ walked: along, walking: model.walking == Walking and !model.held, eye: camera.eye, moment }) else [],
			if (outside and model.switches.campfire) Campfire.emitters({ seconds: model.seconds, clock: smoke_clock, eye: camera.eye, puff: model.ids.puff }) else [],
			if (interior and hall_shown and since_cut > smoke_lead) Roost.emitters({ smoke: model.ids.smoke, puff: model.ids.puff, clock: smoke_clock, seconds: model.seconds }) else [],
			if (interior and since_cut > smoke_lead) BackRoom.emitters({ smoke: model.ids.smoke, puff: model.ids.puff, clock: smoke_clock, seconds: model.seconds, since_cut, eye: camera.eye }) else [],
			if (Warm.warming(model.seconds, model.held)) [DustDevil.warm(camera.eye), Campfire.warm(camera.eye)] else [],
		]),
		environment: Daylight.environment(moment, model.ids, { shown: Walk.shown(model.walked, interior), bloom: model.switches.bloom, skyblend: model.switches.skyblend, indoors, back_room: back, focus: { share: focus, distance: Vec3.length(Vec3.sub(Roost.focus_on, camera.eye)) } }),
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

# O lands the walker at the bar a moment before the barkeep starts to
# serve, so the order plays from the top.
expect {
	since = Walk.since_cut(Chapters.order(Bool.True))
	since < Roost.serve_starts and since > Roost.serve_starts - 1.5
}

# The walker turns from the bar just as he has finished his beer.
expect (Roost.landing.at + Drink.lasts - Walk.leaves_bar).abs() < 0.01
