import Daylight
import Walk
import linalg.Vec3
import pf.Emitter
import pf.Vocabulary

## A dust devil: as the kangaroo bounds off, a whirl of dust rises out on
## the right verge in the low sun, wanders across the road just ahead of the
## jeep against the setting sun, flinging bits of dry grass round in it, and
## passes a few metres off the jeep's left side before it falls apart in the
## grass behind.
##
## It is three of Rocco's particle sources that move with it: a column that
## spins, lifts and flares into a funnel as it rises; a low skirt of dust
## kicked out round its foot; and flecks of grass whirled fast round and up
## and falling back. The spin, the lift (or the flecks' fall) and the flare
## are the Emitter's `swirl`, `acceleration` and `outward`; each particle
## starts on a disc round the foot (`spawn_radius`) and carries the devil's
## own travel, so the dust stays round it as it moves. Like the kangaroo it
## is placed by the walk down the road, and its particles run on the walk's
## clock (`time_scale`), so a pause holds the whole whirl still in the air.
DustDevil := [].{

	## The particle sources while the devil is up, `walking` or not, tinted
	## by the light of `moment` and the haze round `eye`.
	emitters : { walked : F32, walking : Bool, eye : Vocabulary.Vec3, moment : Daylight.Moment } -> List(Vocabulary.Emitter)
	emitters = |{ walked, walking, eye, moment }| {
		t = Walk.seconds_in(walked) - born_at
		if (t < 0.0 or t > lifetime) []
		else {
			strength = envelope(t)
			foot = foot_at(t)
			travel = travel_at(t)
			clock = if (walking) Walk.tempo else 0.0
			lit = dust_light(moment, Vec3.length(Vec3.sub(foot, eye)))
			[
				{
					..Emitter.default,
					id: column_id,
					seed: 41,
					position: { ..foot, y: 0.15 },
					rate: 190.0 * strength,
					lifetime: 3.0,
					start_size: 0.4,
					end_size: 1.6,
					start_colour: { r: lit.r, g: lit.g, b: lit.b, a: 0.38 },
					end_colour: { r: lit.r * 0.8, g: lit.g * 0.8, b: lit.b * 0.8, a: 0.0 },
					velocity: { x: travel.x, y: 2.2 * strength + 0.4, z: travel.z },
					velocity_spread: { x: 0.2, y: 0.6, z: 0.2 },
					acceleration: { x: 0.0, y: 0.5 * strength, z: 0.0 },
					spawn_radius: 0.45,
					swirl: 1.0 + 3.5 * strength,
					outward: 0.25 + 0.55 * strength,
					time_scale: clock,
				},
				{
					..Emitter.default,
					id: skirt_id,
					seed: 43,
					position: { ..foot, y: 0.25 },
					rate: 55.0 * strength,
					lifetime: 2.4,
					start_size: 0.8,
					end_size: 2.8,
					start_colour: { r: lit.r * 0.85, g: lit.g * 0.8, b: lit.b * 0.75, a: 0.22 },
					end_colour: { r: lit.r * 0.7, g: lit.g * 0.65, b: lit.b * 0.6, a: 0.0 },
					velocity: { x: travel.x, y: 0.45, z: travel.z },
					velocity_spread: { x: 0.6, y: 0.25, z: 0.6 },
					acceleration: { x: 0.0, y: -0.12, z: 0.0 },
					drag: 0.3,
					spawn_radius: 1.4,
					swirl: 2.2 * strength,
					outward: 0.9,
					time_scale: clock,
				},
				{
					..Emitter.default,
					id: flecks_id,
					seed: 47,
					position: { ..foot, y: 0.3 },
					rate: 80.0 * strength,
					lifetime: 2.2,
					start_size: 0.09,
					end_size: 0.06,
					start_colour: { r: 0.2 * lit.r, g: 0.16 * lit.g, b: 0.1 * lit.b, a: 0.95 },
					end_colour: { r: 0.2 * lit.r, g: 0.16 * lit.g, b: 0.1 * lit.b, a: 0.0 },
					velocity: { x: travel.x, y: 3.6 * strength, z: travel.z },
					velocity_spread: { x: 0.4, y: 1.0, z: 0.4 },
					acceleration: { x: 0.0, y: -1.6, z: 0.0 },
					spawn_radius: 0.8,
					swirl: 5.0 * strength,
					outward: 0.6,
					time_scale: clock,
				},
			]
		}
	}

	## A warm-up source, for Warm: a few faint motes in front of the eye, so
	## a driver finishes the particle pipeline before the walk starts.
	warm : Vocabulary.Vec3 -> Vocabulary.Emitter
	warm = |eye| { ..Emitter.default, id: warm_id, position: { x: eye.x, y: 1.2, z: eye.z - 6.0 }, rate: 40.0, lifetime: 0.4, start_size: 0.1, end_size: 0.1, start_colour: { r: 0.5, g: 0.4, b: 0.3, a: 0.02 }, end_colour: { r: 0.5, g: 0.4, b: 0.3, a: 0.0 } }
}

## Where the devil crosses the road, and when: the jeep is then 14 m short of
## it, 178 m down the road, with the sun about to set ahead.
crossing_z : F32
crossing_z = -192.0

crosses_at : F32
crosses_at = Walk.seconds_in(178.0)

## It rises 9 walk seconds before it crosses, about 28 m out on the right,
## as the kangaroo bounds off; it lives 15.5 s, falling apart over its last
## 3, a few metres past the jeep on the left.
born_at : F32
born_at = crosses_at - 9.0

lifetime : F32
lifetime = 15.5

## How fast it wanders across, in metres a walk second.
drift_speed : F32
drift_speed = 3.2

## How strong it is `t` seconds after it rises: up over 2.5 s, steady, and
## down over its last 3.
envelope : F32 -> F32
envelope = |t| F32.min(smooth(t / 2.5), smooth((lifetime - t) / 3.0))

## Its foot on the ground `t` seconds after it rises: right to left across
## the road, wandering a little up and down it.
foot_at : F32 -> Vocabulary.Vec3
foot_at = |t| {
	since = t - 9.0
	{ x: 0.0 - drift_speed * since, y: 0.0, z: crossing_z + 2.2 * (0.55 * t).sin() + 1.1 * (1.3 * t + 1.0).sin() }
}

## Its travel then, in metres a walk second: the slope of `foot_at`.
travel_at : F32 -> Vocabulary.Vec3
travel_at = |t| { x: 0.0 - drift_speed, y: 0.0, z: 2.2 * 0.55 * (0.55 * t).cos() + 1.1 * 1.3 * (1.3 * t + 1.0).cos() }

## The dust's colour, lit by the low sun as it sets and dimmed by the haze
## at `distance` metres, as the walk's fog would dim it (particles take no
## fog of their own).
dust_light : Daylight.Moment, F32 -> Vocabulary.Rgb
dust_light = |moment, distance| {
	sun = F32.max(0.0, F32.min(1.0, (moment.sun_elevation + 0.035) / 0.12))
	lit = { r: 0.34 + 0.62 * sun, g: 0.24 + 0.4 * sun, b: 0.2 + 0.18 * sun }
	haze = { r: 0.5 - 0.26 * moment.dusk_share, g: 0.58 - 0.44 * moment.dusk_share, b: 0.7 - 0.55 * moment.dusk_share }
	share = 0.4 * F32.max(0.0, F32.min(1.0, (distance - 40.0) / 300.0))
	{ r: lit.r + (haze.r - lit.r) * share, g: lit.g + (haze.g - lit.g) * share, b: lit.b + (haze.b - lit.b) * share }
}

smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

column_id : U64
column_id = 1

skirt_id : U64
skirt_id = 2

flecks_id : U64
flecks_id = 3

warm_id : U64
warm_id = 4

expect DustDevil.emitters({ walked: 100.0, walking: Bool.True, eye: { x: 0.0, y: 1.65, z: -100.0 }, moment: Daylight.moment_at(0.3) }).is_empty()

expect DustDevil.emitters({ walked: 178.0, walking: Bool.True, eye: { x: 0.0, y: 1.65, z: -178.0 }, moment: Daylight.moment_at(0.55) }).len() == 3

# It is gone before the walk nears the tavern.
expect DustDevil.emitters({ walked: 260.0, walking: Bool.True, eye: { x: 0.0, y: 1.65, z: -260.0 }, moment: Daylight.moment_at(0.8) }).is_empty()

# It crosses the road's middle at its crossing time, in front of the jeep.
expect (foot_at(crosses_at - born_at)).x.abs() < 0.01 and ((foot_at(crosses_at - born_at)).z - crossing_z).abs() < 3.5

# Paused, its particles stand still.
expect DustDevil.emitters({ walked: 178.0, walking: Bool.False, eye: { x: 0.0, y: 1.65, z: -178.0 }, moment: Daylight.moment_at(0.55) }).all(|e| e.time_scale == 0.0)

# Its travel is the slope of its foot's path.
expect {
	a = foot_at(5.0)
	b = foot_at(5.001)
	v = travel_at(5.0)
	((b.x - a.x) / 0.001 - v.x).abs() < 0.05 and ((b.z - a.z) / 0.001 - v.z).abs() < 0.05
}
