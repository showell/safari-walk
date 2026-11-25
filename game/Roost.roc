import Assets
import Daylight
import Kangaroo
import Tavern
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Emitter
import pf.Light
import pf.Material
import pf.Pose
import pf.Vocabulary

## The Roo's Roost from inside: the tavern's long hall, 36 m deep and 16 m
## wide, that the walker enters at the end of the ride (Walk.roc's visit).
## The building is drawn hollow here, with its swinging doors and two front
## windows open to the dusk; Tavern.roc draws its sign.
##
## Coming in, the bar runs down the left wall, its bottles and a small copy
## of the neon sign at its far end, where the barkeep stands; six booths
## stand along the right wall, each under a hanging lamp; tables crowd the
## floor between, with posts down the hall and beams across a low ceiling;
## the card table stands near the doors, and the pool table and a glowing
## jukebox fill the back. The room is dim and reads clearly: warm pools of
## light at the bar, the booths, the tables and the pool table, blue spill
## from the neon, and only a thin fog that dims the far end a little
## (Daylight.environment). The smoke is the smokers' own, thin wisps rising
## from their cigarettes, swelling and fading over them: Rocco's particles
## (`Roost.emitters`). The bar lamp is the one light that casts
## shadows: Rocco gives one shadow-casting light, a directional one, so it
## shines down from over the bar across the whole room, faintly.
##
## The cast: the kangaroo from the road as the barkeep; Rivet,
## a barrel-bodied robot on a bar stool; the road's zebra in a waistcoat,
## standing at the bar; at the card table, three early-model robots of
## different builds and a later model, big, sleek and humanoid, the jaded,
## suspicious one, which turns its head to stare at the walker coming in
## (`Roost.late_look`), the room's first motion; a prospector asleep in the
## first booth; a hooded stranger alone in the far booth; and two humans at
## the pool table, one bent over a shot, the other waiting with a cue.
##
## Everything is Rocco's primitives, in the materials the walk already
## draws with (plain, metallic and glowing), and the smoke is Rocco's
## particles, whose pipeline the dust devil already has, so the room makes
## no new pipeline.
Roost := [].{

	## How far inside the walker is: 0 out on the porch, 1 a pace past the
	## doors. The room's fog and the bar lamp's light come in with it.
	indoors : Vocabulary.Vec3 -> F32
	indoors = |eye| smooth((wall_x + 0.4 - eye.x) / 1.8)

	## The room, its cast and its lights, with the doors `doors` radians
	## open (Walk.doors_open), the sign's misfire on the walk's clock, and
	## the late model's look at the walker's `eye`,
	## `since_cut` seconds after the cut to the porch (Walk.since_cut).
	nodes : Assets.Ids, { seconds : F32, moment : Daylight.Moment, doors : F32, eye : Vocabulary.Vec3, since_cut : F32 } -> List(Vocabulary.Node)
	nodes = |ids, { seconds, moment, doors, eye, since_cut }| {
		draws = List.join([shell(Daylight.dusk_tint(moment), doors), hall, bar, booths, tables, back_of_room, cast(ids, Roost.late_look(eye, since_cut)), smokers, smoking_robot])
		numbered = draws.map_with_index(|draw, i| Draw({ ..draw, id: first_id + i }))
		inside_sign = Tavern.neon_line({ first_id: sign_first_id, origin: sign_origin, frame: Quat.from_yaw(3.1415927), height: 0.3, tube_width: 0.035, seconds })
		front_sign = Tavern.neon_line({ first_id: front_sign_first_id, origin: front_sign_origin, frame: Quat.from_yaw(1.5707964), height: front_sign_height, tube_width: 0.07, seconds })
		List.join([numbered, barkeep_and_beer(since_cut), inside_sign, front_sign, lights, lamp_lights(Roost.indoors(eye) > 0.0)])
	}

	## How far through serving the walker a beer the barkeep is, `since_cut`
	## seconds after the cut, as the walker comes to the bar: it turns away
	## to the back bar (0.7 s), closes its paws on a glass there, turns back
	## with it (0.7 s), leans over the counter and sets it down in front of
	## the walker (0.8 s), lets go, and straightens up again (0.7 s).
	## `holding` while the glass is in its paws, `landed` once it stands on
	## the counter.
	serving : F32 -> { serve : { turn : F32, reach : F32, hold : F32 }, holding : Bool, landed : Bool }
	serving = |since_cut| {
		t = since_cut - serve_starts
		turn =
			if (t < 0.7) ease(t / 0.7)
			else if (t < 1.1) 1.0
			else 1.0 - ease((t - 1.1) / 0.7)
		reach =
			if (t < 2.9) ease((t - 1.8) / 0.8)
			else 1.0 - ease((t - 2.9) / 0.7)
		hold =
			if (t < sets_down) smooth((t - 0.7) / 0.15)
			else 1.0 - smooth((t - sets_down) / 0.2)
		{ serve: { turn, reach, hold }, holding: t >= 0.85 and t < sets_down, landed: t >= sets_down }
	}

	## When the barkeep starts to serve, in seconds after the cut: as the
	## walker comes round to the bar (Walk.roc's path stops there 32 s after
	## the cut), so the beer is set down a second after the walker stops.
	serve_starts : F32
	serve_starts = 30.5

	## The bar lamp's light from above, the one that casts shadows, brought in
	## by `share` (Roost.indoors) as the walker comes through the doors; it
	## goes first in the Scene, since the host gives a shadow only to the
	## first directional light. Outside, there is none, and the sun (set by
	## then) keeps the shadows.
	shadow_light : F32, Bool -> List(Vocabulary.Node)
	shadow_light = |share, shadows| {
		colour = scale(warm, 0.3 * share)
		if (share <= 0.0) []
		else if (shadows) [Light(Light.sun(lamp_down, colour))]
		else [Light(Light.directional(lamp_down, colour))]
	}

	## The smokers' smoke (the two smokers and the smoking robot), two
	## particle sources each: a thin trickle of wisps off the cigarette's tip,
	## drawn with the `smoke` sprite, and the puffs each breathes out every
	## few seconds, drawn with the round `puff` sprite. Both run on the walk's
	## clock `clock`: the walk's tempo while walking, 0 while paused, so Space
	## holds the smoke still. `seconds` is the walk's clock, which times the
	## breaths (`Roost.puff_rate`).
	emitters : { smoke : U32, puff : U32, clock : F32, seconds : F32 } -> List(Vocabulary.Emitter)
	emitters = |{ smoke, puff, clock, seconds }| {
		people = smoker_seats.map_with_index(
			|s, i| {
				turn = facing_turn(s.facing)
				[
					cigarette_smoke({ id: smoke_first_id + i.to_u64(), tip: Vec3.add(s.seat, Quat.rotate(smoker_tip(s.hip), turn)), seed: s.seed, smoke, clock }),
					breath({ id: puff_first_id + i.to_u64(), mouth: Vec3.add(s.seat, Quat.rotate(smoker_mouth(s.hip), turn)), toward: s.facing, seed: s.seed, puff, clock, rate: Roost.puff_rate(seconds + s.breath) }),
				]
			},
		)
		robot = [
			cigarette_smoke({ id: smoke_first_id + 9, tip: Vec3.add(smoking_robot_seat, Quat.rotate(Vec3.scale(robot_cigarette, smoking_robot_size), smoking_robot_frame)), seed: 307, smoke, clock }),
			breath({ id: puff_first_id + 9, mouth: Vec3.add(smoking_robot_seat, Quat.rotate(Vec3.scale(robot_mouth, smoking_robot_size), smoking_robot_frame)), toward: { x: 0.0, y: 0.0, z: 1.0 }, seed: 311, puff, clock, rate: Roost.puff_rate(seconds + robot_breath) }),
		]
		List.join(List.append(people, robot))
	}

	## How fast a smoker breathes out puffs, `seconds` into its own cycle:
	## a breath every `breath_every` seconds, the puffs coming out over
	## `breath_length` seconds, swelling to a peak and easing off (a raised
	## sine), about nine puffs a breath, and none between, when only the
	## cigarette's trickle rises.
	puff_rate : F32 -> F32
	puff_rate = |seconds| {
		into = seconds - breath_every * (seconds / breath_every).div_floor_by(1.0)
		if (into >= breath_length) 0.0
		else {
			s = (3.1415927 * into / breath_length).sin()
			breath_peak * s * s
		}
	}

	## How many point lights the room adds, for the page's report.
	point_lights : U64
	point_lights = lights.len() + spot_lamps.len()

	## The late model's look at the walker, `since_cut` seconds after the
	## cut to the porch: as the walker comes through the doors, before
	## anything else in the room moves, its head turns from the cards to stare
	## straight at the walker's `eye` (0.5 s), holds that distrustful look
	## (1 s), then turns back to the cards (0.7 s), each turn eased at both ends so it
	## reads as deliberate. `share` is how far into the look it is, from 0 at
	## the cards to 1 on the walker; `yaw` and `pitch` turn and tilt the head
	## in the robot's own frame (pitch down is positive), and its eyes
	## brighten with the share.
	late_look : Vocabulary.Vec3, F32 -> { share : F32, yaw : F32, pitch : F32 }
	late_look = |eye, since_cut| {
		t = since_cut - look_starts
		share =
			if (t <= 0.0) 0.0
			else if (t < 0.5) ease(t / 0.5)
			else if (t < 1.5) 1.0
			else if (t < 2.2) 1.0 - ease((t - 1.5) / 0.7)
			else 0.0
		neck = Vec3.add(late_seat, Quat.rotate(Vec3.scale(late_neck, late_size), late_frame))
		toward = Quat.rotate(Vec3.sub(eye, neck), Quat.conjugate(late_frame))
		level = (toward.x * toward.x + toward.z * toward.z).sqrt()
		stare_yaw = F32.max(-1.9, F32.min(1.9, F32.atan2({ x: toward.z, y: toward.x })))
		stare_pitch = 0.0 - F32.atan2({ x: level, y: toward.y })
		{ share, yaw: share * stare_yaw, pitch: cards_pitch + share * (stare_pitch - cards_pitch) }
	}

	## When the late model's look begins, in seconds after the cut to the
	## porch: the walker is just through the doors (Walk.roc's path passes
	## the doorway about 3 s after the cut).
	look_starts : F32
	look_starts = 3.6

	## How far the view has drawn in on the late model, from 0 to 1,
	## `since_cut` seconds after the cut: as its stare begins, the focus
	## tightens very gently over 1.5 s, holds through the stare and a beat
	## past it, once the robot has turned back to ignore the walker, then
	## relaxes over 2 s. main.roc narrows the eye's field toward it and
	## Daylight.environment thickens the smoke beyond it.
	focus : F32 -> F32
	focus = |since_cut| {
		t = since_cut - look_starts
		if (t <= 0.0) 0.0
		else if (t < 1.5) ease(t / 1.5)
		else if (t < 2.6) 1.0
		else if (t < 4.6) 1.0 - ease((t - 2.6) / 2.0)
		else 0.0
	}

	## The eye drawn in on the late model by `share` (Roost.focus): turned
	## part way toward its head and its field narrowed a fifth, a slow, slight
	## push-in.
	focused : Vocabulary.Camera, F32 -> Vocabulary.Camera
	focused = |camera, share|
		if (share <= 0.0) camera
		else {
			ahead = Vec3.sub(camera.target, camera.eye)
			toward = Vec3.normalize(Vec3.sub(Roost.focus_on, camera.eye))
			look = Vec3.normalize(Vec3.lerp(Vec3.normalize(ahead), toward, 0.6 * share))
			{ ..camera, target: Vec3.add(camera.eye, Vec3.scale(look, Vec3.length(ahead))), fov_y: camera.fov_y * (1.0 - 0.2 * share) }
		}

	## What the focus draws in on: the late model's head, as it sits.
	focus_on : Vocabulary.Vec3
	focus_on = Vec3.add(late_seat, Quat.rotate(Vec3.add(Vec3.scale(late_neck, late_size), { x: 0.0, y: 0.2, z: 0.0 }), late_frame))
}

## The smoke's first particle source id: the dust devil's are 1 to 4.
smoke_first_id : U64
smoke_first_id = 11

## The puffs' sources' ids: past the trickles' (11, 12 and the robot's 20).
puff_first_id : U64
puff_first_id = 21

## The front wall's x, the room's middle along z and the floor's top: the
## porch and the floor inside stand 0.24 m up.
wall_x : F32
wall_x = Tavern.front.x

mid_z : F32
mid_z = Tavern.front.z

floor : F32
floor = 0.24

## The hall's depth from the front wall to the back, and its half width.
depth : F32
depth = 36.0

half_width : F32
half_width = 8.0

## A place in the room: `dx` metres in from the front wall, `y` up, and `dz`
## across from the room's middle, + toward the bar's wall (the walker's left
## coming in, +z), - toward the booths'.
at : F32, F32, F32 -> Vocabulary.Vec3
at = |dx, y, dz| { x: wall_x - dx, y, z: mid_z + dz }

## The room's draws are numbered from here, in the order `nodes` lists them,
## clear of the road's trees (from 1000) and grass (from 100000); the inside
## sign's from `sign_first_id`.
first_id : U64
first_id = 20000

sign_first_id : U64
sign_first_id = 19000

front_sign_first_id : U64
front_sign_first_id = 19100

## The neon over the porch, on the false front, facing the forecourt, so
## the walker climbing out of the jeep sees the name over the doors (the
## sign by the road faces back up the road): its letters' height, and the
## line's left end as the walker reads it, its middle over the doors.
front_sign_height : F32
front_sign_height = 0.7

front_sign_origin : Vocabulary.Vec3
front_sign_origin = at(-0.14, 4.35, Tavern.front.door_z - mid_z + Tavern.text_width * front_sign_height / 2.0)

## Where the walker stops at the bar (the last key of Walk.roc's path), and
## where the barkeep stands, behind the bar near its far end, facing that
## place, drawn up tall so its arms and paws show over the counter.
stand_at_bar : Vocabulary.Vec3
stand_at_bar = at(26.0, 0.0, 5.2)

barkeep_at : Vocabulary.Vec3
barkeep_at = at(26.0, floor + 0.41, 7.1)

## Seconds into serving when the glass stands on the counter.
sets_down : F32
sets_down = 2.6

## Where the beer stands on the counter, straight in front of the walker
## and the barkeep, and how high the barkeep's paws hold the glass.
beer_spot : Vocabulary.Vec3
beer_spot = at(26.0, floor + 1.16, 6.42)

grip : F32
grip = 0.075

## The barkeep, serving, and the beer: in its paws while it holds the
## glass, on the counter once set down. The beer's draws are numbered from
## 19600.
barkeep_and_beer : F32 -> List(Vocabulary.Node)
barkeep_and_beer = |since_cut| {
	{ serve, holding, landed } = Roost.serving(since_cut)
	keep = { at: barkeep_at, facing: Vec3.sub(stand_at_bar, barkeep_at), serve, reach_to: Vec3.add(beer_spot, { x: 0.0, y: grip, z: 0.0 }) }
	glass =
		if (landed) beer(beer_spot)
		else if (holding) beer(Vec3.sub(Kangaroo.paws_at(keep), { x: 0.0, y: grip, z: 0.0 }))
		else []
	List.join([Kangaroo.barkeep({ at: keep.at, facing: keep.facing, light: white, serve, reach_to: keep.reach_to }), glass.map_with_index(|draw, i| Draw({ ..draw, id: 19600 + i }))])
}

## A glass of beer standing on `base`: the amber beer, a touch aglow as the
## lamp shines through it, under a white head of foam, domed a little.
beer : Vocabulary.Vec3 -> List(Vocabulary.Draw)
beer = |base| [
	{ ..piece(Cylinder, Vec3.add(base, { x: 0.0, y: 0.065, z: 0.0 }), { x: 0.08, y: 0.13, z: 0.08 }, Quat.identity, { r: 0.62, g: 0.32, b: 0.04 }), material: glossy, glow: { r: 0.09, g: 0.035, b: 0.0 } },
	piece(Cylinder, Vec3.add(base, { x: 0.0, y: 0.143, z: 0.0 }), { x: 0.084, y: 0.028, z: 0.084 }, Quat.identity, foam),
	piece(Sphere, Vec3.add(base, { x: 0.0, y: 0.157, z: 0.0 }), { x: 0.082, y: 0.026, z: 0.082 }, Quat.identity, foam),
]

foam : Vocabulary.Rgb
foam = { r: 0.93, g: 0.9, b: 0.82 }

## The small neon sign over the back bar, behind the barkeep: the line's
## left end as the walker reads it, facing the bar's wall, so the line runs
## toward the front wall.
sign_origin : Vocabulary.Vec3
sign_origin = at(26.6 - 1.22, 2.35, 7.87)

white : Vocabulary.Rgb
white = { r: 1.0, g: 1.0, b: 1.0 }

warm : Vocabulary.Rgb
warm = { r: 3.2, g: 1.7, b: 0.55 }

neon : Vocabulary.Rgb
neon = { r: 0.25, g: 1.6, b: 6.0 }

## The direction the bar lamp's shadow light shines: down, a little toward
## the back of the room and the booths.
lamp_down : Vocabulary.Vec3
lamp_down = Vec3.normalize({ x: -0.22, y: -1.0, z: -0.12 })

wood : Vocabulary.Rgb
wood = { r: 0.42, g: 0.28, b: 0.17 }

dark_wood : Vocabulary.Rgb
dark_wood = { r: 0.2, g: 0.11, b: 0.06 }

leather : Vocabulary.Rgb
leather = { r: 0.32, g: 0.06, b: 0.04 }

brass : Vocabulary.Rgb
brass = { r: 0.62, g: 0.45, b: 0.2 }

stone : Vocabulary.Rgb
stone = { r: 0.38, g: 0.36, b: 0.33 }

amber : Vocabulary.Rgb
amber = { r: 0.5, g: 0.25, b: 0.05 }

skin : Vocabulary.Rgb
skin = { r: 0.55, g: 0.38, b: 0.28 }

metal : Material.Override
metal = { ..Material.default, properties: [Metallic(0.85), Roughness(0.38)] }

glossy : Material.Override
glossy = { ..Material.default, properties: [Roughness(0.15)] }

## A primitive: centre, size, turn and colour.
piece : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
piece = |shape, pos, size, rot, colour| { ..Draw.default, mesh: Mesh.primitive(shape), pos, scale: size, rot, tint: colour }

## A box, square to the room.
block : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb -> Vocabulary.Draw
block = |pos, size, colour| piece(Cube, pos, size, Quat.identity, colour)

## A box or cylinder from `a` to `b`, `width` thick.
rod : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, F32, Vocabulary.Rgb -> Vocabulary.Draw
rod = |shape, a, b, width, colour| {
	span = Vec3.sub(b, a)
	piece(shape, Vec3.scale(Vec3.add(a, b), 0.5), { x: width, y: Vec3.length(span), z: width }, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)), colour)
}

## A primitive that glows `glow`, takes no light and casts no shadow.
lamp_glow : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
lamp_glow = |shape, pos, size, rot, glow| {
	..piece(shape, pos, size, rot, { r: 0.0, g: 0.0, b: 0.0 }),
	glow,
	casts_shadow: Bool.False,
	material: { ..Material.default, properties: [Unlit(Bool.True)] },
}

no_shadow : Vocabulary.Draw -> Vocabulary.Draw
no_shadow = |draw| { ..draw, casts_shadow: Bool.False }

## The draws of a figure built in its own frame (y up, +z its front), set
## down at `root` and turned to face `facing`.
figure : Vocabulary.Vec3, Vocabulary.Vec3, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
figure = |root, facing, draws| placed(root, facing_turn(facing), draws)

## The turn that faces a figure's +z along `facing`, level.
facing_turn : Vocabulary.Vec3 -> Quat.Quat
facing_turn = |facing| Quat.between({ x: 0.0, y: 0.0, z: 1.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))

## Draws built in their own frame, turned by `turn` and set down at `root`.
placed : Vocabulary.Vec3, Quat.Quat, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
placed = |root, turn, draws| draws.map(|draw| { ..draw, pos: Vec3.add(root, Quat.rotate(draw.pos, turn)), rot: Quat.mul(turn, draw.rot) })

## Draws built in their own frame, grown `k` times about its origin.
grown : F32, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
grown = |k, draws| draws.map(|draw| { ..draw, pos: Vec3.scale(draw.pos, k), scale: Vec3.scale(draw.scale, k) })

## The building, hollow: floor, ceiling and walls, the front wall round its
## doorway and two windows, the roof, a false front over the porch, the
## chimney, the porch, the lamp post by the road, warm windows down the end
## the road faces, and the batwing doors `doors` radians open. The outside
## takes the dusk's `light`, as the closed building did. The ceiling, the
## roof and the walls cast no shadow, so the bar lamp's light from above
## reaches into the room.
shell : Vocabulary.Rgb, F32 -> List(Vocabulary.Draw)
shell = |light, doors| {
	walls = tinted(wood, light)
	trim = tinted({ r: 0.16, g: 0.1, b: 0.06 }, light)
	roof = tinted({ r: 0.32, g: 0.12, b: 0.08 }, light)
	pitch = 0.32
	rise = half_width * pitch.sin() / pitch.cos()
	middle = depth / 2.0
	door_dz = Tavern.front.door_z - mid_z
	hinge_a = at(0.0, 1.265, door_dz - 0.65)
	hinge_b = at(0.0, 1.265, door_dz + 0.65)
	open_a = { x: 0.0 - doors.sin(), y: 0.0, z: doors.cos() }
	open_b = { x: 0.0 - doors.sin(), y: 0.0, z: 0.0 - doors.cos() }
	List.join([
		[
			block(at(middle, 0.12, 0.0), { x: depth, y: 0.24, z: 2.0 * half_width }, { r: 0.2, g: 0.12, b: 0.07 }),
			block(at(middle, 3.7, 0.0), { x: depth, y: 0.2, z: 2.0 * half_width }, { r: 0.12, g: 0.08, b: 0.05 }),
			block(at(depth, 1.9, 0.0), { x: 0.2, y: 3.8, z: 2.0 * half_width + 0.2 }, walls),
			block(at(middle, 1.9, half_width), { x: depth + 0.2, y: 3.8, z: 0.2 }, walls),
			block(at(middle, 1.9, 0.0 - half_width), { x: depth + 0.2, y: 3.8, z: 0.2 }, walls),
			# The front wall: above the door and the windows, then the pieces
			# between them, and under each window.
			block(at(0.0, 3.05, 0.0), { x: 0.2, y: 1.5, z: 2.0 * half_width }, walls),
			block(at(0.0, 1.15, -5.5), { x: 0.2, y: 2.3, z: 5.0 }, walls),
			block(at(0.0, 1.15, -0.825), { x: 0.2, y: 2.3, z: 1.15 }, walls),
			block(at(0.0, 1.15, 1.425), { x: 0.2, y: 2.3, z: 0.75 }, walls),
			block(at(0.0, 1.15, 5.7), { x: 0.2, y: 2.3, z: 4.6 }, walls),
			block(at(0.0, 0.5, -2.2), { x: 0.2, y: 1.0, z: 1.6 }, walls),
			block(at(0.0, 0.5, 2.6), { x: 0.2, y: 1.0, z: 1.6 }, walls),
			# The roof's two slopes, its ridge down the hall, the back gable,
			# the false front and the chimney.
			piece(Cube, at(middle, 3.8 + rise / 2.0, half_width / 2.0), { x: depth + 0.6, y: 0.16, z: half_width / pitch.cos() + 0.4 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, pitch), roof),
			piece(Cube, at(middle, 3.8 + rise / 2.0, 0.0 - half_width / 2.0), { x: depth + 0.6, y: 0.16, z: half_width / pitch.cos() + 0.4 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.0 - pitch), roof),
			block(at(depth, 3.8 + rise / 2.0, 0.0), { x: 0.2, y: rise, z: half_width }, walls),
			block(at(-0.02, 5.2, 0.0), { x: 0.2, y: 2.8, z: 2.0 * half_width + 0.4 }, walls),
			block(at(28.0, 5.9, -4.5), { x: 0.6, y: 2.2, z: 0.6 }, tinted(stone, light)),
		].map(no_shadow),
		[
			# The porch: floor, roof, two posts and the rails.
			block(at(-1.1, 0.12, 0.0), { x: 2.2, y: 0.24, z: 8.0 }, trim),
			block(at(-1.2, 2.65, 0.0), { x: 2.6, y: 0.12, z: 8.4 }, trim),
			block(at(-2.1, 1.35, -3.8), { x: 0.16, y: 2.5, z: 0.16 }, trim),
			block(at(-2.1, 1.35, 3.8), { x: 0.16, y: 2.5, z: 0.16 }, trim),
			block(at(-2.1, 1.04, -2.2), { x: 0.08, y: 0.08, z: 3.2 }, trim),
			block(at(-2.1, 1.04, 2.6), { x: 0.08, y: 0.08, z: 2.4 }, trim),
			# The lamp post at the road, as the closed building has it.
			block({ x: -3.0, y: 1.7, z: mid_z + 9.0 }, { x: 0.12, y: 3.4, z: 0.12 }, trim),
			lamp_glow(Cube, { x: -3.0, y: 3.5, z: mid_z + 9.0 }, { x: 0.3, y: 0.3, z: 0.3 }, Quat.identity, scale(warm, 2.0)),
			# The batwing doors, each hung at its side of the doorway.
			piece(Cube, Vec3.add(hinge_a, Vec3.scale(open_a, 0.325)), { x: 0.05, y: 1.15, z: 0.63 }, Quat.from_yaw(0.0 - doors), trim),
			piece(Cube, Vec3.add(hinge_b, Vec3.scale(open_b, 0.325)), { x: 0.05, y: 1.15, z: 0.63 }, Quat.from_yaw(doors), trim),
		],
		# Warm windows down the end the road faces.
		[4.3, 10.0, 16.0, 22.0, 28.0, 33.0].map(|dx| lamp_glow(Cube, at(dx, 1.6, half_width + 0.13), { x: 1.1, y: 0.9, z: 0.06 }, Quat.identity, warm)),
	])
}

## The hall's bones: beams across under the low ceiling, and posts down
## either side of the walk between the tables, which give the long room its
## depth.
hall : List(Vocabulary.Draw)
hall = {
	beams = [4.5, 9.0, 13.5, 18.0, 22.5, 27.0, 31.5].map(|dx| no_shadow(block(at(dx, 3.45, 0.0), { x: 0.25, y: 0.3, z: 2.0 * half_width - 0.1 }, dark_wood)))
	posts = List.join([9.0, 18.0, 27.0].map(|dx| [block(at(dx, 1.9, -4.4), { x: 0.22, y: 3.5, z: 0.22 }, dark_wood), block(at(dx, 1.9, 4.0), { x: 0.22, y: 3.5, z: 0.22 }, dark_wood)]))
	List.join([beams, posts])
}

## Where the lamps hang over the bar, each over someone the walker should
## see: Rivet, the zebra, the smoking robot, the barkeep, and the smoker at
## the bar's end.
bar_lamps : List(F32)
bar_lamps = [5.5, 12.8, 22.0, 26.0, 29.0]

## The two bar lamps whose light casts shadows once the walker is inside:
## the smoking robot's and the barkeep's. Each is a Spot shining down from
## under its shade, and Rocco draws one shadow map for each (main.roc's
## Launch keeps room for two beside the Sun's two cascades). Outside, where
## the room's corners hide them, they are plain point lights, so the road
## pays for no Spot shadow pass.
spot_lamps : List(F32)
spot_lamps = [22.0, 26.0]

## The bar down the left wall: the counter and its top, a brass foot rail,
## the back bar's cabinet and two shelves of bottles near the barkeep,
## stools, and three lamps over the counter.
bar : List(Vocabulary.Draw)
bar = {
	counter = [
		block(at(17.0, floor + 0.55, 6.5), { x: 26.0, y: 1.1, z: 0.6 }, dark_wood),
		{ ..block(at(17.0, floor + 1.13, 6.48), { x: 26.2, y: 0.06, z: 0.78 }, wood), material: glossy },
		{ ..rod(Cylinder, at(4.0, 0.42, 6.08), at(30.0, 0.42, 6.08), 0.05, brass), material: metal },
		block(at(17.1, floor + 0.45, 7.65), { x: 25.8, y: 0.9, z: 0.5 }, dark_wood),
		block(at(24.5, 1.55, 7.76), { x: 11.0, y: 0.05, z: 0.28 }, wood),
		block(at(24.5, 2.05, 7.76), { x: 11.0, y: 0.05, z: 0.28 }, wood),
	]
	bottles = List.join(
		[1.58, 2.08].map(
			|shelf| List.repeat({}, 18).map_with_index(
				|_, i| {
					tall = 0.2 + 0.04 * (i % 3).to_f32() + (if (shelf > 2.0) 0.03 else 0.0)
					{ ..piece(Cylinder, at(19.6 + 0.55 * i.to_f32() + (if (shelf > 2.0) 0.2 else 0.0), shelf + tall / 2.0, 7.76), { x: 0.075, y: tall, z: 0.075 }, Quat.identity, glass(i)), material: glossy }
				},
			),
		),
	)
	stools = List.join([5.0, 7.0, 9.5, 11.5, 14.5, 17.0, 19.5, 22.0, 29.0].map(|dx| stool(at(dx, floor, 5.85), 0.78, 0.36)))
	lamps = List.join(bar_lamps.map(|dx| hanging_lamp(at(dx, 0.0, lamp_dz(dx)), { shade: { r: 0.05, g: 0.16, b: 0.07 }, width: 0.55, bulb: if (dx == barkeep_lamp) barkeep_bulb else 2.5 })))
	List.join([counter, bottles, stools, lamps])
}

## A bottle's glass, in turn: amber, green, clear and a deep red.
glass : U64 -> Vocabulary.Rgb
glass = |i| match i % 4 {
	0 => amber
	1 => { r: 0.08, g: 0.3, b: 0.1 }
	2 => { r: 0.55, g: 0.6, b: 0.55 }
	_ => { r: 0.35, g: 0.05, b: 0.05 }
}

## A stool on the floor at `foot`, its seat `high` up and `wide` across.
stool : Vocabulary.Vec3, F32, F32 -> List(Vocabulary.Draw)
stool = |foot, high, wide| [
	piece(Cylinder, Vec3.add(foot, { x: 0.0, y: high - 0.03, z: 0.0 }), { x: wide, y: 0.06, z: wide }, Quat.identity, leather),
	{ ..piece(Cylinder, Vec3.add(foot, { x: 0.0, y: high / 2.0, z: 0.0 }), { x: wide / 6.0, y: high, z: wide / 6.0 }, Quat.identity, brass), material: metal },
]

## A lamp hung from the ceiling over `under` (its x and z): a cord, a shade
## and a glowing bulb.
hanging_lamp : Vocabulary.Vec3, { shade : Vocabulary.Rgb, width : F32, bulb : F32 } -> List(Vocabulary.Draw)
hanging_lamp = |under, { shade, width, bulb }| [
	no_shadow(block({ ..under, y: 3.2 }, { x: 0.02, y: 0.8, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
	no_shadow(piece(Cylinder, { ..under, y: 2.8 }, { x: width, y: 0.22, z: width }, Quat.identity, shade)),
	lamp_glow(Sphere, { ..under, y: 2.68 }, { x: 0.14, y: 0.14, z: 0.14 }, Quat.identity, scale(warm, bulb)),
]

## Where each booth stands, metres in from the front wall.
booth_places : List(F32)
booth_places = [3.0, 7.0, 11.0, 15.0, 19.0, 23.0]

## Six booths along the right wall: a table, two benches with high backs,
## and a lamp over each.
booths : List(Vocabulary.Draw)
booths = List.join(
	booth_places.map(
		|dx| List.join([
			[
				block(at(dx, floor + 0.75, -7.15), { x: 0.8, y: 0.06, z: 1.4 }, wood),
				block(at(dx, floor + 0.36, -7.2), { x: 0.14, y: 0.72, z: 0.14 }, dark_wood),
				block(at(dx - 0.75, floor + 0.225, -7.15), { x: 0.45, y: 0.45, z: 1.5 }, leather),
				block(at(dx + 0.75, floor + 0.225, -7.15), { x: 0.45, y: 0.45, z: 1.5 }, leather),
				block(at(dx - 1.02, floor + 0.71, -7.15), { x: 0.12, y: 1.42, z: 1.5 }, dark_wood),
				block(at(dx + 1.02, floor + 0.71, -7.15), { x: 0.12, y: 1.42, z: 1.5 }, dark_wood),
			],
			hanging_lamp(at(dx, 0.0, -7.15), { shade: { r: 0.45, g: 0.28, b: 0.1 }, width: 0.34, bulb: 2.2 }),
		]),
	),
)

## The small round tables that crowd the floor between the bar and the
## booths, either side of the walk: (dx, dz).
table_places : List((F32, F32))
table_places = [(9.8, 3.0), (10.6, -3.0), (14.5, 2.8), (18.5, -3.2), (21.5, 2.7), (25.0, -3.6), (29.0, -4.8)]

## Each small table: a round top, a stem and a foot, two stools, a mug and
## a candle.
tables : List(Vocabulary.Draw)
tables = List.join(
	table_places.map_with_index(
		|(dx, dz), i| List.join([
			[
				piece(Cylinder, at(dx, floor + 0.74, dz), { x: 0.8, y: 0.05, z: 0.8 }, Quat.identity, wood),
				piece(Cylinder, at(dx, floor + 0.37, dz), { x: 0.08, y: 0.72, z: 0.08 }, Quat.identity, dark_wood),
				piece(Cylinder, at(dx, floor + 0.02, dz), { x: 0.45, y: 0.04, z: 0.45 }, Quat.identity, dark_wood),
				{ ..piece(Cylinder, at(dx + 0.15 - 0.1 * (i % 3).to_f32(), floor + 0.83, dz + 0.12), { x: 0.09, y: 0.13, z: 0.09 }, Quat.identity, amber), material: glossy },
				lamp_glow(Sphere, at(dx - 0.1, floor + 0.84, dz - 0.1), { x: 0.05, y: 0.08, z: 0.05 }, Quat.identity, scale(warm, 1.6)),
			],
			stool(at(dx - 0.65, floor, dz), 0.5, 0.34),
			stool(at(dx + 0.65, floor, dz), 0.5, 0.34),
		]),
	),
)

## The back of the room: the pool table, its balls and its long green lamp,
## the jukebox in the corner, and the card table near the doors with its
## players' hands and their stools.
back_of_room : List(Vocabulary.Draw)
back_of_room = {
	ball = |dx, dz, colour| { ..piece(Sphere, at(dx, floor + 0.83, dz), { x: 0.06, y: 0.06, z: 0.06 }, Quat.identity, colour), material: glossy }
	pool = [
		block(at(31.0, floor + 0.38, 0.0), { x: 1.25, y: 0.76, z: 2.35 }, dark_wood),
		{ ..block(at(31.0, floor + 0.78, 0.0), { x: 1.05, y: 0.04, z: 2.15 }, { r: 0.03, g: 0.25, b: 0.08 }), material: { ..Material.default, properties: [Roughness(0.9)] } },
		ball(31.05, -0.45, { r: 0.9, g: 0.88, b: 0.8 }),
		ball(31.2, 0.3, { r: 0.6, g: 0.05, b: 0.04 }),
		ball(30.85, 0.5, { r: 0.7, g: 0.55, b: 0.05 }),
		ball(31.0, 0.7, { r: 0.03, g: 0.03, b: 0.03 }),
		ball(31.3, 0.85, { r: 0.1, g: 0.15, b: 0.6 }),
		no_shadow(block(at(31.0, 1.95, 0.0), { x: 0.42, y: 0.2, z: 1.6 }, { r: 0.04, g: 0.2, b: 0.06 })),
		# The lamp's glass, a lit panel hanging 10 cm below the shade. The
		# walker's eye (1.96 m) stays above the shade's foot, so only the
		# panel's side ever shows: a glow 2 cm thick showed as a sliver under
		# a pixel across the hall, which one frame hit and the next missed,
		# and the bloom made it flicker. 10 cm is two pixels from the doors.
		lamp_glow(Cube, at(31.0, 1.81, 0.0), { x: 0.36, y: 0.12, z: 1.54 }, Quat.identity, { r: 2.2, g: 1.95, b: 1.35 }),
		no_shadow(block(at(31.0, 2.83, -0.6), { x: 0.02, y: 1.55, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
		no_shadow(block(at(31.0, 2.83, 0.6), { x: 0.02, y: 1.55, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
	]
	jukebox = [
		block(at(35.45, floor + 0.7, -7.35), { x: 0.5, y: 1.4, z: 0.85 }, { r: 0.3, g: 0.12, b: 0.06 }),
		lamp_glow(Cube, at(35.18, floor + 0.75, -7.35), { x: 0.04, y: 0.75, z: 0.6 }, Quat.identity, { r: 2.2, g: 0.7, b: 0.5 }),
		lamp_glow(Cylinder, at(35.45, floor + 1.4, -7.35), { x: 0.85, y: 0.5, z: 0.85 }, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, { x: 1.0, y: 0.0, z: 0.0 }), { r: 1.4, g: 0.5, b: 0.25 }),
	]
	card = { r: 0.85, g: 0.82, b: 0.75 }
	cards = List.join([
		[
			piece(Cylinder, Vec3.add(card_table, { x: 0.0, y: 0.74, z: 0.0 }), { x: 1.1, y: 0.05, z: 1.1 }, Quat.identity, { r: 0.05, g: 0.2, b: 0.08 }),
			piece(Cylinder, Vec3.add(card_table, { x: 0.0, y: 0.37, z: 0.0 }), { x: 0.1, y: 0.72, z: 0.1 }, Quat.identity, dark_wood),
			piece(Cylinder, Vec3.add(card_table, { x: 0.0, y: 0.02, z: 0.0 }), { x: 0.55, y: 0.04, z: 0.55 }, Quat.identity, dark_wood),
			# The pot.
			block(Vec3.add(card_table, { x: 0.0, y: 0.77, z: 0.0 }), { x: 0.08, y: 0.03, z: 0.11 }, { r: 0.6, g: 0.1, b: 0.08 }),
		],
		# Each player's hand face down in front of it.
		[late_seat, tall_seat, squat_seat, domed_seat].map(|seat| block(Vec3.add(Vec3.lerp(card_table, seat, 0.5), { x: 0.0, y: 0.77, z: 0.0 }), { x: 0.09, y: 0.01, z: 0.09 }, card)),
		hanging_lamp(card_table, { shade: { r: 0.45, g: 0.28, b: 0.1 }, width: 0.42, bulb: 2.2 }),
	])
	seats = List.join([
		stool(late_seat, 0.7, 0.55),
		List.join([tall_seat, squat_seat, domed_seat].map(|seat| stool(seat, 0.5, 0.36))),
	])
	List.join([pool, jukebox, cards, seats])
}

## The card table, near the doors on the booths' side of the walk, and
## where its four players sit round it. The late model sits on the side
## away from the doors, facing into the room, so from the doorway it shows
## about in profile (the doors lie about 70 degrees to its left); being
## bigger, it sits a little farther out. The others sit at the quarters.
card_table : Vocabulary.Vec3
card_table = at(5.0, floor, -2.5)

## From the table's middle toward the late model, and a quarter turn from
## that.
late_side : Vocabulary.Vec3
late_side = Vec3.normalize({ x: 0.52, y: 0.0, z: -0.85 })

quarter_side : Vocabulary.Vec3
quarter_side = { x: 0.0 - late_side.z, y: 0.0, z: late_side.x }

late_seat : Vocabulary.Vec3
late_seat = Vec3.add(card_table, Vec3.scale(late_side, 1.05))

tall_seat : Vocabulary.Vec3
tall_seat = Vec3.add(card_table, Vec3.scale(quarter_side, 0.85))

squat_seat : Vocabulary.Vec3
squat_seat = Vec3.add(card_table, Vec3.scale(quarter_side, -0.85))

domed_seat : Vocabulary.Vec3
domed_seat = Vec3.add(card_table, Vec3.scale(late_side, -0.85))

## The cast: Rivet at the bar, the four card players, the prospector, the
## zebra, the stranger and the two pool players. (The barkeep is
## Kangaroo.roc's.)
cast : Assets.Ids, { share : F32, yaw : F32, pitch : F32 } -> List(Vocabulary.Draw)
cast = |ids, look| {
	List.join([rivet, late_model(look), tall_robot(tall_seat), squat_robot(squat_seat), domed_robot(domed_seat), prospector, zebra(ids), stranger, pool_players])
}

## The figure's frame for a card player: on its stool, facing the table.
facing_table : Vocabulary.Vec3 -> Vocabulary.Vec3
facing_table = |seat| Vec3.sub(card_table, seat)

## The late model's size against the other figures, its frame at its seat,
## the top of its neck in that frame (before it is grown), and how far its
## head tips down at the cards.
late_size : F32
late_size = 1.42

late_frame : Quat.Quat
late_frame = facing_turn(facing_table(late_seat))

late_neck : Vocabulary.Vec3
late_neck = { x: 0.0, y: 1.31, z: -0.03 }

cards_pitch : F32
cards_pitch = 0.3

## The late model: a newer robot than the other three, and the room's jaded,
## suspicious one, built big, about 1.4 times a man, and broad in the
## shoulders, filling its side of the card table. A humanoid build in smooth
## dark gunmetal: a capsule of a torso on a rounded pelvis, heavy rounded
## shoulders, cylinders for the upper and lower arms and legs, ball joints
## at the elbows and knees, forearms on the table, and a head on a neck with
## a dark visor and two narrow cold eyes slanted into a scowl. The head is
## built round the top of its neck and turned and tilted by `look`
## (Roost.late_look), its eyes brighter as it stares.
late_model : { share : F32, yaw : F32, pitch : F32 } -> List(Vocabulary.Draw)
late_model = |look| gunmetal_robot({ seat: late_seat, frame: late_frame, size: late_size, look, arms: OnTable })

## A second of the late model's make, nine tenths its size, on a bar stool
## near the bar's far end, its back to the walk down the hall, under a bar
## lamp. It smokes: one forearm on the counter, the other hand up by its
## visor with a cigarette whose smoke rises as the smokers' does.
smoking_robot : List(Vocabulary.Draw)
smoking_robot = gunmetal_robot({ seat: smoking_robot_seat, frame: smoking_robot_frame, size: smoking_robot_size, look: { share: 0.0, yaw: -0.25, pitch: 0.1 }, arms: Smoking })

smoking_robot_seat : Vocabulary.Vec3
smoking_robot_seat = at(22.0, floor, 5.85)

smoking_robot_frame : Quat.Quat
smoking_robot_frame = facing_turn({ x: 0.0, y: 0.0, z: 1.0 })

smoking_robot_size : F32
smoking_robot_size = 0.9 * late_size

## Where the smoking robot's cigarette glows, in its frame before it is
## grown: in the raised hand, in front of its visor.
robot_cigarette : Vocabulary.Vec3
robot_cigarette = { x: 0.06, y: 1.42, z: 0.26 }

## The late model's make: built in its own frame, grown `size` times, set
## on `seat` and turned by `frame`; its head turned and tilted by `look`, its
## eyes brighter by `look.share`; its forearms on a card table, or one on
## the bar's counter and the other hand up with a cigarette.
gunmetal_robot : { seat : Vocabulary.Vec3, frame : Quat.Quat, size : F32, look : { share : F32, yaw : F32, pitch : F32 }, arms : [OnTable, Smoking] } -> List(Vocabulary.Draw)
gunmetal_robot = |{ seat, frame, size, look, arms }| {
	gunmetal = { r: 0.2, g: 0.21, b: 0.24 }
	joint = { r: 0.05, g: 0.05, b: 0.06 }
	sleek = { ..Material.default, properties: [Metallic(0.9), Roughness(0.24)] }
	satin = { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] }
	# The joints, the hands, the feet and the visor are too small to cast a
	# shadow worth its triangles.
	ball = |pos, across| no_shadow({ ..piece(Sphere, pos, { x: across, y: across, z: across }, Quat.identity, joint), material: satin })
	limb = |a, b, width| { ..rod(Cylinder, a, b, width, gunmetal), material: sleek }
	shoulder = |side| { x: 0.25 * side, y: 1.13, z: -0.03 }
	elbow = |side| match arms {
		OnTable => { x: 0.3 * side, y: 0.78, z: 0.12 }
		Smoking => if (side > 0.0) { x: 0.3, y: 0.92, z: 0.2 } else { x: -0.3, y: 0.82, z: 0.18 }
	}
	wrist = |side| match arms {
		OnTable => { x: 0.14 * side, y: 0.58, z: 0.47 }
		Smoking => if (side > 0.0) Vec3.add(robot_cigarette, { x: 0.02, y: -0.06, z: -0.1 }) else { x: -0.14, y: 0.88, z: 0.48 }
	}
	hip = |side| { x: 0.11 * side, y: 0.6, z: 0.0 }
	knee = |side| { x: 0.13 * side, y: 0.6, z: 0.4 }
	ankle = |side| { x: 0.13 * side, y: 0.08, z: 0.43 }
	arm = |side| [
		{ ..piece(Sphere, shoulder(side), { x: 0.17, y: 0.15, z: 0.17 }, Quat.identity, gunmetal), material: sleek },
		limb(shoulder(side), elbow(side), 0.09),
		ball(elbow(side), 0.1),
		limb(elbow(side), wrist(side), 0.08),
		no_shadow({ ..piece(Sphere, Vec3.add(wrist(side), { x: -0.02 * side, y: -0.01, z: 0.05 }), { x: 0.08, y: 0.06, z: 0.11 }, Quat.identity, gunmetal), material: sleek }),
	]
	leg = |side| [
		limb(hip(side), knee(side), 0.12),
		ball(knee(side), 0.12),
		limb(knee(side), ankle(side), 0.095),
		no_shadow({ ..piece(Sphere, Vec3.add(ankle(side), { x: 0.0, y: -0.04, z: 0.06 }), { x: 0.11, y: 0.06, z: 0.21 }, Quat.identity, gunmetal), material: sleek }),
	]
	body = [
		{ ..piece(Sphere, { x: 0.0, y: 0.64, z: -0.02 }, { x: 0.38, y: 0.18, z: 0.28 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Cylinder, { x: 0.0, y: 0.92, z: -0.03 }, { x: 0.4, y: 0.42, z: 0.26 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Sphere, { x: 0.0, y: 1.13, z: -0.03 }, { x: 0.46, y: 0.18, z: 0.26 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Cylinder, { x: 0.0, y: 1.25, z: -0.03 }, { x: 0.08, y: 0.14, z: 0.08 }, Quat.identity, joint), material: satin },
	]
	# The head in its own frame, the top of the neck at its origin.
	eye_glow = scale({ r: 1.7, g: 2.1, b: 3.0 }, 1.0 + 2.5 * look.share)
	head = [
		{ ..piece(Sphere, { x: 0.0, y: 0.14, z: 0.0 }, { x: 0.2, y: 0.25, z: 0.22 }, Quat.identity, gunmetal), material: sleek },
		no_shadow({ ..piece(Sphere, { x: 0.0, y: 0.16, z: 0.045 }, { x: 0.18, y: 0.075, z: 0.16 }, Quat.identity, { r: 0.01, g: 0.01, b: 0.012 }), material: glossy }),
		lamp_glow(Cube, { x: 0.042, y: 0.163, z: 0.118 }, { x: 0.052, y: 0.014, z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 0.22), eye_glow),
		lamp_glow(Cube, { x: -0.042, y: 0.163, z: 0.118 }, { x: 0.052, y: 0.014, z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, -0.22), eye_glow),
	]
	tilt = Quat.mul(Quat.from_yaw(look.yaw), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, look.pitch))
	turned = placed(late_neck, tilt, head)
	cigarette = match arms {
		OnTable => []
		Smoking => [lamp_glow(Sphere, robot_cigarette, { x: 0.02, y: 0.02, z: 0.02 }, Quat.identity, { r: 6.0, g: 1.4, b: 0.25 })]
	}
	placed(seat, frame, grown(size, List.join([body, arm(1.0), arm(-1.0), leg(1.0), leg(-1.0), turned, cigarette])))
}

## A tall, thin robot: a slab of a body, a small head with a cyan visor, and
## an antenna with a red tip.
tall_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
tall_robot = |seat| {
	steel = { r: 0.45, g: 0.5, b: 0.55 }
	figure(
		seat,
		facing_table(seat),
		List.join([
			[
				block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.28, y: 0.12, z: 0.4 }, steel),
				block({ x: 0.0, y: 1.0, z: 0.0 }, { x: 0.26, y: 0.8, z: 0.18 }, steel),
				piece(Cylinder, { x: 0.0, y: 1.46, z: 0.0 }, { x: 0.06, y: 0.12, z: 0.06 }, Quat.identity, steel),
				block({ x: 0.0, y: 1.62, z: 0.0 }, { x: 0.2, y: 0.22, z: 0.2 }, steel),
				piece(Cylinder, { x: 0.0, y: 1.82, z: 0.0 }, { x: 0.02, y: 0.18, z: 0.02 }, Quat.identity, steel),
				rod(Cube, { x: 0.17, y: 1.35, z: 0.0 }, { x: 0.12, y: 0.82, z: 0.4 }, 0.06, steel),
				rod(Cube, { x: -0.17, y: 1.35, z: 0.0 }, { x: -0.12, y: 0.82, z: 0.4 }, 0.06, steel),
			].map(|draw| { ..draw, material: metal }),
			[
				lamp_glow(Cube, { x: 0.0, y: 1.64, z: 0.105 }, { x: 0.14, y: 0.04, z: 0.02 }, Quat.identity, { r: 0.4, g: 2.0, b: 2.4 }),
				lamp_glow(Sphere, { x: 0.0, y: 1.92, z: 0.0 }, { x: 0.04, y: 0.04, z: 0.04 }, Quat.identity, { r: 3.0, g: 0.2, b: 0.1 }),
			],
		]),
	)
}

## A squat, wide robot in rust orange, with two amber eyes in a low head.
squat_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
squat_robot = |seat| {
	rust = { r: 0.5, g: 0.25, b: 0.1 }
	figure(
		seat,
		facing_table(seat),
		List.join([
			[
				block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.42, y: 0.14, z: 0.4 }, rust),
				block({ x: 0.0, y: 0.88, z: 0.0 }, { x: 0.55, y: 0.45, z: 0.4 }, rust),
				block({ x: 0.0, y: 1.2, z: 0.0 }, { x: 0.3, y: 0.16, z: 0.26 }, rust),
				rod(Cube, { x: 0.32, y: 1.0, z: 0.0 }, { x: 0.2, y: 0.82, z: 0.4 }, 0.1, rust),
				rod(Cube, { x: -0.32, y: 1.0, z: 0.0 }, { x: -0.2, y: 0.82, z: 0.4 }, 0.1, rust),
			].map(|draw| { ..draw, material: metal }),
			[
				lamp_glow(Cube, { x: 0.07, y: 1.21, z: 0.135 }, { x: 0.05, y: 0.04, z: 0.02 }, Quat.identity, { r: 2.4, g: 1.4, b: 0.3 }),
				lamp_glow(Cube, { x: -0.07, y: 1.21, z: 0.135 }, { x: 0.05, y: 0.04, z: 0.02 }, Quat.identity, { r: 2.4, g: 1.4, b: 0.3 }),
			],
		]),
	)
}

## A brass robot with a round body and a glass dome for a head, a green eye
## inside it.
domed_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
domed_robot = |seat| figure(
	seat,
	facing_table(seat),
	List.join([
		[
			block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.36, y: 0.12, z: 0.4 }, brass),
			piece(Cylinder, { x: 0.0, y: 0.95, z: 0.0 }, { x: 0.44, y: 0.6, z: 0.44 }, Quat.identity, brass),
			rod(Cylinder, { x: 0.24, y: 1.05, z: 0.0 }, { x: 0.15, y: 0.82, z: 0.4 }, 0.07, brass),
			rod(Cylinder, { x: -0.24, y: 1.05, z: 0.0 }, { x: -0.15, y: 0.82, z: 0.4 }, 0.07, brass),
		].map(|draw| { ..draw, material: metal }),
		[
			{ ..piece(Sphere, { x: 0.0, y: 1.3, z: 0.0 }, { x: 0.42, y: 0.42, z: 0.42 }, Quat.identity, { r: 0.25, g: 0.3, b: 0.32 }), material: glossy },
			lamp_glow(Cube, { x: 0.0, y: 1.33, z: 0.2 }, { x: 0.16, y: 0.05, z: 0.02 }, Quat.identity, { r: 0.6, g: 2.4, b: 0.8 }),
		],
	]),
)

## Rivet, a barrel of a robot on the bar stool nearest the door, half turned
## from the bar toward the room: two bands round the barrel, a box of a
## head with one orange eye, arms on the counter, legs down to the stool's
## foot.
rivet : List(Vocabulary.Draw)
rivet = {
	worn = { r: 0.5, g: 0.5, b: 0.48 }
	band = { r: 0.2, g: 0.2, b: 0.2 }
	parts = List.join([
		[
			piece(Cylinder, { x: 0.0, y: 1.18, z: 0.0 }, { x: 0.56, y: 0.7, z: 0.56 }, Quat.identity, worn),
			piece(Cylinder, { x: 0.0, y: 0.95, z: 0.0 }, { x: 0.59, y: 0.04, z: 0.59 }, Quat.identity, band),
			piece(Cylinder, { x: 0.0, y: 1.42, z: 0.0 }, { x: 0.59, y: 0.04, z: 0.59 }, Quat.identity, band),
			block({ x: 0.0, y: 1.68, z: 0.02 }, { x: 0.34, y: 0.26, z: 0.3 }, worn),
			rod(Cylinder, { x: 0.3, y: 1.4, z: 0.0 }, { x: 0.3, y: 1.15, z: 0.38 }, 0.08, worn),
			rod(Cylinder, { x: -0.3, y: 1.4, z: 0.0 }, { x: -0.26, y: 1.15, z: 0.38 }, 0.08, worn),
			rod(Cylinder, { x: 0.12, y: 0.85, z: 0.1 }, { x: 0.14, y: 0.42, z: 0.25 }, 0.09, worn),
			rod(Cylinder, { x: -0.12, y: 0.85, z: 0.1 }, { x: -0.14, y: 0.42, z: 0.25 }, 0.09, worn),
		].map(|draw| { ..draw, material: metal }),
		[lamp_glow(Cube, { x: 0.0, y: 1.69, z: 0.17 }, { x: 0.11, y: 0.08, z: 0.03 }, Quat.identity, { r: 4.0, g: 1.3, b: 0.25 })],
	])
	figure(at(5.0, floor, 5.85), { x: -1.0, y: 0.0, z: 0.6 }, parts)
}

## The prospector, asleep on the far bench of the first booth, facing the
## door: a coat, a head with a grey beard, a hat tipped forward over his
## eyes, his arms folded.
prospector : List(Vocabulary.Draw)
prospector = {
	coat = { r: 0.25, g: 0.16, b: 0.08 }
	hat = { r: 0.2, g: 0.14, b: 0.08 }
	tip = Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.35)
	figure(
		at(3.82, floor, -7.15),
		{ x: 1.0, y: 0.0, z: 0.0 },
		[
			piece(Cube, { x: 0.0, y: 0.75, z: -0.02 }, { x: 0.42, y: 0.55, z: 0.26 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.15), coat),
			block({ x: 0.0, y: 0.5, z: 0.25 }, { x: 0.36, y: 0.14, z: 0.45 }, { r: 0.18, g: 0.15, b: 0.12 }),
			block({ x: 0.0, y: 0.72, z: 0.15 }, { x: 0.4, y: 0.1, z: 0.14 }, coat),
			piece(Sphere, { x: 0.0, y: 1.15, z: 0.06 }, { x: 0.24, y: 0.27, z: 0.24 }, Quat.identity, skin),
			piece(Sphere, { x: 0.0, y: 1.02, z: 0.14 }, { x: 0.2, y: 0.3, z: 0.12 }, Quat.identity, { r: 0.55, g: 0.53, b: 0.5 }),
			piece(Cylinder, { x: 0.0, y: 1.27, z: 0.08 }, { x: 0.46, y: 0.03, z: 0.46 }, tip, hat),
			piece(Cylinder, { x: 0.0, y: 1.35, z: 0.05 }, { x: 0.24, y: 0.16, z: 0.24 }, tip, hat),
		],
	)
}

## The zebra from the road, in a red waistcoat, standing at the bar in its
## Idle clip, side on to the counter and facing the doors, a mug on the
## counter by its shoulder.
zebra : Assets.Ids -> List(Vocabulary.Draw)
zebra = |ids| {
	stands = at(12.8, floor, 5.45)
	[
		{ ..Draw.default, mesh: ids.zebra, pos: stands, rot: Quat.from_yaw(1.5707964), scale: { x: 0.22, y: 0.22, z: 0.22 }, pose: Pose.still(ids.zebra_idle, 0.0) },
		block(Vec3.add(stands, { x: 0.25, y: 0.95, z: 0.0 }), { x: 0.55, y: 0.42, z: 0.48 }, { r: 0.4, g: 0.05, b: 0.06 }),
		{ ..piece(Cylinder, at(12.4, floor + 1.23, 6.35), { x: 0.1, y: 0.15, z: 0.1 }, Quat.identity, amber), material: glossy },
	]
}

## The hooded stranger, alone on the far bench of the far booth, facing the
## door: a dark cloak and hood, a face in shadow with two faint red eyes,
## hands on the table.
stranger : List(Vocabulary.Draw)
stranger = {
	cloak = { r: 0.07, g: 0.07, b: 0.08 }
	figure(
		at(23.82, floor, -7.15),
		{ x: 1.0, y: 0.0, z: 0.0 },
		[
			piece(Cylinder, { x: 0.0, y: 0.8, z: 0.0 }, { x: 0.48, y: 0.72, z: 0.4 }, Quat.identity, cloak),
			piece(Sphere, { x: 0.0, y: 1.18, z: 0.0 }, { x: 0.34, y: 0.4, z: 0.34 }, Quat.identity, cloak),
			block({ x: 0.0, y: 1.14, z: 0.15 }, { x: 0.18, y: 0.2, z: 0.04 }, { r: 0.01, g: 0.01, b: 0.01 }),
			block({ x: 0.0, y: 0.78, z: 0.3 }, { x: 0.25, y: 0.08, z: 0.12 }, { r: 0.2, g: 0.15, b: 0.12 }),
			lamp_glow(Cube, { x: 0.045, y: 1.17, z: 0.172 }, { x: 0.03, y: 0.015, z: 0.01 }, Quat.identity, { r: 0.8, g: 0.2, b: 0.08 }),
			lamp_glow(Cube, { x: -0.045, y: 1.17, z: 0.172 }, { x: 0.03, y: 0.015, z: 0.01 }, Quat.identity, { r: 0.8, g: 0.2, b: 0.08 }),
		],
	)
}

## Two humans at the pool table, standing still for now: one bent low over
## the table's near end, taking a shot down its length, his bridge hand on
## the cloth; the other at the far corner in a hat, waiting his turn with
## his cue upright.
pool_players : List(Vocabulary.Draw)
pool_players = {
	trousers = { r: 0.12, g: 0.11, b: 0.12 }
	shirt = { r: 0.55, g: 0.5, b: 0.42 }
	vest = { r: 0.18, g: 0.2, b: 0.26 }
	cue = { r: 0.55, g: 0.4, b: 0.22 }
	limb = |a, b, width, colour| rod(Cylinder, a, b, width, colour)
	# Bent over: the torso leans 1.14 radians forward from the hips.
	lean = 1.14
	along = { x: 0.0, y: lean.cos(), z: lean.sin() }
	hips = { x: 0.0, y: 0.92, z: -0.1 }
	shooter = [
		limb(Vec3.add(hips, { x: 0.11, y: 0.0, z: 0.0 }), { x: 0.15, y: 0.05, z: 0.0 }, 0.13, trousers),
		limb(Vec3.add(hips, { x: -0.11, y: 0.0, z: 0.0 }), { x: -0.17, y: 0.05, z: 0.08 }, 0.13, trousers),
		piece(Cube, Vec3.add(hips, Vec3.scale(along, 0.3)), { x: 0.4, y: 0.6, z: 0.24 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, lean), shirt),
		piece(Sphere, Vec3.add(hips, Vec3.add(Vec3.scale(along, 0.72), { x: 0.0, y: 0.06, z: 0.0 })), { x: 0.21, y: 0.24, z: 0.23 }, Quat.identity, skin),
		piece(Cylinder, Vec3.add(hips, Vec3.add(Vec3.scale(along, 0.72), { x: 0.0, y: 0.17, z: -0.02 })), { x: 0.23, y: 0.06, z: 0.25 }, Quat.identity, { r: 0.25, g: 0.22, b: 0.2 }),
		# The bridge arm out along the table, and the cue arm drawn back.
		limb(Vec3.add(hips, Vec3.add(Vec3.scale(along, 0.55), { x: -0.2, y: 0.0, z: 0.0 })), { x: -0.06, y: 0.8, z: 0.98 }, 0.08, shirt),
		limb(Vec3.add(hips, Vec3.add(Vec3.scale(along, 0.55), { x: 0.2, y: 0.0, z: 0.0 })), { x: 0.24, y: 0.86, z: 0.22 }, 0.08, shirt),
		limb({ x: 0.24, y: 0.86, z: 0.22 }, { x: 0.1, y: 0.93, z: 0.0 }, 0.07, shirt),
		limb({ x: 0.11, y: 0.95, z: -0.35 }, { x: -0.03, y: 0.82, z: 1.3 }, 0.03, cue),
	]
	waiting = [
		limb({ x: 0.11, y: 0.9, z: 0.0 }, { x: 0.13, y: 0.05, z: 0.0 }, 0.13, trousers),
		limb({ x: -0.11, y: 0.9, z: 0.0 }, { x: -0.13, y: 0.05, z: 0.02 }, 0.13, trousers),
		block({ x: 0.0, y: 1.2, z: 0.0 }, { x: 0.42, y: 0.62, z: 0.24 }, vest),
		piece(Sphere, { x: 0.0, y: 1.66, z: 0.0 }, { x: 0.21, y: 0.25, z: 0.22 }, Quat.identity, skin),
		piece(Cylinder, { x: 0.0, y: 1.79, z: 0.0 }, { x: 0.42, y: 0.03, z: 0.42 }, Quat.identity, { r: 0.22, g: 0.16, b: 0.1 }),
		piece(Cylinder, { x: 0.0, y: 1.87, z: 0.0 }, { x: 0.23, y: 0.15, z: 0.23 }, Quat.identity, { r: 0.22, g: 0.16, b: 0.1 }),
		limb({ x: 0.23, y: 1.45, z: 0.0 }, { x: 0.27, y: 1.08, z: 0.16 }, 0.08, shirt),
		limb({ x: -0.23, y: 1.45, z: 0.0 }, { x: -0.27, y: 0.95, z: 0.02 }, 0.08, shirt),
		limb({ x: 0.3, y: 0.02, z: 0.2 }, { x: 0.26, y: 1.55, z: 0.15 }, 0.03, cue),
	]
	List.join([
		figure(at(31.05, floor, -1.55), { x: 0.0, y: 0.0, z: 1.0 }, shooter),
		figure(at(32.4, floor, 1.6), Vec3.sub(at(31.0, floor, 0.0), at(32.4, floor, 1.6)), waiting),
	])
}

## Two smokers, seen from behind: one at the first small table on the
## booths' side, his back to the doors, seen as the walker comes in,
## bare-headed; one in a hat on the bar's last stool, under a bar lamp,
## seen as the walker turns to the bar. Each
## holds a cigarette up by his face, its tip glowing; its smoke is a
## particle source at the tip (`Roost.emitters`).
smokers : List(Vocabulary.Draw)
smokers = List.join(smoker_seats.map(smoker))

## Where the smokers sit, which way they face, their hips' height, the hat,
## the coat, and the seed that keeps their smoke out of step.
smoker_seats : List({ seat : Vocabulary.Vec3, facing : Vocabulary.Vec3, hip : F32, hat : Bool, coat : Vocabulary.Rgb, seed : U64, breath : F32 })
smoker_seats = [
	{ seat: at(9.95, floor, -3.0), facing: { x: -1.0, y: 0.0, z: 0.0 }, hip: 0.52, hat: Bool.False, coat: { r: 0.2, g: 0.22, b: 0.26 }, seed: 101, breath: 0.0 },
	{ seat: at(29.0, floor, 5.85), facing: { x: 0.0, y: 0.0, z: 1.0 }, hip: 0.8, hat: Bool.True, coat: { r: 0.28, g: 0.18, b: 0.1 }, seed: 211, breath: 1.9 },
]

## A smoker's cigarette tip in his own frame, his hips `hip` up.
smoker_tip : F32 -> Vocabulary.Vec3
smoker_tip = |hip| { x: 0.1, y: hip + 0.75, z: 0.28 }

## A seated smoker at `seat`, facing `facing`, his hips `hip` up.
smoker : { seat : Vocabulary.Vec3, facing : Vocabulary.Vec3, hip : F32, hat : Bool, coat : Vocabulary.Rgb, seed : U64, breath : F32 } -> List(Vocabulary.Draw)
smoker = |{ seat, facing, hip, hat, coat, seed: _, breath: _ }| {
	hair = { r: 0.1, g: 0.07, b: 0.05 }
	trousers = { r: 0.12, g: 0.11, b: 0.12 }
	felt = { r: 0.2, g: 0.15, b: 0.1 }
	limb = |a, b, width, colour| rod(Cylinder, a, b, width, colour)
	hand = { x: 0.1, y: hip + 0.72, z: 0.2 }
	tip = smoker_tip(hip)
	body = List.join([
		[
			piece(Cube, { x: 0.0, y: hip + 0.33, z: -0.02 }, { x: 0.44, y: 0.6, z: 0.26 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.12), coat),
			piece(Sphere, { x: 0.0, y: hip + 0.8, z: 0.04 }, { x: 0.21, y: 0.25, z: 0.22 }, Quat.identity, hair),
			limb({ x: 0.22, y: hip + 0.58, z: -0.02 }, { x: 0.28, y: hip + 0.38, z: 0.2 }, 0.09, coat),
			limb({ x: 0.28, y: hip + 0.38, z: 0.2 }, hand, 0.08, coat),
			limb({ x: -0.22, y: hip + 0.58, z: -0.02 }, { x: -0.2, y: hip + 0.3, z: 0.38 }, 0.09, coat),
			limb({ x: 0.1, y: hip, z: 0.0 }, { x: 0.1, y: hip, z: 0.4 }, 0.13, trousers),
			limb({ x: -0.1, y: hip, z: 0.0 }, { x: -0.1, y: hip, z: 0.4 }, 0.13, trousers),
			limb({ x: 0.1, y: hip, z: 0.4 }, { x: 0.1, y: 0.05, z: 0.42 }, 0.11, trousers),
			limb({ x: -0.1, y: hip, z: 0.4 }, { x: -0.1, y: 0.05, z: 0.42 }, 0.11, trousers),
			lamp_glow(Sphere, tip, { x: 0.025, y: 0.025, z: 0.025 }, Quat.identity, { r: 6.0, g: 1.4, b: 0.25 }),
		],
		if (hat) [
			piece(Cylinder, { x: 0.0, y: hip + 0.92, z: 0.04 }, { x: 0.4, y: 0.03, z: 0.4 }, Quat.identity, felt),
			piece(Cylinder, { x: 0.0, y: hip + 1.0, z: 0.04 }, { x: 0.22, y: 0.14, z: 0.22 }, Quat.identity, felt),
		] else [],
	])
	figure(seat, facing, body)
}

## A cigarette's trickle: a few thin wisps that leave the tip slowly, rise,
## drift and swell as they climb, and fade into a faint haze over the
## smoker, drawn with the walk's own smoke sprite (`smoke`, Assets) in Alpha
## blend. It is kept faint and sparse, so the puffs (`breath`) carry the
## smoke and the room never fills.
## The rise, the drift and the fade are each particle's own, on the walk's
## clock `clock` (0 holds the smoke still); `seed` keeps two smokers out of
## step. Particles take no light or fog, so the colour is the lamplit room's
## grey, a little warm.
cigarette_smoke : { id : U64, tip : Vocabulary.Vec3, seed : U64, smoke : U32, clock : F32 } -> Vocabulary.Emitter
cigarette_smoke = |{ id, tip, seed, smoke, clock }| {
	..Emitter.default,
	id,
	seed,
	image: smoke,
	position: tip,
	rate: 3.5,
	lifetime: 4.0,
	start_size: 0.05,
	end_size: 0.7,
	start_colour: { r: 0.5, g: 0.47, b: 0.43, a: 0.2 },
	end_colour: { r: 0.4, g: 0.38, b: 0.36, a: 0.0 },
	velocity: { x: 0.02, y: 0.2, z: 0.0 },
	velocity_spread: { x: 0.035, y: 0.04, z: 0.035 },
	acceleration: { x: 0.0, y: 0.035, z: 0.0 },
	drag: 0.2,
	swirl: 0.35,
	outward: 0.025,
	time_scale: clock,
}

## The puffs a smoker breathes out: during a breath (`rate`, Roost.puff_rate)
## a clump of round puffs leaves the mouth forward along `toward` and a
## little up, quickly at first and slowing in the air (drag), then rises
## slowly, swells and thins to nothing, so each breath reads as a round
## cloud that spreads and fades. Drawn with the round `puff` sprite, on
## the walk's clock `clock`.
breath : { id : U64, mouth : Vocabulary.Vec3, toward : Vocabulary.Vec3, seed : U64, puff : U32, clock : F32, rate : F32 } -> Vocabulary.Emitter
breath = |{ id, mouth, toward, seed, puff, clock, rate }| {
	forward = Vec3.normalize({ x: toward.x, y: 0.0, z: toward.z })
	{
		..Emitter.default,
		id,
		seed,
		image: puff,
		position: mouth,
		rate,
		lifetime: 3.4,
		start_size: 0.1,
		end_size: 0.75,
		start_colour: { r: 0.52, g: 0.49, b: 0.45, a: 0.17 },
		end_colour: { r: 0.42, g: 0.4, b: 0.38, a: 0.0 },
		velocity: Vec3.add(Vec3.scale(forward, 0.45), { x: 0.0, y: 0.1, z: 0.0 }),
		velocity_spread: { x: 0.09, y: 0.05, z: 0.09 },
		acceleration: { x: 0.0, y: 0.05, z: 0.0 },
		drag: 1.2,
		swirl: 0.15,
		outward: 0.04,
		time_scale: clock,
	}
}

## How often a smoker breathes out, how long the puffs take to come out,
## and how fast they come at the breath's peak.
breath_every : F32
breath_every = 5.5

breath_length : F32
breath_length = 0.9

breath_peak : F32
breath_peak = 20.0

## Where each figure's breath falls in its cycle, so no two breathe out
## together: the robot's, the smokers' in their seats (`breath`).
robot_breath : F32
robot_breath = 3.6

## The robot's mouth in its own frame, under its visor, by its cigarette.
robot_mouth : Vocabulary.Vec3
robot_mouth = { x: 0.0, y: 1.45, z: 0.22 }

## A smoker's mouth in his own frame, his hips `hip` up: the front of his
## head, a little under the cigarette's tip.
smoker_mouth : F32 -> Vocabulary.Vec3
smoker_mouth = |hip| { x: 0.0, y: hip + 0.73, z: 0.27 }

## The room's point lights, and the blue the neon over the porch throws on
## it: a pool under each of the bar's three lamps, the
## neon's blue spill behind the barkeep, a pool under each booth's lamp (the
## far booth's dimmer, for the stranger), the card table's lamp, a candle's
## glow on each small table, two under the pool table's long lamp, and the
## jukebox's glow. The front corners and the far end have none, so they
## sink into the smoke.
## The light of the two Spot lamps over the bar (`spot_lamps`): inside, a
## Spot down from under each shade, casting; outside, a point light.
##
## The barkeep's lamp hangs over the back bar behind it, not over the
## counter, and shines down and forward: it pools on the back bar and the
## counter, lights the barkeep from behind, and throws the barkeep's shadow,
## ears and all, forward across the counter toward the walker. Its face,
## turned to the walker and away from the lamp, takes a small warm fill
## (`barkeep_fill`) instead, so it is never washed out.
lamp_lights : Bool -> List(Vocabulary.Node)
lamp_lights = |inside| spot_lamps.map(
	|dx|
		if (!inside) Light(Light.point(at(dx, 2.55, 6.2), scale(warm, 2.2), 5.5))
		else if (dx == barkeep_lamp) Light(Light.shadowed_spot(at(dx, 2.62, lamp_dz(dx)), Vec3.normalize({ x: 0.0, y: -1.0, z: -0.75 }), scale(warm, 1.8), 6.5, 0.9))
		else Light(Light.shadowed_spot(at(dx, 2.62, 6.5), Vec3.normalize({ x: 0.0, y: -1.0, z: -0.25 }), scale(warm, 5.0), 6.5, 0.8)),
)

## The bar lamp over the barkeep, and how far across the room each bar lamp
## hangs: over the counter, but the barkeep's over the back bar behind it.
barkeep_lamp : F32
barkeep_lamp = 26.0

## The glow of the barkeep's lamp's bulb, dimmer than the other bar lamps':
## it hangs just behind her head, and at their brightness its bloom and the
## back bar it lit blew out round her into a white halo.
barkeep_bulb : F32
barkeep_bulb = 1.3

lamp_dz : F32 -> F32
lamp_dz = |dx| if (dx == barkeep_lamp) 7.35 else 6.5

## A warm glow on the back bar behind the barkeep, above its bottles, so
## the shelves glow and the barkeep stands out against them; it lights the
## barkeep only from behind.
back_bar_glow : Vocabulary.Node
back_bar_glow = Light(Light.point(at(barkeep_lamp + 0.3, 2.4, 7.7), scale(warm, 0.35), 2.6))

## A small warm light in front of the barkeep's face, which its lamp lights
## from behind.
barkeep_fill : Vocabulary.Node
barkeep_fill = Light(Light.point(at(barkeep_lamp, 1.95, 6.1), scale(warm, 0.2), 1.6))

lights : List(Vocabulary.Node)
lights = List.join([
	# The lamps beside the Spot lamps reach less far, so their light does not
	# fill the Spots' shadows.
	bar_lamps.keep_if(|dx| !spot_lamps.contains(dx)).map(|dx| Light(Light.point(at(dx, 2.55, 6.2), scale(warm, 2.2), if (dx > 28.0) 3.0 else 5.5))),
	[Light(Light.point(at(26.6, 2.45, 7.4), scale(neon, 0.3), 3.5))],
	booth_places.map_with_index(|dx, i| Light(Light.point(at(dx, 2.4, -7.0), scale(warm, if (i + 1 == booth_places.len()) 0.7 else 1.2), 3.4))),
	[Light(Light.point(Vec3.add(card_table, { x: 0.0, y: 2.3, z: 0.0 }), scale(warm, 2.2), 4.2))],
	table_places.map(|(dx, dz)| Light(Light.point(at(dx - 0.1, floor + 1.0, dz - 0.1), scale(warm, 0.3), 2.0))),
	[
		Light(Light.point(at(31.0, 1.7, -0.5), { r: 2.0, g: 1.8, b: 1.25 }, 3.2)),
		Light(Light.point(at(31.0, 1.7, 0.5), { r: 2.0, g: 1.8, b: 1.25 }, 3.2)),
		Light(Light.point(at(34.9, 1.2, -7.3), { r: 1.5, g: 0.45, b: 0.8 }, 2.6)),
		Light(Light.point(at(-2.0, 4.0, Tavern.front.door_z - mid_z), scale(neon, 0.6), 7.0)),
		barkeep_fill,
		back_bar_glow,
	],
])

tinted : Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Rgb
tinted = |colour, light| { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b }

scale : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
scale = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

## An ease for a deliberate turn: slow to start, slow to stop, from 0 to 1.
ease : F32 -> F32
ease = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * c * (c * (c * 6.0 - 15.0) + 10.0)
}

expect Roost.indoors(at(-1.0, 1.9, 0.0)) == 0.0 and Roost.indoors(at(3.0, 1.9, 0.0)) == 1.0

# The room's draws fit between its first id and the road's grass.
expect {
	nodes = Roost.nodes(Assets.unloaded, { seconds: 0.0, moment: Daylight.moment_at(1.0), doors: 0.0, eye: at(1.3, 1.96, 0.4), since_cut: 0.0 })
	ids = nodes.map(
		|node| match node {
			Draw(draw) => draw.id
			_ => first_id
		},
	)
	ids.all(|id| id >= 300) and ids.keep_if(|id| id >= first_id).len() < 1000
}

expect Roost.shadow_light(0.0, Bool.True).is_empty() and Roost.shadow_light(1.0, Bool.True).len() == 1

expect Roost.point_lights == 26

# Before the serve the barkeep faces the walker with nothing in its paws;
# then it holds the glass, and from the set-down the beer stands on the
# counter to the visit's end.
expect {
	before = Roost.serving(Roost.serve_starts - 0.5)
	turned = Roost.serving(Roost.serve_starts + 1.0)
	set = Roost.serving(Roost.serve_starts + sets_down + 0.01)
	later = Roost.serving(Roost.serve_starts + 6.0)
	before.serve.turn == 0.0 and !before.holding and !before.landed and turned.serve.turn == 1.0 and turned.holding and set.landed and set.serve.reach == 1.0 and later.landed and later.serve.reach == 0.0 and later.serve.turn == 0.0
}

# Set down, the glass stands where the barkeep's paws let go of it.
expect {
	keep = { at: barkeep_at, facing: Vec3.sub(stand_at_bar, barkeep_at), serve: { turn: 0.0, reach: 1.0, hold: 1.0 }, reach_to: Vec3.add(beer_spot, { x: 0.0, y: grip, z: 0.0 }) }
	Vec3.length(Vec3.sub(Kangaroo.paws_at(keep), Vec3.add(beer_spot, { x: 0.0, y: grip, z: 0.0 }))) < 0.001
}

# Before the walker comes through the doors, and after the look, the late
# model looks at its cards.
expect {
	eye = at(1.3, 1.96, 0.4)
	before = Roost.late_look(eye, Roost.look_starts - 1.0)
	after = Roost.late_look(eye, Roost.look_starts + 2.3)
	before.share == 0.0 and before.yaw == 0.0 and after.share == 0.0 and after.pitch == cards_pitch
}

# At the height of the look its head turns well round toward the doors, to
# its left, and lifts to the walker's eye.
expect {
	look = Roost.late_look(at(1.3, 1.96, 0.4), Roost.look_starts + 1.0)
	look.share == 1.0 and look.yaw > 1.0 and look.yaw < 1.7 and look.pitch < 0.1
}

# Looked at from the walker's eye at the height of the look, the head's
# front points back at the eye.
expect {
	eye = at(1.3, 1.96, 0.4)
	look = Roost.late_look(eye, Roost.look_starts + 1.0)
	turn = Quat.mul(late_frame, Quat.mul(Quat.from_yaw(look.yaw), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, look.pitch)))
	front = Quat.rotate({ x: 0.0, y: 0.0, z: 1.0 }, turn)
	neck = Vec3.add(late_seat, Quat.rotate(Vec3.scale(late_neck, late_size), late_frame))
	Vec3.dot(front, Vec3.normalize(Vec3.sub(eye, neck))) > 0.99
}

# The focus is off before the stare, full through it, still full as the
# robot turns back, and off again a few seconds after.
expect Roost.focus(Roost.look_starts - 0.1) == 0.0 and Roost.focus(Roost.look_starts + 1.5) == 1.0 and Roost.focus(Roost.look_starts + 2.3) == 1.0 and Roost.focus(Roost.look_starts + 5.0) == 0.0

# Two smoke sources a smoker, the trickle and the breath, each about head
# height, and all held still while the walk is paused.
expect {
	smoke = Roost.emitters({ smoke: 0, puff: 0, clock: 0.0, seconds: 0.0 })
	smoke.len() == 6 and smoke.all(|e| e.position.y > floor + 1.0 and e.position.y < floor + 2.2 and e.time_scale == 0.0)
}

# The sources' ids are their own, each once: none is the dust devil's.
expect {
	ids = Roost.emitters({ smoke: 0, puff: 0, clock: 1.2, seconds: 0.0 }).map(|e| e.id)
	ids.all(|id| id >= smoke_first_id) and ids.all(|id| ids.count_if(|other| other == id) == 1)
}

# A breath comes out in a clump, about nine puffs, then none until the
# next: a breath every 5.5 s.
expect {
	puffs = List.repeat({}, 550).map_with_index(|_, i| Roost.puff_rate(i.to_f32() * 0.01) * 0.01).fold(0.0, |a, b| a + b)
	puffs > 8.0 and puffs < 10.0 and Roost.puff_rate(2.0) == 0.0 and Roost.puff_rate(breath_every + 0.45) > 15.0
}

# No two figures breathe out at once.
expect {
	starts = List.append(smoker_seats.map(|s| s.breath), robot_breath)
	starts.all(|a| starts.all(|b| a == b or (a - b).abs() >= breath_length))
}
