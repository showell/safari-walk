import Tavern
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Emitter
import pf.Material
import pf.Vocabulary

## The building blocks the Roo's Roost is drawn with, shared by its hall
## (Roost.roc) and its back room (BackRoom.roc): where a place in the
## building lies, Rocco's primitives set down and turned, figures built in
## their own frame, the easing curves and cycles the cast moves by, and a smoker's
## smoke, the trickle off the cigarette and the puffs breathed out.
Room := [].{

	## The floor's top: the porch and the floor inside stand 0.24 m up.
	floor : F32
	floor = 0.24

	## A place in the building: `dx` metres in from the front wall, `y` up,
	## and `dz` across from the hall's middle, + toward the bar's wall (the
	## walker's left coming in, +z), - toward the booths' and the back room's.
	at : F32, F32, F32 -> Vocabulary.Vec3
	at = |dx, y, dz| { x: Tavern.front.x - dx, y, z: Tavern.front.z + dz }

	## A primitive: centre, size, turn and colour.
	piece : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
	piece = |shape, pos, size, rot, colour| { ..Draw.default, mesh: Mesh.primitive(shape), pos, scale: size, rot, tint: colour }

	## A box, square to the room.
	block : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb -> Vocabulary.Draw
	block = |pos, size, colour| Room.piece(Cube, pos, size, Quat.identity, colour)

	## A box or cylinder from `a` to `b`, `width` thick.
	rod : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, F32, Vocabulary.Rgb -> Vocabulary.Draw
	rod = |shape, a, b, width, colour| {
		span = Vec3.sub(b, a)
		middle = Vec3.scale(Vec3.add(a, b), 0.5)
		Room.piece(shape, middle, { x: width, y: Vec3.length(span), z: width }, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)), colour)
	}

	## A primitive that glows `glow`, takes no light and casts no shadow.
	lamp_glow : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
	lamp_glow = |shape, pos, size, rot, glow| {
		..Room.piece(shape, pos, size, rot, { r: 0.0, g: 0.0, b: 0.0 }),
		glow,
		casts_shadow: Bool.False,
		material: { ..Material.default, properties: [Unlit(Bool.True)] },
	}

	## The yaw (toward its left) and pitch (down) that turn a head whose neck
	## top is at `neck`, in a figure turned by `frame`, to look at `eye`.
	gaze : Vocabulary.Vec3, { neck : Vocabulary.Vec3, frame : Quat.Quat } -> { yaw : F32, pitch : F32 }
	gaze = |eye, { neck, frame }| {
		toward = Quat.rotate(Vec3.sub(eye, neck), Quat.conjugate(frame))
		level = (toward.x * toward.x + toward.z * toward.z).sqrt()
		{ yaw: F32.max(-1.9, F32.min(1.9, F32.atan2({ x: toward.z, y: toward.x }))), pitch: 0.0 - F32.atan2({ x: level, y: toward.y }) }
	}

	no_shadow : Vocabulary.Draw -> Vocabulary.Draw
	no_shadow = |draw| { ..draw, casts_shadow: Bool.False }

	## The draws of a figure built in its own frame (y up, +z its front), set
	## down at `root` and turned to face `facing`.
	figure : Vocabulary.Vec3, Vocabulary.Vec3, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
	figure = |root, facing, draws| Room.placed(root, Room.facing_turn(facing), draws)

	## The turn that faces a figure's +z along `facing`, level.
	facing_turn : Vocabulary.Vec3 -> Quat.Quat
	facing_turn = |facing| Quat.between({ x: 0.0, y: 0.0, z: 1.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))

	## Draws built in their own frame, turned by `turn` and set down at `root`.
	placed : Vocabulary.Vec3, Quat.Quat, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
	placed = |root, turn, draws| draws.map(|draw| { ..draw, pos: Vec3.add(root, Quat.rotate(draw.pos, turn)), rot: Quat.mul(turn, draw.rot) })

	## Draws built in their own frame, grown `k` times about its origin.
	grown : F32, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
	grown = |k, draws| draws.map(|draw| { ..draw, pos: Vec3.scale(draw.pos, k), scale: Vec3.scale(draw.scale, k) })

	scale : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
	scale = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

	smooth : F32 -> F32
	smooth = |t| {
		c = F32.max(0.0, F32.min(1.0, t))
		c * c * (3.0 - 2.0 * c)
	}

	## Seconds into a cycle of `every` seconds at `t`, from 0.
	cycle : F32, { every : F32 } -> F32
	cycle = |t, { every }| t - every * (t / every).div_floor_by(1.0)

	## An ease for a deliberate turn: slow to start, slow to stop, from 0 to 1.
	ease : F32 -> F32
	ease = |t| {
		c = F32.max(0.0, F32.min(1.0, t))
		c * c * c * (c * (c * 6.0 - 15.0) + 10.0)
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

	## The puffs a smoker breathes out: during a breath (`rate`, Room.puff_rate)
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

	## How fast a smoker breathes out puffs, `seconds` into its own cycle:
	## a breath every `breath_every` seconds, the puffs coming out over
	## `Room.breath_length` seconds, swelling to a peak and easing off (a
	## raised sine), about nine puffs a breath, and none between, when only
	## the cigarette's trickle rises.
	puff_rate : F32 -> F32
	puff_rate = |seconds| {
		into = Room.cycle(seconds, { every: breath_every })
		if (into >= Room.breath_length) 0.0
		else {
			s = (3.1415927 * into / Room.breath_length).sin()
			breath_peak * s * s
		}
	}

	## How long the puffs of one breath take to come out.
	breath_length : F32
	breath_length = 0.9
}

## How often a smoker breathes out, and how fast the puffs come at the
## breath's peak.
breath_every : F32
breath_every = 5.5

breath_peak : F32
breath_peak = 20.0

# A breath comes out in a clump, about nine puffs, then none until the
# next: a breath every 5.5 s.
expect {
	puffs = List.repeat({}, 550).map_with_index(|_, i| Room.puff_rate(i.to_f32() * 0.01) * 0.01).fold(0.0, |a, b| a + b)
	puffs > 8.0 and puffs < 10.0 and Room.puff_rate(2.0) == 0.0 and Room.puff_rate(breath_every + 0.45) > 15.0
}

expect Room.at(0.0, 1.0, 0.0).x == Tavern.front.x and Room.at(2.0, 1.0, 0.0).x < Tavern.front.x
