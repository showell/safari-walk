import Assets
import Daylight
import Water
import linalg.Quat
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Shader
import pf.Vocabulary

## A duck pond on the right verge, just past the first zebra's crossing: as
## the zebra crosses the road (about 11 seconds in) the pond lies beyond it,
## toward the low sun, so the water takes the sun's glint. Four ducks drift
## on it, bobbing, now and then dipping their heads, each trailing rings in
## the water (the Water shader gets their places). The ground round it is wet
## mud (the Ground shader), and no tree or tuft stands in it (Roadside asks
## `clear`).
##
## No CC0 duck model turned up (Quaternius's and Kenney's packs, Quaternius's
## farm animals, Poly Pizza), so each duck is built of Rocco's primitives:
## a sphere each for the body and the head, a flat box for the beak and a
## small one for the tail, and a thin disc for the drake's white neck ring:
## a mallard drake's green head and pale grey body or a hen's light browns,
## pale enough to read against the dark water. (The primitive sphere is finely tessellated, so two
## spheres a duck, not more.)
Pond := [].{

	## The pond's centre and radius, as the shaders take them: x and z the
	## centre, y the radius.
	place : Shader.Vec3
	place = { x: centre_x, y: radius, z: centre_z }

	## Whether a grass tuft may stand at (x, z): off the water and its shore,
	## and out of the strip of bare mud between the road and the pond, so
	## the walker sees the water over the verge.
	grass_clear : F32, F32 -> Bool
	grass_clear = |x, z| {
		strip = x > 0.0 and x < centre_x + radius + 2.0 and (z - centre_z).abs() < radius + 5.0
		!strip and Pond.clear(x, z, 1.5)
	}

	## Whether a thing at (x, z) stands `margin` metres or more off the water.
	clear : F32, F32, F32 -> Bool
	clear = |x, z, margin| {
		dx = x - centre_x
		dz = z - centre_z
		dx * dx + dz * dz > (radius + margin) * (radius + margin)
	}

	## The water and the ducks at `seconds` of the walk's clock.
	nodes : { seconds : F32, moment : Daylight.Moment } -> List(Vocabulary.Node)
	nodes = |{ seconds, moment }| {
		water = Draw({
			..Draw.default,
			id: 70,
			mesh: Mesh.primitive(Plane),
			pos: { x: centre_x, y: 0.03, z: centre_z },
			scale: { x: 2.0 * (radius + 2.0), y: 1.0, z: 2.0 * (radius + 2.0) },
			casts_shadow: Bool.False,
			material: { ..Material.surface(Water.material(Assets.pack, Water.material_default)), properties: [Alpha(Blend)] },
		})
		ducks = drifts.map_with_index(|drift, i| duck_draws(drift, i, seconds, Daylight.dusk_tint(moment)))
		List.join([[water], List.join(ducks)])
	}

	## The Water shader's values: the walk's clock, the pond, and where each
	## duck is.
	values : F32 -> Shader.Values
	values = |seconds| {
		at = drifts.map(|drift| { x: (duck_at(drift, seconds)).x, y: 0.0, z: (duck_at(drift, seconds)).z })
		Water.scene(
			Assets.pack,
			{
				clock: seconds,
				pond: place,
				duck_a: at.get(0) ?? far,
				duck_b: at.get(1) ?? far,
				duck_c: at.get(2) ?? far,
				duck_d: at.get(3) ?? far,
			},
		)
	}
}

centre_x : F32
centre_x = 12.0

centre_z : F32
centre_z = -80.0

radius : F32
radius = 7.0

## A place far from the pond, for a duck that is not there.
far : Shader.Vec3
far = { x: 1000.0, y: 0.0, z: 1000.0 }

## How a duck drifts: round the pond's centre at `orbit` metres, a turn
## every `turn` seconds (negative: the other way), starting at `start`
## (radians), a drake or a hen.
Drift : { orbit : F32, turn : F32, start : F32, drake : Bool }

drifts : List(Drift)
drifts = [
	{ orbit: 2.2, turn: 70.0, start: 0.4, drake: Bool.True },
	{ orbit: 3.1, turn: -95.0, start: 2.3, drake: Bool.False },
	{ orbit: 4.0, turn: 120.0, start: 4.1, drake: Bool.True },
	{ orbit: 4.6, turn: -150.0, start: 5.4, drake: Bool.False },
]

## Where a duck is, and the way it faces (radians, as Quat.from_yaw takes
## it: 0 is +x).
duck_at : Drift, F32 -> { x : F32, z : F32, heading : F32 }
duck_at = |drift, seconds| {
	angle = drift.start + 6.2831853 * seconds / drift.turn
	# A slow wander in and out, so the loop is not a ring.
	orbit = drift.orbit * (1.0 + 0.18 * (angle * 2.3 + drift.start).sin())
	x = centre_x + orbit * angle.cos()
	z = centre_z - orbit * angle.sin()
	# Moving along the loop: its tangent, the way the angle grows or shrinks.
	heading = if (drift.turn > 0.0) angle + 1.5707964 else angle - 1.5707964
	{ x, z, heading }
}

## A duck's five spheres. Its local +x is forward, +y up.
duck_draws : Drift, U64, F32, Vocabulary.Rgb -> List(Vocabulary.Node)
duck_draws = |drift, i, seconds, light| {
	{ x, z, heading } = duck_at(drift, seconds)
	phase = drift.start * 3.0
	bob = 0.015 * (seconds * 2.1 + phase).sin()
	# Now and then the head goes down to feed: a dip of a second every
	# eleven or so.
	cycle = seconds + phase - 11.0 * (seconds + phase).div_floor_by(11.0)
	dip = if (cycle < 1.0) (cycle * 3.1415927).sin() else 0.0
	forward = { x: heading.cos(), z: 0.0 - heading.sin() }
	part = |shape, offset, size, colour, n| {
		Draw({
			..Draw.default,
			id: 80 + i * 5 + n,
			mesh: Mesh.primitive(shape),
			pos: { x: x + forward.x * offset.x * duck_size, y: offset.y * duck_size + bob, z: z + forward.z * offset.x * duck_size },
			rot: Quat.from_yaw(heading),
			scale: { x: size.x * duck_size, y: size.y * duck_size, z: size.z * duck_size },
			tint: { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b },
		})
	}
	colours = if (drift.drake) drake else hen
	[
		part(Sphere, { x: 0.0, y: 0.08 }, { x: 0.5, y: 0.22, z: 0.27 }, colours.body, 0),
		part(Sphere, { x: 0.21 + 0.08 * dip, y: 0.29 - 0.24 * dip }, { x: 0.16, y: 0.15, z: 0.14 }, colours.head, 1),
		part(Cube, { x: 0.32 + 0.1 * dip, y: 0.27 - 0.24 * dip }, { x: 0.11, y: 0.03, z: 0.06 }, colours.beak, 2),
		part(Cube, { x: -0.25, y: 0.14 }, { x: 0.1, y: 0.05, z: 0.1 }, colours.tail, 3),
		part(Cylinder, { x: 0.18 + 0.06 * dip, y: 0.21 - 0.12 * dip }, { x: 0.15, y: 0.025, z: 0.15 }, colours.ring, 4),
	]
}

## How much larger than life the ducks are drawn, so they read at 20 m.
duck_size : F32
duck_size = 1.3

Colours : { body : Vocabulary.Rgb, head : Vocabulary.Rgb, beak : Vocabulary.Rgb, tail : Vocabulary.Rgb, ring : Vocabulary.Rgb }

## A mallard drake: pale grey body, green head, white neck ring, yellow beak,
## dark tail.
drake : Colours
drake = {
	body: { r: 0.74, g: 0.72, b: 0.67 },
	head: { r: 0.06, g: 0.42, b: 0.14 },
	beak: { r: 0.92, g: 0.76, b: 0.15 },
	tail: { r: 0.12, g: 0.12, b: 0.12 },
	ring: { r: 0.95, g: 0.95, b: 0.93 },
}

## A mallard hen: light browns all over, an orange beak; her ring is her
## breast's brown, so it does not show.
hen : Colours
hen = {
	body: { r: 0.64, g: 0.47, b: 0.27 },
	head: { r: 0.58, g: 0.43, b: 0.26 },
	beak: { r: 0.88, g: 0.48, b: 0.12 },
	tail: { r: 0.4, g: 0.28, b: 0.15 },
	ring: { r: 0.6, g: 0.45, b: 0.26 },
}

expect Pond.clear(0.0, -80.0, 2.0) and !Pond.clear(12.0, -80.0, 0.0)

# Every duck stays on the water.
expect List.repeat({}, 40).map_with_index(|_, t| t.to_f32() * 7.0).all(
	|t| drifts.all(|drift| !Pond.clear(duck_at(drift, t).x, duck_at(drift, t).z, -1.5)),
)

expect Pond.nodes({ seconds: 0.0, moment: Daylight.moment_at(0.0) }).len() == 21
