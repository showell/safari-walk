import Assets
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Environment
import pf.Light
import pf.Material
import pf.Vocabulary

## The light of one moment of the walk, from late afternoon to dusk. The sun
## sets ahead of the walker and a little to the right, as the skies were
## painted (scripts/prepare_assets.py, SUN_AZIMUTH).
Daylight := [].{

	## How high the sun stands, and how far the day has gone toward dusk.
	Moment : {
		## The sun's height above the horizon, in radians. Below 0 it has set.
		sun_elevation : F32,

		## 0 in the afternoon, 1 at dusk: the sky blend, the fog colour and
		## the exposure follow it.
		dusk_share : F32,
	}

	## The moment when `fraction` of the walk is done: the sun falls from 16
	## degrees, sets a little past halfway, and stops 4 degrees below the
	## horizon.
	moment_at : F32 -> Moment
	moment_at = |fraction| {
		sun_elevation = degrees(F32.max(-4.0, 16.0 - 27.0 * fraction))
		{ sun_elevation, dusk_share: smooth_rise(sun_elevation, { from: degrees(12.0), to: degrees(-1.0) }) }
	}

	## The unit direction from the walker toward the sun.
	toward_sun : Moment -> Vocabulary.Vec3
	toward_sun = |moment| {
		across = Vec3.normalize({ x: 0.35, y: 0.0, z: -1.0 })
		up = moment.sun_elevation.sin()
		level = moment.sun_elevation.cos()
		{ x: across.x * level, y: up, z: across.z * level }
	}

	## The sun, which casts the shadows unless `shadows` is off, and a dim
	## blue fill from the sky.
	lights : Moment, Bool -> List(Vocabulary.Node)
	lights = |moment, shadows| {
		strength = smooth_rise(moment.sun_elevation, { from: degrees(-2.0), to: degrees(4.0) })
		high_sun = { r: 3.4, g: 2.75, b: 1.95 }
		low_sun = { r: 2.6, g: 1.05, b: 0.38 }
		colour = scale_colour(mix_colour(high_sun, { toward: low_sun, share: moment.dusk_share }), strength)
		[
			Light(if (shadows) Light.sun(Vec3.neg(toward_sun(moment)), colour) else Light.directional(Vec3.neg(toward_sun(moment)), colour)),
			# The fill that lifts the shadows: a little more than the sky alone
			# gives, so the shade under the trees keeps some detail.
			Light(Light.ambient(mix_colour({ r: 0.06, g: 0.068, b: 0.082 }, { toward: { r: 0.05, g: 0.05, b: 0.095 }, share: moment.dusk_share }))),
		]
	}

	## The sky blend, Aces (which keeps the afternoon sky blue where AgX greys
	## it), linear fog in the horizon's colour, and bloom. Aces darkens the
	## dusk, so the exposure rises as the light goes.
	## `shown` scales the exposure, from 0 (black) to 1, for the fade at
	## each end of the road. The host takes an exposure of 0 as 1, so black
	## is a small exposure instead. `bloom` off draws none.
	## The blend never falls below `least_blend`, so the host makes its blend
	## pipeline and targets in the first frame, behind the loading line,
	## rather than the moment the sun starts down, mid-walk. `skyblend` off
	## keeps the afternoon sky, with no blend.
	## `indoors`, from 0 outside to 1 inside the tavern, clears the fog to the
	## hall's air: the dark colour of lamplit smoke, but so thin that the whole
	## room reads clearly and only its far end dims a little; the smokers'
	## wisps carry the smoke (Roost.emitters). `back_room`, from 0 to 1 as the
	## walker comes through the curtain (BackRoom.inside), thickens it to the
	## back room's: the same dark smoke from 2.5 m off, so the crowd across
	## the ring is a little veiled and the far walls sink into it. `focus` draws the smoke in round what the view is focused on,
	## `distance` metres off (Gaze.at): as its `share` rises the fog's start
	## moves to a metre past it (all the way by a share of 0.4, so nothing in
	## front of it is veiled), and by its share the fog thickens quickly
	## behind, so it stands clear and what lies beyond sinks into the smoke,
	## as a shallow focus would leave it. Outdoors the haze is drawn in the
	## same way, more gently: from 4 m past the focus, and thinly.
	## That smoke darkens as it thickens (`focus_dim`): the hall's own smoke
	## colour, laid at 95% over the dim room, drew lighter than the room
	## behind it and washed the hall out in a bright brown haze.
	environment : Moment, Assets.Ids, { shown : F32, bloom : Bool, skyblend : Bool, indoors : F32, back_room : F32, focus : { share : F32, distance : F32 } } -> Vocabulary.Environment
	environment = |moment, ids, { shown, bloom, skyblend, indoors, back_room, focus }| {
		afternoon_haze = { r: 0.50, g: 0.58, b: 0.70 }
		dusk_haze = { r: 0.24, g: 0.14, b: 0.15 }
		placed = F32.min(1.0, 2.5 * focus.share)
		open_haze = { color: mix_colour(afternoon_haze, { toward: dusk_haze, share: moment.dusk_share }), start: 40.0, end: 340.0, amount: 0.4, sky: 0.12 }
		outdoor_fog = {
			..open_haze,
			start: mix(open_haze.start, F32.min(open_haze.start, focus.distance + 4.0), placed),
			end: mix(open_haze.end, focus.distance + 120.0, focus.share),
			amount: mix(open_haze.amount, 0.6, focus.share),
		}
		hall_smoke = { color: { r: 0.09, g: 0.065, b: 0.045 }, start: 12.0, end: 60.0, amount: 0.12, sky: 0.12 }
		back_smoke = { color: { r: 0.075, g: 0.065, b: 0.058 }, start: 2.5, end: 20.0, amount: 0.5, sky: 0.12 }
		room_smoke = {
			color: mix_colour(hall_smoke.color, { toward: back_smoke.color, share: back_room }),
			start: mix(hall_smoke.start, back_smoke.start, back_room),
			end: mix(hall_smoke.end, back_smoke.end, back_room),
			amount: mix(hall_smoke.amount, back_smoke.amount, back_room),
			sky: hall_smoke.sky,
		}
		smoke = {
			..room_smoke,
			color: scale_colour(room_smoke.color, mix(1.0, focus_dim, focus.share)),
			start: mix(room_smoke.start, focus.distance + 1.0, placed),
			end: mix(room_smoke.end, focus.distance + 5.0, placed),
			amount: mix(room_smoke.amount, 0.95, focus.share),
		}
		{
			..Environment.default,
			sky: ids.afternoon_sky,
			sky_blend: if (skyblend) { to: ids.dusk_sky, amount: F32.max(least_blend, moment.dusk_share) } else Environment.default.sky_blend,
			clear: dusk_haze,
			tone_map: Aces,
			exposure: F32.max(0.001, shown * (1.22 + 0.48 * moment.dusk_share)),
			fog: if (indoors > 0.0) {
				color: mix_colour(outdoor_fog.color, { toward: smoke.color, share: indoors }),
				start: mix(outdoor_fog.start, smoke.start, indoors),
				end: mix(outdoor_fog.end, smoke.end, indoors),
				amount: mix(outdoor_fog.amount, smoke.amount, indoors),
				sky: outdoor_fog.sky,
			} else outdoor_fog,
			bloom: { strength: if (bloom) 0.22 else 0.0, threshold: 1.4, knee: 0.6 },
		}
	}

	## The sun's disc: a far sphere that glows hot enough to bloom. The sky
	## cubes hold no sun, because the sun moves and they don't.
	sun_disc : Moment, Vocabulary.Vec3 -> Vocabulary.Node
	sun_disc = |moment, eye| {
		strength = smooth_rise(moment.sun_elevation, { from: degrees(-1.5), to: degrees(1.0) })
		heat = mix_colour({ r: 40.0, g: 30.0, b: 16.0 }, { toward: { r: 38.0, g: 14.0, b: 3.0 }, share: moment.dusk_share })
		Draw({
			..Draw.default,
			id: sun_disc_id,
			mesh: Mesh.primitive(Sphere),
			pos: Vec3.add(eye, Vec3.scale(toward_sun(moment), 290.0)),
			scale: { x: 7.0, y: 7.0, z: 7.0 },
			tint: { r: 0.0, g: 0.0, b: 0.0 },
			glow: scale_colour(heat, strength),
			casts_shadow: Bool.False,
			material: { ..Material.default, properties: [Unlit(Bool.True)] },
		})
	}

	## The tint of the conifers and the zebras as the sun drops: none in the
	## afternoon, and much darker once the sun has set. The light of the sky
	## alone leaves them too bright at dusk, as if lit from the afternoon sky.
	dusk_tint : Moment -> Vocabulary.Rgb
	dusk_tint = |moment| {
		level = 1.0 - 0.45 * moment.dusk_share
		{ r: level, g: level, b: level }
	}
}

sun_disc_id : U64
sun_disc_id = 9

## How dark the smoke behind the focus is against the room's own, at full
## focus: dark enough that the hall behind the robot sinks a little darker
## than it was, never lighter.
focus_dim : F32
focus_dim = 0.25

## A share of the dusk sky too small to see: a 256th.
least_blend : F32
least_blend = 0.00390625

degrees : F32 -> F32
degrees = |angle| angle * 3.1415927 / 180.0

## 0 at `from`, 1 at `to`, smooth between. `from` may be above `to`.
smooth_rise : F32, { from : F32, to : F32 } -> F32
smooth_rise = |value, { from, to }| {
	t = F32.max(0.0, F32.min(1.0, (value - from) / (to - from)))
	t * t * (3.0 - 2.0 * t)
}

mix_colour : Vocabulary.Rgb, { toward : Vocabulary.Rgb, share : F32 } -> Vocabulary.Rgb
mix_colour = |a, { toward, share }| { r: a.r + (toward.r - a.r) * share, g: a.g + (toward.g - a.g) * share, b: a.b + (toward.b - a.b) * share }

mix : F32, F32, F32 -> F32
mix = |a, b, share| a + (b - a) * share

scale_colour : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
scale_colour = |colour, factor| { r: colour.r * factor, g: colour.g * factor, b: colour.b * factor }

expect Daylight.moment_at(0.0).dusk_share == 0.0

expect Daylight.moment_at(1.0).dusk_share == 1.0

expect Daylight.toward_sun(Daylight.moment_at(0.0)).y > 0.2
