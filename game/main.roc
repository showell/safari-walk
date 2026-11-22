app [init, launch, loaded, step, view] { linalg: "../rocco-engine/packages/linalg/main.roc", mesh: "../rocco-engine/packages/mesh/main.roc", pf: platform "../rocco-engine/platform/main.roc", roc: "0.1.0-rc1" }

import Assets
import Daylight
import Grass
import Roadside
import Walk
import Zebra
import pf.Config
import pf.Key
import pf.Launch
import pf.Scene
import pf.Shadow
import pf.Vocabulary exposing [Command, Manifest]

## The walk so far. `walked` sets the place and the hour; `seconds` drives
## what moves on its own: the wind, the zebra's legs and the aviation lamps.
Model : { ids : Assets.Ids, walked : F32, seconds : F32, walking : [Walking, Standing] }

launch : Vocabulary.Config -> Vocabulary.Launch
launch = |_config| {
	..Launch.default,
	window: { ..Launch.default.window, title: "Safari Walk", width: 1280, height: 720, high_dpi: Bool.False },
	step_hz: 60,
	shadow_cascades: 2,
}

init : Vocabulary.Config -> { model : Model, commands : List(Command) }
init = |_config| {
	model: { ids: Assets.unloaded, walked: 0.0, seconds: 0.0, walking: Walking },
	commands: [Load({ pack: Assets.pack, assets: Assets.names })],
}

loaded : Model, Str, Manifest -> Model
loaded = |model, _pack, manifest| { ..model, ids: Assets.ids_from_manifest(manifest) }

## 1, 2 and 3 jump to the first zebra's crossing, sunset and dusk, and 4 to the near
## radio mast. Space stops and starts the walk; time runs on, so the grass, the zebra
## and the aviation lamps still move.
step : Model, Vocabulary.Input, Vocabulary.QueryResults, F32 -> { model : Model, commands : List(Command) }
step = |model, input, _results, dt| {
	walking = if (Key.pressed(input, Space)) toggle(model.walking) else model.walking
	walked =
		if (Key.pressed(input, Num1)) 44.0
		else if (Key.pressed(input, Num2)) 200.0
		else if (Key.pressed(input, Num3)) 260.0
		else if (Key.pressed(input, Num4)) 95.0
		else match walking {
			Walking => Walk.walked_after(model.walked, dt)
			Standing => model.walked
		}
	{ model: { ..model, walked, walking, seconds: model.seconds + dt }, commands: [] }
}

toggle : [Walking, Standing] -> [Walking, Standing]
toggle = |walking| match walking {
	Walking => Standing
	Standing => Walking
}

view : Model -> Vocabulary.Scene
view = |model| {
	moment = Daylight.moment_at(Walk.fraction(model.walked))
	camera = Walk.camera(model.walked)
	{
		..Scene.empty,
		camera,
		nodes: List.join([
			Daylight.lights(moment),
			[Daylight.sun_disc(moment, camera.eye), Roadside.ground],
			Roadside.trees(model.ids, moment, model.walked),
			Roadside.grass(model.ids, model.walked),
			Roadside.towers(model.ids, moment, model.seconds),
			Zebra.nodes(model.ids, { walked: model.walked, seconds: model.seconds, moment }),
		]),
		environment: Daylight.environment(moment, model.ids, Walk.shown(model.walked)),
		shadow: { ..Shadow.balanced, distance: 110.0, normal_bias: 0.08 },
		shader_values: [Grass.scene(Assets.pack, { wind: 1.0 })],
	}
}

expect init(Config.empty).commands.len() == 1
