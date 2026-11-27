import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Vocabulary

## How a glass of beer looks, from full to drained: a straight glass with a
## thick base, amber beer under a white head of foam, and, above the beer
## as it goes down, the bare glass, open at the top so the eye can look
## into it. It is drawn only; Drink.roc and Roost.roc say where it is.
##
## Rocco's glass would need blending, which its primitives' pipelines do
## not have, so the glass is opaque: the beer's own column, the foam over
## it, and a ring of thin glossy staves for the empty glass above the
## beer. The staves leave the top open, so a look down into the glass, or
## along it as it tips toward the eye, sees the beer's surface sink.
BeerGlassArt := [].{

	## The glass's draws, its base's middle at `base`, turned by `turn` (its
	## axis is the turn's +y), with `level` of the beer left, from 1 (full,
	## the head domed over the rim) to 0 (drained). Once the first draught is
	## taken the head is gone, and a ring of foam clings round the beer's
	## surface as it sinks, left at the bottom once it is drained. Their ids
	## run from `first_id`.
	draws : { base : Vocabulary.Vec3, turn : Quat.Quat, level : F32, first_id : U64 } -> List(Vocabulary.Draw)
	draws = |{ base, turn, level, first_id }| {
		left = F32.max(0.0, F32.min(1.0, level))
		beer_top = bottom + left * beer_depth
		whole = left > untouched
		parts = List.join([
			[base_disc],
			if (left > 0.0) [beer(beer_top)] else [],
			if (whole) [foam(beer_top, beer_top + foam_depth), head(left)] else lacing(beer_top),
			staves(if (whole) beer_top + foam_depth else beer_top),
		])
		parts.map_with_index(
			|draw, i| {
				..draw,
				id: first_id + i.to_u64(),
				pos: Vec3.add(base, Quat.rotate(draw.pos, turn)),
				rot: Quat.mul(turn, draw.rot),
				casts_shadow: Bool.False,
			},
		)
	}

	## The glass's height, its outer radius, and how high above the base a
	## hand closes on it.
	height : F32
	height = 0.16

	radius : F32
	radius = 0.042

	grip : F32
	grip = 0.075
}

## How thick the glass's base is, how deep the beer stands when full, and
## the head of foam over it.
bottom : F32
bottom = 0.012

beer_depth : F32
beer_depth = 0.126

foam_depth : F32
foam_depth = 0.022

## The beer left above which the glass still has its head: until the
## first draught.
untouched : F32
untouched = 0.97

## How many staves ring the empty glass, and how thick each is.
stave_count : U64
stave_count = 16

stave_thickness : F32
stave_thickness = 0.0035

## The thick base, pale glass.
base_disc : Vocabulary.Draw
base_disc = shaped(Cylinder, { x: 0.0, y: bottom / 2.0, z: 0.0 }, { x: 2.0 * BeerGlassArt.radius, y: bottom, z: 2.0 * BeerGlassArt.radius }, glass_colour, glass_material)

## The beer from the base up to `top`, a touch aglow as the lamp shines
## through it.
beer : F32 -> Vocabulary.Draw
beer = |top| {
	..shaped(Cylinder, { x: 0.0, y: (bottom + top) / 2.0, z: 0.0 }, { x: 2.0 * BeerGlassArt.radius, y: top - bottom, z: 2.0 * BeerGlassArt.radius }, amber, wet_material),
	glow: { r: 0.09, g: 0.035, b: 0.0 },
}

## The foam from the beer's top to `top`: the full glass's head.
foam : F32, F32 -> Vocabulary.Draw
foam = |from, top| shaped(Cylinder, { x: 0.0, y: (from + top) / 2.0, z: 0.0 }, { x: 2.0 * BeerGlassArt.radius - 0.002, y: top - from, z: 2.0 * BeerGlassArt.radius - 0.002 }, foam_colour, foam_material)

## A full glass's head, domed a little over the rim; it sinks into the
## glass with the first draught.
head : F32 -> Vocabulary.Draw
head = |left| {
	rise = (left - untouched) / (1.0 - untouched)
	shaped(Sphere, { x: 0.0, y: BeerGlassArt.height - 0.004, z: 0.0 }, { x: 2.0 * BeerGlassArt.radius - 0.003, y: 0.026 * rise, z: 2.0 * BeerGlassArt.radius - 0.003 }, foam_colour, foam_material)
}

## The foam clinging round the glass's wall at `at`, the beer's surface:
## small flat clumps, each its own size, with the beer showing between
## them and in the middle.
lacing : F32 -> List(Vocabulary.Draw)
lacing = |at|
	List.repeat({}, lace_count).map_with_index(
		|_, i| {
			angle = 2.0 * 3.1415927 * (i.to_f32() + 0.3 * (i % 3).to_f32()) / lace_count.to_f32()
			size = 0.011 + 0.005 * ((i * 7) % 4).to_f32() / 3.0
			out = BeerGlassArt.radius - 0.004 - size / 2.0
			{
				..shaped(Sphere, { x: out * angle.sin(), y: at + 0.002, z: out * angle.cos() }, { x: size, y: 0.006, z: 0.7 * size }, foam_colour, foam_material),
				rot: Quat.from_yaw(angle),
			}
		},
	)

lace_count : U64
lace_count = 14

## The bare glass from `from` to the rim: thin staves standing round the
## circle, each facing out, overlapping a little at their edges.
staves : F32 -> List(Vocabulary.Draw)
staves = |from| {
	tall = BeerGlassArt.height - from
	if (tall < 0.002) []
	else {
		width = 2.0 * BeerGlassArt.radius * (3.1415927 / stave_count.to_f32()).sin() * 1.12
		List.repeat({}, stave_count).map_with_index(
			|_, i| {
				angle = 2.0 * 3.1415927 * i.to_f32() / stave_count.to_f32()
				out = BeerGlassArt.radius - stave_thickness / 2.0
				{
					..shaped(Cube, { x: out * angle.sin(), y: from + tall / 2.0, z: out * angle.cos() }, { x: width, y: tall, z: stave_thickness }, glass_colour, glass_material),
					rot: Quat.from_yaw(angle),
				}
			},
		)
	}
}

shaped : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb, Material.Override -> Vocabulary.Draw
shaped = |shape, pos, scale, tint, material| { ..Draw.default, mesh: Mesh.primitive(shape), pos, scale, tint, material }

amber : Vocabulary.Rgb
amber = { r: 0.62, g: 0.32, b: 0.04 }

foam_colour : Vocabulary.Rgb
foam_colour = { r: 0.93, g: 0.9, b: 0.82 }

## Bare glass in a dim room: grey, faintly green, and smooth, but not so
## glossy that a lamp overhead blazes in it as the walker drinks.
glass_colour : Vocabulary.Rgb
glass_colour = { r: 0.3, g: 0.34, b: 0.32 }

glass_material : Material.Override
glass_material = { ..Material.default, properties: [Roughness(0.3)] }

wet_material : Material.Override
wet_material = { ..Material.default, properties: [Roughness(0.15)] }

foam_material : Material.Override
foam_material = { ..Material.default, properties: [Roughness(0.7)] }

at_rest : { base : Vocabulary.Vec3, turn : Quat.Quat, level : F32, first_id : U64 }
at_rest = { base: { x: 0.0, y: 0.0, z: 0.0 }, turn: Quat.identity, level: 1.0, first_id: 0 }

# A full glass is the beer, the foam, the domed head and its base; the
# staves are too short to draw.
expect BeerGlassArt.draws(at_rest).len() == 4

# Drained, the base, the ring of foam left at the bottom and the sixteen
# staves of bare glass, which reach the rim.
expect {
	empty = BeerGlassArt.draws({ ..at_rest, level: 0.0 })
	tops = empty.keep_if(|d| d.mesh == Mesh.primitive(Cube)).map(|d| d.pos.y + d.scale.y / 2.0)
	empty.len() == 1 + lace_count + stave_count and tops.all(|top| (top - BeerGlassArt.height).abs() < 0.0001)
}

# Half drained, the beer stands half as deep.
expect {
	half = BeerGlassArt.draws({ ..at_rest, level: 0.5 })
	beer_draw = half.get(1) ?? Draw.default
	(beer_draw.scale.y - beer_depth / 2.0).abs() < 0.0001
}
