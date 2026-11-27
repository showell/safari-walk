import Camp
import CampCrew
import CampfireArt
import Daylight
import Room
import WorkTruckArt
import pf.Emitter
import pf.Light
import pf.Vocabulary

## A campfire on the left verge a little before the tavern, where three
## robots of the radio company's tower crew (CampCrew.roc) blow off steam
## after their shift, their work truck parked behind them (WorkTruckArt.roc).
## The walker sees it from far up the road at dusk, a spark of orange, and
## passes it 9.5 m off.
##
## The fire is a ring of sooty stones round a bed of glowing embers, five
## logs leaned together over it, a little pile of firewood on the near side,
## and five of Rocco's particle sources: tongues of flame, the hot core at
## their foot, sparks, a shower of bigger sparks at each stoke, and a column
## of wood smoke drifting away from the road. A warm point light flickers with it and lights the crew, the
## truck's side and the ground round it.
##
## As DustDevil.roc, the fire has two halves, and the seam between our
## game and Rocco runs between them:
##
## - **Ours:** `state` works out the fire from the walk's clock: how hot it
##   burns this moment (its flicker, and the flare when the stoker stokes
##   it), the burst of sparks the stoke throws up, how far the logs are
##   shifted, and the clock its particles run on.
## - **What crosses to Rocco:** CampfireArt's `flames`, `core`, `sparks`,
##   `shower` and `smoke` each
##   turn that state into one of Rocco's particle sources, starting from
##   `Emitter.default` and setting only what that source needs.
##
## Everything runs on the walk's clock, so Space holds the flames, the
## smoke, the sparks in the air and the crew mid-chuckle. How the hearth
## and the truck look is CampfireArt's and WorkTruckArt's.
Campfire := [].{

	## The fire at one moment, all of it ours: its `heat`, 1 on average,
	## flickering, and more than doubling as it flares at the stoker's blow;
	## that `flare`, 0 to 1; the `burst` of sparks the blow and the logs'
	## drop throw up, 0 to 1; how far the logs are `shifted` up off their
	## bed, 0 to 1 (CampCrew.stoke); and the `clock` its particles run on
	## (the walk's tempo, or 0 while paused).
	State : {
		heat : F32,
		flare : F32,
		burst : F32,
		shifted : F32,
		clock : F32,
	}

	## The fire at `seconds` on the walk's clock, its particles on `clock`.
	state : { seconds : F32, clock : F32 } -> State
	state = |{ seconds, clock }| {
		stoke = CampCrew.stoke(seconds)
		slow = 0.12 * (7.3 * seconds).sin()
		quick = 0.08 * (13.1 * seconds + 1.3).sin()
		quicker = 0.05 * (23.9 * seconds + 0.4).sin()
		flicker = slow + quick + quicker
		{
			heat: 1.0 + flicker + 1.1 * stoke.flare,
			flare: stoke.flare,
			burst: stoke.burst,
			shifted: stoke.shifted,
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
				CampfireArt.hearth(fire.heat, fire.shifted),
				CampCrew.figures(seconds, eye),
				Room.figure(Camp.truck_at, Camp.truck_facing, WorkTruckArt.parts),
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
				CampfireArt.flames(fire),
				CampfireArt.core(fire),
				CampfireArt.sparks(fire),
				CampfireArt.shower(fire),
				CampfireArt.smoke(fire, puff),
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

# One light, and five particle sources, while it is in view.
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
	}).len() == 5
}

# Paused, the fire's particles stand still.
expect Campfire.emitters({
	seconds: 30.0,
	clock: 0.0,
	eye: road_eye(270.0),
	puff: 0,
}).all(|source| source.time_scale == 0.0)

# The fire flickers about its mean and flares at each stoke to about
# twice its heat.
expect {
	heats = List.repeat({}, 720).map_with_index(
		|_, i| (Campfire.state({ seconds: i.to_f32() * 0.01, clock: 1.0 })).heat,
	)
	heats.all(|h| h > 0.7 and h < 2.6) and heats.any(|h| h < 0.95) and heats.any(|h| h > 1.9)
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
