import Camp
import Room
import linalg.Quat
import linalg.Vec3
import pf.Emitter
import pf.Material
import pf.Vocabulary

## How the campfire looks (Campfire.roc works out its heat and when it is
## drawn): the hearth, a ring of sooty stones round a bed of embers with
## five logs leaned together over it and a pile of firewood, and the five
## particle sources Rocco draws its flames, core, sparks, the stoke's
## shower of sparks and smoke with, each turned from the fire's state at
## one moment.
CampfireArt := [].{

	## The hearth at `heat`: a ring of dark ash and trodden dirt, nine sooty
	## stones round the fire, a bed of embers glowing with the heat, five logs
	## leaned together with their feet glowing, and a pile of firewood on the
	## fire's near side. `shifted` (0 to 1) is how far the stoker's stick has
	## levered the logs up: their tops lift and lurch toward the road, each
	## log a little differently, while their feet stay in the embers.
	hearth : F32, F32 -> List(Vocabulary.Draw)
	hearth = |heat, shifted| {
		at = |{ x, y, z }| Vec3.add(Camp.hearth, { x, y, z })
		soot = {
			r: 0.27,
			g: 0.26,
			b: 0.24,
		}
		bark = {
			r: 0.2,
			g: 0.12,
			b: 0.06,
		}
		rough = { ..Material.default, properties: [Roughness(0.95)] }
		stones = List.repeat({}, 9).map_with_index(
			|_, index| {
				stone = index.to_f32()
				turn = 6.2831853 * stone / 9.0
				size = 0.8 + 0.4 * hash(stone + 3.0)
				spot = at({
					x: 0.58 * turn.cos(),
					y: 0.04,
					z: 0.58 * turn.sin(),
				})
				twist = Quat.from_yaw(turn + hash(stone))
				Room.piece(
					Sphere,
					spot,
					{
						x: 0.24 * size,
						y: 0.15 * size,
						z: 0.2 * size,
					},
					twist,
					soot,
				)
			},
		)
		logs = List.repeat({}, 5).map_with_index(
			|_, index| {
				turn = 6.2831853 * index.to_f32() / 5.0 + 0.3
				lurch = shifted * (0.6 + 0.8 * hash(index.to_f32() + 7.0))
				Room.rod(
					Cylinder,
					at({
						x: 0.36 * turn.cos(),
						y: 0.04,
						z: 0.36 * turn.sin(),
					}),
					at({
						x: 0.04 * turn.cos() + 0.04 * lurch,
						y: 0.46 + 0.16 * lurch,
						z: 0.04 * turn.sin() + 0.12 * lurch,
					}),
					0.09,
					bark,
				)
			},
		)
		glowing_feet = List.repeat({}, 5).map_with_index(
			|_, index| {
				turn = 6.2831853 * index.to_f32() / 5.0 + 0.3
				Room.lamp_glow(
					Cube,
					at({
						x: 0.3 * turn.cos(),
						y: 0.08,
						z: 0.3 * turn.sin(),
					}),
					{
						x: 0.08,
						y: 0.06,
						z: 0.08,
					},
					Quat.from_yaw(turn),
					Room.scale(
						{
							r: 2.4,
							g: 0.55,
							b: 0.06,
						},
						heat,
					),
				)
			},
		)
		firewood = [
			(0.0, 0.0),
			(0.12, 0.08),
			(0.06, 0.19),
		].map(
			|(across, up)| Room.rod(
				Cylinder,
				at({
					x: -0.6 + across,
					y: 0.06 + up,
					z: 1.45,
				}),
				at({
					x: 0.1 + across,
					y: 0.06 + up,
					z: 1.75,
				}),
				0.11,
				bark,
			),
		)
		List.join([
			[
				Room.piece(
					Cylinder,
					at({
						x: 0.0,
						y: 0.005,
						z: 0.0,
					}),
					{
						x: 4.2,
						y: 0.01,
						z: 4.2,
					},
					Quat.identity,
					{
						r: 0.2,
						g: 0.16,
						b: 0.11,
					},
				),
				Room.piece(
					Cylinder,
					at({
						x: 0.0,
						y: 0.012,
						z: 0.0,
					}),
					{
						x: 1.5,
						y: 0.01,
						z: 1.5,
					},
					Quat.identity,
					{
						r: 0.07,
						g: 0.065,
						b: 0.06,
					},
				),
				Room.lamp_glow(
					Sphere,
					at({
						x: 0.0,
						y: 0.03,
						z: 0.0,
					}),
					{
						x: 0.7,
						y: 0.08,
						z: 0.7,
					},
					Quat.identity,
					Room.scale(
						{
							r: 1.6,
							g: 0.4,
							b: 0.05,
						},
						heat,
					),
				),
			],
			List.join([stones, logs, firewood]).map(|draw| { ..draw, material: rough }),
			glowing_feet,
		])
	}

	# ── What crosses to Rocco: the fire's state as four particle sources ──
	#
	# Each builder takes the State and returns one Rocco Emitter. Its numbers
	# are that source's own look; the State's values are what move it.

	flames_id : U64
	flames_id = 60

	## The flames: soft tongues of orange light licking up out of the logs and
	## drawing in to points as they rise and fade, blended by adding their
	## light, more and brighter as the fire burns hotter.
	flames : Fire -> Vocabulary.Emitter
	flames = |{ heat, flare, clock, .. }| {
		..Emitter.default,
		id: flames_id,
		seed: 61,
		blend: Add,
		position: Vec3.add(
			Camp.hearth,
			{
				x: 0.0,
				y: 0.15,
				z: 0.0,
			},
		),
		rate: 80.0 * heat,
		lifetime: 0.85 + 0.25 * flare,
		start_size: 0.42 + 0.3 * flare,
		end_size: 0.06,
		start_colour: {
			r: 2.0 * heat,
			g: 0.8 * heat,
			b: 0.16,
			a: 0.38,
		},
		end_colour: {
			r: 0.8,
			g: 0.12,
			b: 0.02,
			a: 0.0,
		},
		velocity: {
			x: 0.0,
			y: 0.75 + 0.9 * flare,
			z: 0.0,
		},
		velocity_spread: {
			x: 0.12,
			y: 0.25,
			z: 0.12,
		},
		acceleration: {
			x: 0.0,
			y: 0.9,
			z: 0.0,
		},
		spawn_radius: 0.22,
		swirl: 0.8,
		outward: -0.2,
		time_scale: clock,
	}

	core_id : U64
	core_id = 61

	## The core: a low, hot, yellow glow among the logs at the flames' foot.
	core : Fire -> Vocabulary.Emitter
	core = |{ heat, clock, .. }| {
		..Emitter.default,
		id: core_id,
		seed: 67,
		blend: Add,
		position: Vec3.add(
			Camp.hearth,
			{
				x: 0.0,
				y: 0.08,
				z: 0.0,
			},
		),
		rate: 30.0,
		lifetime: 0.5,
		start_size: 0.26,
		end_size: 0.12,
		start_colour: {
			r: 2.6 * heat,
			g: 1.4 * heat,
			b: 0.4,
			a: 0.35,
		},
		end_colour: {
			r: 1.4,
			g: 0.35,
			b: 0.04,
			a: 0.0,
		},
		velocity: {
			x: 0.0,
			y: 0.25,
			z: 0.0,
		},
		velocity_spread: {
			x: 0.08,
			y: 0.08,
			z: 0.08,
		},
		spawn_radius: 0.2,
		time_scale: clock,
	}

	sparks_id : U64
	sparks_id = 62

	## The sparks: a few hot specks always drifting up and out of the fire,
	## more while the stoker levers the logs up, floating up on the heat,
	## whirled a little, cooling to red as they fall away.
	sparks : Fire -> Vocabulary.Emitter
	sparks = |{ shifted, clock, .. }| {
		..Emitter.default,
		id: sparks_id,
		seed: 71,
		blend: Add,
		position: Vec3.add(
			Camp.hearth,
			{
				x: 0.0,
				y: 0.3,
				z: 0.0,
			},
		),
		rate: 3.0 + 30.0 * F32.max(0.0, shifted),
		lifetime: 1.8,
		start_size: 0.035,
		end_size: 0.02,
		start_colour: {
			r: 5.0,
			g: 2.0,
			b: 0.4,
			a: 1.0,
		},
		end_colour: {
			r: 2.0,
			g: 0.35,
			b: 0.05,
			a: 0.0,
		},
		velocity: {
			x: 0.0,
			y: 1.6,
			z: 0.0,
		},
		velocity_spread: {
			x: 0.35,
			y: 0.6,
			z: 0.35,
		},
		acceleration: {
			x: 0.0,
			y: -0.25,
			z: 0.0,
		},
		drag: 0.5,
		spawn_radius: 0.18,
		swirl: 1.2,
		outward: 0.15,
		time_scale: clock,
	}

	shower_id : U64
	shower_id = 65

	## The shower: the answer to each stoke, a burst of big, bright sparks
	## flung up out of the fire at the blow and again, fewer, as the levered
	## logs drop, rising high and spreading as they cool and fall. Between
	## stokes it throws none.
	shower : Fire -> Vocabulary.Emitter
	shower = |{ burst, clock, .. }| {
		..Emitter.default,
		id: shower_id,
		seed: 79,
		blend: Add,
		position: Vec3.add(
			Camp.hearth,
			{
				x: 0.0,
				y: 0.25,
				z: 0.0,
			},
		),
		rate: 650.0 * burst,
		lifetime: 1.5,
		start_size: 0.07,
		end_size: 0.03,
		start_colour: {
			r: 7.0,
			g: 3.0,
			b: 0.6,
			a: 1.0,
		},
		end_colour: {
			r: 2.2,
			g: 0.4,
			b: 0.05,
			a: 0.0,
		},
		velocity: {
			x: 0.0,
			y: 3.0,
			z: 0.0,
		},
		velocity_spread: {
			x: 1.0,
			y: 1.1,
			z: 1.0,
		},
		acceleration: {
			x: 0.0,
			y: -1.4,
			z: 0.0,
		},
		drag: 0.6,
		spawn_radius: 0.25,
		swirl: 0.6,
		outward: 0.3,
		time_scale: clock,
	}

	smoke_id : U64
	smoke_id = 63

	## The smoke: wood smoke rising from over the flames in round puffs (the
	## `puff` sprite), swelling and thinning as it climbs, drifting slowly away
	## from the road on the evening air. Particles take no light, so it starts
	## warm, lit by the fire under it, and greys as it rises into the dusk.
	smoke : Fire, U32 -> Vocabulary.Emitter
	smoke = |{ clock, .. }, puff| {
		..Emitter.default,
		id: smoke_id,
		seed: 73,
		image: puff,
		position: Vec3.add(
			Camp.hearth,
			{
				x: 0.0,
				y: 0.95,
				z: 0.0,
			},
		),
		rate: 3.2,
		lifetime: 7.0,
		start_size: 0.35,
		end_size: 2.6,
		start_colour: {
			r: 0.3,
			g: 0.2,
			b: 0.14,
			a: 0.2,
		},
		end_colour: {
			r: 0.11,
			g: 0.1,
			b: 0.11,
			a: 0.0,
		},
		velocity: {
			x: -0.12,
			y: 0.55,
			z: -0.04,
		},
		velocity_spread: {
			x: 0.08,
			y: 0.1,
			z: 0.08,
		},
		acceleration: {
			x: -0.04,
			y: 0.03,
			z: 0.0,
		},
		drag: 0.12,
		swirl: 0.25,
		outward: 0.08,
		time_scale: clock,
	}
}

## The fire at one moment, as Campfire.state gives it: its `heat`, its
## `flare` at the stoker's blow, the `burst` of sparks the stoke throws
## up, how far the logs are `shifted`, and the `clock` its particles run
## on.
Fire : {
	heat : F32,
	flare : F32,
	burst : F32,
	shifted : F32,
	clock : F32,
}

## A fixed pseudo-random number from 0 to 1 for `seed`, so the stones keep
## their sizes and turns.
hash : F32 -> F32
hash = |seed| {
	spread = (seed * 12.9898).sin() * 43758.5453
	spread - spread.div_floor_by(1.0)
}
