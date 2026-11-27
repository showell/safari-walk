import Camp
import CampCrew
import Daylight
import Room
import WorkTruck
import linalg.Quat
import linalg.Vec3
import pf.Emitter
import pf.Light
import pf.Material
import pf.Vocabulary

## A campfire on the left verge a little before the tavern, where three
## robots of the radio company's tower crew (CampCrew.roc) blow off steam
## after their shift, their work truck parked behind them (WorkTruck.roc).
## The walker sees it from far up the road at dusk, a spark of orange, and
## passes it 9.5 m off.
##
## The fire is a ring of sooty stones round a bed of glowing embers, five
## logs leaned together over it, a little pile of firewood on the near side,
## and four of Rocco's particle sources: tongues of flame, the hot core at
## their foot, sparks, and a column of wood smoke drifting away from the
## road. A warm point light flickers with it and lights the crew, the
## truck's side and the ground round it.
##
## As DustDevil.roc, the module has two halves, and the seam between our
## game and Rocco runs between them:
##
## - **Ours:** `state` works out the fire from the walk's clock: how hot it
##   burns this moment (its flicker, and the flare when the stoker pokes it),
##   how far the stick is in, and the clock its particles run on.
## - **What crosses to Rocco:** `flames`, `core`, `sparks` and `smoke` each
##   turn that state into one of Rocco's particle sources, starting from
##   `Emitter.default` and setting only what that source needs.
##
## Everything runs on the walk's clock, so Space holds the flames, the
## smoke, the sparks in the air and the crew mid-laugh.
Campfire := [].{

	## The fire at one moment, all of it ours: its `heat`, 1 on average,
	## flickering and flaring as the stoker pokes it; the stick's `poke`, 0
	## to 1 (CampCrew.poke); and the `clock` its particles run on (the walk's
	## tempo, or 0 while paused).
	State : {
		heat : F32,
		poke : F32,
		clock : F32,
	}

	## The fire at `seconds` on the walk's clock, its particles on `clock`.
	state : { seconds : F32, clock : F32 } -> State
	state = |{ seconds, clock }| {
		poke = CampCrew.poke(seconds)
		slow = 0.12 * (7.3 * seconds).sin()
		quick = 0.08 * (13.1 * seconds + 1.3).sin()
		quicker = 0.05 * (23.9 * seconds + 0.4).sin()
		flicker = slow + quick + quicker
		{
			heat: 1.0 + flicker + 0.3 * poke,
			poke,
			clock,
		}
	}

	## The camp while it is in view of `eye` (Camp.is_in_view): the fire,
	## the crew and the truck, dimmed by the dusk of `moment` as the trees
	## are, none casting a shadow (the sun has set by the time the walker is
	## near), and the fire's light.
	nodes : {
		seconds : F32,
		moment : Daylight.Moment,
		eye : Vocabulary.Vec3,
	} -> List(Vocabulary.Node)
	nodes = |{ seconds, moment, eye }|
		if !Camp.is_in_view(eye) {
			[]
		} else {
			fire = Campfire.state({ seconds, clock: 0.0 })
			light = Daylight.dusk_tint(moment)
			draws = List.join([
				hearth_parts(fire.heat),
				CampCrew.figures(seconds),
				Room.figure(Camp.truck_at, Camp.truck_facing, WorkTruck.parts),
			])
			numbered = draws.map_with_index(
				|draw, index| Draw({
					..draw,
					id: first_id + index,
					tint: colour_at_dusk(draw.tint, light),
					casts_shadow: Bool.False,
				}),
			)
			glow = Light.point(over_fire, Room.scale(firelight, fire.heat), light_reach)
			List.append(numbered, Light(glow))
		}

	## The fire's particle sources while the camp is in view of `eye`, at
	## `seconds` on the walk's clock and running on `clock`; the smoke drawn
	## with the walk's round `puff` sprite (Assets).
	emitters : {
		seconds : F32,
		clock : F32,
		eye : Vocabulary.Vec3,
		puff : U32,
	} -> List(Vocabulary.Emitter)
	emitters = |{ seconds, clock, eye, puff }|
		if !Camp.is_in_view(eye) {
			[]
		} else {
			fire = Campfire.state({ seconds, clock })
			[
				flames(fire),
				core(fire),
				sparks(fire),
				smoke(fire, puff),
			]
		}

	## A warm-up source, for Warm: a few faint motes blended as the flames
	## are, in front of the eye, so a driver finishes the additive particle
	## pipeline before the walk, not when the fire first shows.
	warm : Vocabulary.Vec3 -> Vocabulary.Emitter
	warm = |eye| {
		faint = {
			r: 0.05,
			g: 0.03,
			b: 0.01,
			a: 0.02,
		}
		{
			..Emitter.default,
			id: warm_id,
			blend: Add,
			position: {
				x: eye.x,
				y: 1.2,
				z: eye.z - 6.0,
			},
			rate: 20.0,
			lifetime: 0.4,
			start_size: 0.1,
			end_size: 0.1,
			start_colour: faint,
			end_colour: { ..faint, a: 0.0 },
		}
	}
}

## The camp's draws are numbered from here, clear of the road's, the
## Roost's (from 19000 to 41000) and the grass (from 100000).
first_id : U64
first_id = 60000

## The fire's light: the colour of a wood fire, and how far it reaches,
## over the crew and the truck's side.
firelight : Vocabulary.Rgb
firelight = {
	r: 5.4,
	g: 2.3,
	b: 0.65,
}

light_reach : F32
light_reach = 11.0

## Where the fire's light shines from: 0.9 m over the hearth, so it lights
## the crew's bodies and faces as well as the ground.
over_fire : Vocabulary.Vec3
over_fire = { ..Camp.hearth, y: 0.9 }

## A colour as the dusk's `light` dims it, as the trees and the tavern are.
colour_at_dusk : Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Rgb
colour_at_dusk = |colour, light| {
	r: colour.r * light.r,
	g: colour.g * light.g,
	b: colour.b * light.b,
}

## A fixed pseudo-random number from 0 to 1 for `seed`, so the stones keep
## their sizes and turns.
hash : F32 -> F32
hash = |seed| {
	spread = (seed * 12.9898).sin() * 43758.5453
	spread - spread.div_floor_by(1.0)
}

# ── Ours: the hearth ──

## The hearth at `heat`: a ring of dark ash and trodden dirt, nine sooty
## stones round the fire, a bed of embers glowing with the heat, five logs
## leaned together with their feet glowing, and a pile of firewood on the
## fire's near side.
hearth_parts : F32 -> List(Vocabulary.Draw)
hearth_parts = |heat| {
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
			Room.rod(
				Cylinder,
				at({
					x: 0.36 * turn.cos(),
					y: 0.04,
					z: 0.36 * turn.sin(),
				}),
				at({
					x: 0.04 * turn.cos(),
					y: 0.46,
					z: 0.04 * turn.sin(),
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
flames : Campfire.State -> Vocabulary.Emitter
flames = |{ heat, clock, .. }| {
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
	lifetime: 0.85,
	start_size: 0.42,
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
		y: 0.75,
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
core : Campfire.State -> Vocabulary.Emitter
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

## The sparks: a few hot specks always drifting up and out of the fire, and
## a shower of them each time the stoker pokes it, floating up on the heat,
## whirled a little, cooling to red as they fall away.
sparks : Campfire.State -> Vocabulary.Emitter
sparks = |{ poke, clock, .. }| {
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
	rate: 3.0 + 45.0 * poke,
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

smoke_id : U64
smoke_id = 63

## The smoke: wood smoke rising from over the flames in round puffs (the
## `puff` sprite), swelling and thinning as it climbs, drifting slowly away
## from the road on the evening air. Particles take no light, so it starts
## warm, lit by the fire under it, and greys as it rises into the dusk.
smoke : Campfire.State, U32 -> Vocabulary.Emitter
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

warm_id : U64
warm_id = 64

## An eye on the road `walked` metres down it, at eye height.
road_eye : F32 -> Vocabulary.Vec3
road_eye = |walked| {
	x: 0.0,
	y: 1.65,
	z: 0.0 - walked,
}

# The camp and its fire are drawn on the way to it and gone from the
# tavern's lot.
expect {
	near = Campfire.nodes({
		seconds: 30.0,
		moment: Daylight.moment_at(0.85),
		eye: road_eye(270.0),
	})
	far = Campfire.nodes({
		seconds: 30.0,
		moment: Daylight.moment_at(0.85),
		eye: road_eye(100.0),
	})
	lot = Campfire.nodes({
		seconds: 30.0,
		moment: Daylight.moment_at(1.0),
		eye: {
			x: -5.0,
			y: 1.65,
			z: -358.0,
		},
	})
	near.len() > 100 and far.is_empty() and lot.is_empty()
}

# One light, and four particle sources, while it is in view.
expect {
	nodes = Campfire.nodes({
		seconds: 30.0,
		moment: Daylight.moment_at(0.85),
		eye: road_eye(270.0),
	})
	lights = nodes.keep_if(
		|node| match node {
			Light(_) => Bool.True
			_ => Bool.False
		},
	)
	lights.len() == 1 and Campfire.emitters({
		seconds: 30.0,
		clock: 1.2,
		eye: road_eye(270.0),
		puff: 0,
	}).len() == 4
}

# Paused, the fire's particles stand still.
expect Campfire.emitters({
	seconds: 30.0,
	clock: 0.0,
	eye: road_eye(270.0),
	puff: 0,
}).all(|source| source.time_scale == 0.0)

# The fire flickers about its mean and flares when poked.
expect {
	heats = List.repeat({}, 600).map_with_index(
		|_, i| (Campfire.state({ seconds: i.to_f32() * 0.01, clock: 1.0 })).heat,
	)
	heats.all(|h| h > 0.7 and h < 1.6) and heats.any(|h| h < 0.95) and heats.any(|h| h > 1.2)
}

# The camp's draw ids are its own: none below 60000, none repeated.
expect {
	nodes = Campfire.nodes({
		seconds: 30.0,
		moment: Daylight.moment_at(0.85),
		eye: road_eye(270.0),
	})
	ids = List.join(
		nodes.map(
			|node| match node {
				Draw(draw) => [draw.id]
				_ => []
			},
		),
	)
	ids.all(|id| id >= first_id) and ids.all(|id| ids.count_if(|other| other == id) == 1)
}
