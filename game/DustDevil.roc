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
## The module has two halves, and the seam between our game and Rocco runs
## between them:
##
## - **Ours:** `state` works out the devil from the walk: where its foot is,
##   how fast it travels, how strong it is, the colour the sun and the haze
##   give its dust, and the clock its particles run on. It is plain game
##   code, and of Rocco it uses only the vector and colour types.
## - **What crosses to Rocco:** `column`, `skirt` and `flecks` each turn that
##   state into one of Rocco's particle sources (`Vocabulary.Emitter`),
##   starting from `Emitter.default` and setting only the fields that source
##   needs. They are the only code that builds the devil's Emitters.
##
## The column spins, lifts and flares into a funnel as it rises; the skirt
## is low dust kicked out round the foot; the flecks are bits of grass
## whirled fast round and up and falling back. The spin, the lift (or the
## flecks' fall) and the flare are the Emitter's `swirl`, `acceleration` and
## `outward`; each particle starts on a disc round the foot (`spawn_radius`)
## and carries the devil's own travel, so the dust stays round it as it
## moves. Like the kangaroo it is placed by the walk down the road, and its
## particles run on the walk's clock (`time_scale`), so a pause holds the
## whole whirl still in the air.
DustDevil := [].{

	## The walk as the devil is seen from it: `walked` metres down the road,
	## `walking` or paused, the walker's `eye`, and the light of `moment`.
	Watcher : {
		walked : F32,
		walking : Bool,
		eye : Vocabulary.Vec3,
		moment : Daylight.Moment,
	}

	## The devil at one moment, all of it ours: its `foot` on the ground and
	## its `travel` across the road (in metres a walk second), its `strength`
	## from 0 as it rises to 1 and back to 0 as it falls apart, the colour
	## `lit` its dust takes from the sun and the haze, and the `clock` its
	## particles run on (the walk's tempo, or 0 while paused).
	State : {
		foot : Vocabulary.Vec3,
		travel : Vocabulary.Vec3,
		strength : F32,
		lit : Vocabulary.Rgb,
		clock : F32,
	}

	## The devil as `watcher` sees it: `Up` while it whirls, `Down` before
	## it rises and after it falls apart.
	state : Watcher -> [Up(State), Down]
	state = |{ walked, walking, eye, moment }| {
		age = Walk.seconds_in(walked) - born_at
		if age < 0.0 or age > lifetime {
			Down
		} else {
			foot = foot_at(age)
			distance = Vec3.length(Vec3.sub(foot, eye))
			Up({
				foot,
				travel: travel_at(age),
				strength: envelope(age),
				lit: dust_light(moment, distance),
				clock: if walking {
					Walk.tempo
				} else {
					0.0
				},
			})
		}
	}

	## The particle sources while the devil is up: its state, handed to
	## Rocco as three Emitters.
	emitters : Watcher -> List(Vocabulary.Emitter)
	emitters = |watcher| match state(watcher) {
		Up(devil) => [
			column(devil),
			skirt(devil),
			flecks(devil),
		]
		Down => []
	}

	## A warm-up source, for Warm: a few faint motes in front of the eye, so
	## a driver finishes the particle pipeline before the walk starts.
	warm : Vocabulary.Vec3 -> Vocabulary.Emitter
	warm = |eye| {
		faint_dust = {
			r: 0.5,
			g: 0.4,
			b: 0.3,
			a: 0.02,
		}
		{
			..Emitter.default,
			id: warm_id,
			position: {
				x: eye.x,
				y: 1.2,
				z: eye.z - 6.0,
			},
			rate: 40.0,
			lifetime: 0.4,
			start_size: 0.1,
			end_size: 0.1,
			start_colour: faint_dust,
			end_colour: { ..faint_dust, a: 0.0 },
		}
	}
}

# ── Ours: the devil's path, strength and colour ──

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

## How strong it is `age` seconds after it rises: up over 2.5 s, steady,
## and down over its last 3.
envelope : F32 -> F32
envelope = |age| F32.min(smooth(age / 2.5), smooth((lifetime - age) / 3.0))

## Its foot on the ground `age` seconds after it rises: right to left across
## the road, wandering a little up and down it.
foot_at : F32 -> Vocabulary.Vec3
foot_at = |age| {
	since = age - 9.0
	swing = 2.2 * (0.55 * age).sin()
	sway = 1.1 * (1.3 * age + 1.0).sin()
	{
		x: 0.0 - drift_speed * since,
		y: 0.0,
		z: crossing_z + swing + sway,
	}
}

## Its travel then, in metres a walk second: the slope of `foot_at`.
travel_at : F32 -> Vocabulary.Vec3
travel_at = |age| {
	wander = 2.2 * 0.55 * (0.55 * age).cos() + 1.1 * 1.3 * (1.3 * age + 1.0).cos()
	{
		x: 0.0 - drift_speed,
		y: 0.0,
		z: wander,
	}
}

## The dust's colour, lit by the low sun as it sets and dimmed by the haze
## at `distance` metres, as the walk's fog would dim it (particles take no
## fog of their own).
dust_light : Daylight.Moment, F32 -> Vocabulary.Rgb
dust_light = |moment, distance| {
	sun = F32.max(0.0, F32.min(1.0, (moment.sun_elevation + 0.035) / 0.12))
	lit = {
		r: 0.34 + 0.62 * sun,
		g: 0.24 + 0.4 * sun,
		b: 0.2 + 0.18 * sun,
	}
	haze = {
		r: 0.5 - 0.26 * moment.dusk_share,
		g: 0.58 - 0.44 * moment.dusk_share,
		b: 0.7 - 0.55 * moment.dusk_share,
	}
	share = 0.4 * F32.max(0.0, F32.min(1.0, (distance - 40.0) / 300.0))
	{
		r: lit.r + (haze.r - lit.r) * share,
		g: lit.g + (haze.g - lit.g) * share,
		b: lit.b + (haze.b - lit.b) * share,
	}
}

smooth : F32 -> F32
smooth = |share| {
	clamped = F32.max(0.0, F32.min(1.0, share))
	clamped * clamped * (3.0 - 2.0 * clamped)
}

## The dust's colour `lit`, each channel darkened by `shade` (1 leaves it
## as lit), at opacity `alpha`.
tint : Vocabulary.Rgb, { shade : F32, alpha : F32 } -> Vocabulary.Rgba
tint = |lit, { shade, alpha }| {
	r: lit.r * shade,
	g: lit.g * shade,
	b: lit.b * shade,
	a: alpha,
}

## A velocity spread as wide each way `across` the ground and `up` and down.
spread : { across : F32, up : F32 } -> Vocabulary.Vec3
spread = |{ across, up }| {
	x: across,
	y: up,
	z: across,
}

## An acceleration straight up by `lift` (a fall when it is negative).
upward : F32 -> Vocabulary.Vec3
upward = |lift| {
	x: 0.0,
	y: lift,
	z: 0.0,
}

# ── What crosses to Rocco: the devil's state as three particle sources ──
#
# Each builder takes the State and returns one Rocco Emitter. Its numbers
# are that source's own look; the State's values are what move it.

column_id : U64
column_id = 1

## The column: dust rising from a disc round the foot, carried along with
## the devil, spinning, lifting and flaring into a funnel as it climbs, all
## the more the stronger the devil is.
column : DustDevil.State -> Vocabulary.Emitter
column = |{ foot, travel, strength, lit, clock }| {
	..Emitter.default,
	id: column_id,
	seed: 41,
	position: { ..foot, y: 0.15 },
	rate: 190.0 * strength,
	lifetime: 3.0,
	start_size: 0.4,
	end_size: 1.6,
	start_colour: tint(lit, { shade: 1.0, alpha: 0.38 }),
	end_colour: tint(lit, { shade: 0.8, alpha: 0.0 }),
	velocity: { ..travel, y: 2.2 * strength + 0.4 },
	velocity_spread: spread({ across: 0.2, up: 0.6 }),
	acceleration: upward(0.5 * strength),
	spawn_radius: 0.45,
	swirl: 1.0 + 3.5 * strength,
	outward: 0.25 + 0.55 * strength,
	time_scale: clock,
}

skirt_id : U64
skirt_id = 2

## The skirt: big, faint puffs of earthy dust kicked out round the foot over
## a wide disc, swelling as they spread, slowed by the air and settling back.
skirt : DustDevil.State -> Vocabulary.Emitter
skirt = |{ foot, travel, strength, lit, clock }| {
	..Emitter.default,
	id: skirt_id,
	seed: 43,
	position: { ..foot, y: 0.25 },
	rate: 55.0 * strength,
	lifetime: 2.4,
	start_size: 0.8,
	end_size: 2.8,
	start_colour: {
		r: lit.r * 0.85,
		g: lit.g * 0.8,
		b: lit.b * 0.75,
		a: 0.22,
	},
	end_colour: {
		r: lit.r * 0.7,
		g: lit.g * 0.65,
		b: lit.b * 0.6,
		a: 0.0,
	},
	velocity: { ..travel, y: 0.45 },
	velocity_spread: spread({ across: 0.6, up: 0.25 }),
	acceleration: upward(-0.12),
	drag: 0.3,
	spawn_radius: 1.4,
	swirl: 2.2 * strength,
	outward: 0.9,
	time_scale: clock,
}

flecks_id : U64
flecks_id = 3

## The flecks: small dark bits of dry grass flung up fast, whirled round
## quicker than the dust, and falling back.
flecks : DustDevil.State -> Vocabulary.Emitter
flecks = |{ foot, travel, strength, lit, clock }| {
	grass = {
		r: 0.2 * lit.r,
		g: 0.16 * lit.g,
		b: 0.1 * lit.b,
		a: 0.95,
	}
	{
		..Emitter.default,
		id: flecks_id,
		seed: 47,
		position: { ..foot, y: 0.3 },
		rate: 80.0 * strength,
		lifetime: 2.2,
		start_size: 0.09,
		end_size: 0.06,
		start_colour: grass,
		end_colour: { ..grass, a: 0.0 },
		velocity: { ..travel, y: 3.6 * strength },
		velocity_spread: spread({ across: 0.4, up: 1.0 }),
		acceleration: upward(-1.6),
		spawn_radius: 0.8,
		swirl: 5.0 * strength,
		outward: 0.6,
		time_scale: clock,
	}
}

warm_id : U64
warm_id = 4

## The walk `walked` metres down the road, walking, seen from the road's
## middle at eye height, in the light `Daylight.moment_at(share)` gives.
road_watcher : F32, F32 -> DustDevil.Watcher
road_watcher = |walked, share| {
	walked,
	walking: Bool.True,
	eye: {
		x: 0.0,
		y: 1.65,
		z: 0.0 - walked,
	},
	moment: Daylight.moment_at(share),
}

expect DustDevil.emitters(road_watcher(100.0, 0.3)).is_empty()

expect DustDevil.emitters(road_watcher(178.0, 0.55)).len() == 3

# It is gone before the walk nears the tavern.
expect DustDevil.emitters(road_watcher(260.0, 0.8)).is_empty()

# It crosses the road's middle at its crossing time, in front of the jeep.
expect {
	foot = foot_at(crosses_at - born_at)
	foot.x.abs() < 0.01 and (foot.z - crossing_z).abs() < 3.5
}

# Paused, its particles stand still.
expect {
	paused = { ..road_watcher(178.0, 0.55), walking: Bool.False }
	DustDevil.emitters(paused).all(|source| source.time_scale == 0.0)
}

# Its travel is the slope of its foot's path.
expect {
	here = foot_at(5.0)
	next = foot_at(5.001)
	travel = travel_at(5.0)
	across = (next.x - here.x) / 0.001 - travel.x
	along = (next.z - here.z) / 0.001 - travel.z
	across.abs() < 0.05 and along.abs() < 0.05
}
