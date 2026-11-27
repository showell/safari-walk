import Assets
import Camp
import Daylight
import Grass
import Lattice
import Kangaroo
import Pond
import Tavern
import Ground
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Light
import pf.Material
import pf.Vocabulary

## What stands still along the road: the ground and the road itself, the
## conifers, grass on both verges, and three broadcast towers whose aviation
## lamps blink.
##
## The trees repeat every `tile` metres of road, and the grass every
## `grass_tile`: each item has its place in a tile, and stands in the copy of
## the tile that puts it between `behind` metres behind the walker and the
## rest of the tile ahead. Each copy (a lap) gets its own shape, offset, turn
## and size, and its own draw id, so the host never pairs an item that went
## behind with its next copy far ahead. However long the road, the draws stay
## 20 trees and 700 tufts.
Roadside := [].{

	## The ground: one wide plane whose Surface shader paints the dry grass
	## and the dirt road down its middle, and wet mud round the duck pond. It casts no shadow: nothing lies
	## under it, and drawing the whole plane into both shadow maps was 40
	## percent of the shadow passes' time. With `painted` off (`?ground=0`)
	## it is a plain plane the colour of the dry grass, with no shader of its own.
	ground : Bool -> Vocabulary.Node
	ground = |painted| Draw({
		..Draw.default,
		id: 2,
		mesh: Mesh.primitive(Plane),
		pos: { x: 0.0, y: 0.0, z: -350.0 },
		scale: { x: 1800.0, y: 1.0, z: 1800.0 },
		casts_shadow: Bool.False,
		tint: if (painted) Draw.default.tint else { r: 0.42, g: 0.34, b: 0.2 },
		material: if (painted) Material.surface(Ground.material(Assets.pack, { ..Ground.material_default, pond: Pond.place })) else Draw.default.material,
	})

	## Twenty conifers a tile, ten to a side, at steady but uneven spacing,
	## darkening as the sun drops. A tree near the far end of the window grows
	## out of the ground over 24 metres, so none pops into view.
	trees : Assets.Ids, Daylight.Moment, F32 -> List(Vocabulary.Node)
	trees = |ids, moment, walked| List.repeat({}, tree_count).map_with_index(
		|_, i| {
			side = if (i % 2 == 0) -1.0 else 1.0
			{ along, lap } = placed(walked, i.to_f32() * 10.0 + 5.0 * unit_hash(i, 2), tile)
			copy = i + tree_count * lap
			grown = F32.max(0.0, F32.min(1.0, (tile - behind - (along - walked)) / 24.0))
			{
				..Draw.default,
				id: 1000 + copy,
				mesh: shape_of(ids.trees, i + lap),
				pos: { x: side * (6.5 + 9.0 * unit_hash(copy, 1)), y: 0.0, z: -along },
				rot: Quat.from_yaw(6.2831853 * unit_hash(copy, 3)),
				scale: uniform(grown * (1.05 + 0.55 * unit_hash(copy, 4))),
				tint: Daylight.dusk_tint(moment),
			}
		},
	).keep_if(|draw| Pond.clear(draw.pos.x, draw.pos.z, 3.0) and Kangaroo.clear(draw.pos.z) and Tavern.clear(draw.pos.x, draw.pos.z) and Camp.is_clear_for_tree(draw.pos)).map(|draw| Draw(draw))

	## Grass tufts on both verges, thickest near the road, out to about 90
	## metres ahead; past that the ground's own paint stands for the grass. A
	## tuft near the far end grows out of the ground over 20 metres, so none
	## pops into view. The Grass shader bends them in the wind.
	##
	## The tufts are most of what the GPU draws (two thirds of the main
	## pass, measured in Firefox), so they reach only as far as they show: at
	## 90 metres a tuft is a few pixels high, in the haze; past 45 metres
	## every other pair of tufts shrinks away over 10 metres, so the far
	## verge holds half as many, and a tuft of no size is not drawn at all.
	## They stand at even
	## steps down their tile, each a little off its step, and are listed
	## nearest first: the host keeps that order within each shape's instanced
	## draw, so the GPU's depth test skips the hidden parts of farther tufts
	## instead of shading them.
	grass : Assets.Ids, F32 -> List(Vocabulary.Node)
	grass = |ids, walked| {
		nearest = nearest_tuft(walked)
		List.repeat({}, grass_count).map_with_index(
			|_, j| {
				i = (j + nearest) % grass_count
				side = if (i % 2 == 0) -1.0 else 1.0
				{ along, lap } = placed(walked, tuft_offset(i), grass_tile)
				copy = i + grass_count * lap
				ahead = along - walked
				grown = F32.max(0.0, F32.min(1.0, (grass_tile - behind - ahead) / 20.0))
				thinned = if (i % 4 < 2) 1.0 else F32.max(0.0, F32.min(1.0, (thin_until - ahead) / 10.0))
				{
					..Draw.default,
					id: 100000 + copy,
					mesh: shape_of(ids.grasses, i // 2 + lap),
					pos: { x: side * (2.4 + 14.0 * unit_hash(copy, 5) * unit_hash(copy, 6)), y: 0.0, z: -along },
					rot: Quat.from_yaw(6.2831853 * unit_hash(copy, 8)),
					scale: uniform(grown * thinned * (0.45 + 0.4 * unit_hash(copy, 9))),
					casts_shadow: Bool.False,
					material: grass_material,
				}
			},
		).keep_if(|draw| draw.scale.x > 0.0 and Pond.grass_clear(draw.pos.x, draw.pos.z) and Tavern.clear(draw.pos.x, draw.pos.z) and Camp.is_clear_for_tuft(draw.pos)).map(|draw| Draw(draw))
	}

	## The tufts' material: the Grass shader, both faces, cut out where the
	## blades are thin.
	grass_material : Material.Override
	grass_material = { ..Material.surface(Grass.material(Assets.pack, Grass.material_default)), properties: [DoubleSided(Bool.True), Alpha(Mask(0.3))] }

	## The towers' material: the Lattice shader, which draws a member
	## thinner than a pixel a pixel wide and as faint as it is thin, so it
	## blends.
	tower_material : Material.Override
	tower_material = { ..Material.surface(Lattice.material(Assets.pack, Lattice.material_default)), properties: [Alpha(Blend)] }

	## Three broadcast towers, from scripts/tower/make_towers.roc: a guyed
	## mast beside the road, a self-supporting tower farther on to the left,
	## and a taller mast far ahead toward the sunset. Each is one Draw; its
	## aviation lamps are its mesh's fourth material, which glows hot enough
	## to bloom for 0.6 seconds in every 1.6, each tower at its own phase.
	## The near mast's top lamp lights the mast around it, while the `eye`
	## is within `glow_reach` of it (Roadside.mast_glow). No tower casts a
	## shadow: the lattice is finer than the shadow map, and would only
	## flicker.
	towers : Assets.Ids, Daylight.Moment, { seconds : F32, lattice : Bool, eye : Vocabulary.Vec3 } -> List(Vocabulary.Node)
	towers = |ids, moment, { seconds, lattice, eye }| {
		standing = [
			{ mesh: ids.mast, asset: Assets.mast_name, pos: { x: 38.0, y: 0.0, z: -150.0 }, yaw: 0.0, size: 1.0, phase: 0.0 },
			{ mesh: ids.tower, asset: Assets.tower_name, pos: { x: -55.0, y: 0.0, z: -250.0 }, yaw: 0.4, size: 1.0, phase: 0.5 },
			{ mesh: ids.mast, asset: Assets.mast_name, pos: { x: 150.0, y: 0.0, z: -500.0 }, yaw: 0.9, size: 1.3, phase: 1.1 },
		]
		draws = standing.map_with_index(
			|one, i| {
				lamps = if (lit(seconds + one.phase)) { x: 60.0, y: 4.0, z: 2.0 } else { x: 0.3, y: 0.01, z: 0.01 }
				Draw({
					..Draw.default,
					id: 50 + i,
					mesh: one.mesh,
					pos: one.pos,
					rot: Quat.from_yaw(one.yaw),
					scale: uniform(one.size),
					tint: Daylight.dusk_tint(moment),
					casts_shadow: Bool.False,
					material: if (lattice) tower_material else Draw.default.material,
					slot_materials: [{ slot: { mesh: { pack: Assets.pack, asset: one.asset }, source_material: lamp_material }, material: { ..Material.default, properties: [Emission(lamps)] } }],
				})
			},
		)
		List.join([draws, Roadside.mast_glow(seconds, eye)])
	}

	## The near mast's top lamp's light, which lights the mast round it. It
	## stays in the Scene while the eye is within `glow_reach` of it, its
	## colour on and off with the lamp, and is left out farther off, where
	## the 14 m it reaches lights nothing that shows. A light that came and
	## went with the lamp put out other lights in Rocco: in the tavern's lot,
	## the porch light's pool on the ground went dark for the 0.6 s of every
	## 1.6 the lamp was lit, 200 m behind the eye (probe=approach).
	mast_glow : F32, Vocabulary.Vec3 -> List(Vocabulary.Node)
	mast_glow = |seconds, eye|
		if (Vec3.length(Vec3.sub(eye, mast_lamp)) > glow_reach) []
		else [Light(Light.point(mast_lamp, scale(mast_red, if (lit(seconds)) 1.0 else 0.0), 14.0))]
}

## The length of road after which the trees repeat, the same for the
## grass, and how far behind the walker an item stays before it moves to the
## next copy ahead.
tile : F32
tile = 200.0

grass_tile : F32
grass_tile = 100.0

## Where the far verge's thinning ends: every other pair of tufts is gone
## past this many metres ahead.
thin_until : F32
thin_until = 55.0

behind : F32
behind = 8.0

## Where an item whose place in its tile of `length` metres is `offset`
## metres stands, as metres down the road, and which copy of the tile it is in.
placed : F32, F32, F32 -> { along : F32, lap : U64 }
placed = |walked, offset, length| {
	lap = 0.0 - (offset + behind - walked).div_floor_by(length)
	{ along: offset + lap * length, lap: (lap + 1.0).to_u64_wrap() }
}

## Whether the aviation lamps are on at `seconds`: 0.6 seconds in every 1.6.
lit : F32 -> Bool
lit = |seconds| seconds - 1.6 * seconds.div_floor_by(1.6) < 0.6

## The lamps' material index in both tower meshes (make_towers.roc).
lamp_material : U32
lamp_material = 3

## The near mast's top lamp: 90 m of mast, the 5 m whip and half the lamp.
mast_top : F32
mast_top = 95.35

## The near mast's top lamp, its light's colour, and how far from it the
## eye still gets its light (Roadside.mast_glow).
mast_lamp : Vocabulary.Vec3
mast_lamp = { x: 38.0, y: mast_top, z: -150.0 }

mast_red : Vocabulary.Rgb
mast_red = { r: 6.0, g: 0.3, b: 0.15 }

scale : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
scale = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

glow_reach : F32
glow_reach = 160.0

# Near the mast its lamp's light is always in the Scene, lit or not; from
# the tavern's lot it is never there, so it can never come and go there.
expect Roadside.mast_glow(0.1, { x: 0.0, y: 1.65, z: -150.0 }).len() == 1 and Roadside.mast_glow(1.0, { x: 0.0, y: 1.65, z: -150.0 }).len() == 1

expect Roadside.mast_glow(0.1, { x: -5.0, y: 1.65, z: -358.0 }).is_empty()

tree_count : U64
tree_count = 20

## Where tuft `i` stands in its tile: its step down the tile, moved by up to
## 0.4 of a step either way.
tuft_offset : U64 -> F32
tuft_offset = |i| grass_tile * (i.to_f32() + 0.1 + 0.8 * unit_hash(i, 7)) / grass_count.to_f32()

## The tuft whose step is the first ahead of the point `behind` metres back,
## where the tufts' laps change: the nearest tuft still standing.
nearest_tuft : F32 -> U64
nearest_tuft = |walked| {
	back = walked - behind
	into = back - grass_tile * back.div_floor_by(grass_tile)
	step = (into * grass_count.to_f32() / grass_tile).to_u64_wrap() % grass_count
	if (tuft_offset(step) < into) (step + 1) % grass_count else step
}

grass_count : U64
grass_count = 700

uniform : F32 -> Vocabulary.Vec3
uniform = |size| { x: size, y: size, z: size }

## The mesh for item `i`, taking the shapes in turn. 0 before they load.
shape_of : List(U32), U64 -> U32
shape_of = |meshes, i| if (meshes.is_empty()) 0 else meshes.get(i % meshes.len()) ?? 0

## A fixed pseudo-random number from 0 to 1 for item `i`; each `salt` gives
## an unrelated one, so the layout is the same on every run.
unit_hash : U64, U64 -> F32
unit_hash = |i, salt| {
	# splitmix64's mixing, with additions in place of its xors.
	seeded = (i * 2 + 1).times_wrap(0x9E3779B97F4A7C15).plus_wrap(salt.times_wrap(0xBF58476D1CE4E5B9))
	mixed = seeded.plus_wrap(seeded.shr_zf_wrap(31)).times_wrap(0x94D049BB133111EB)
	spread = mixed.plus_wrap(mixed.shr_zf_wrap(29))
	spread.shr_zf_wrap(40).to_f32() / 16777216.0
}

# Twenty trees a tile, less any that would stand in the duck pond.
expect {
	count = Roadside.trees(Assets.unloaded, Daylight.moment_at(0.0), 0.0).len()
	count >= 18 and count <= 20
}

# An item stays put until it is `behind` metres behind the walker, then
# stands a tile further on, in the next lap.
expect placed(0.0, 30.0, tile) == { along: 30.0, lap: 1 } and placed(37.0, 30.0, tile) == { along: 30.0, lap: 1 }
expect placed(39.0, 30.0, tile) == { along: 230.0, lap: 2 }
expect placed(0.0, 2.0, tile).along == 2.0
expect placed(39.0, 30.0, grass_tile) == { along: 130.0, lap: 2 }

# About 45 metres of full grass and 40 of half, less the last tufts growing in.
expect {
	count = Roadside.grass(Assets.unloaded, 0.0).len()
	count > 450 and count < 600
}

# The tufts are listed nearest first: the first stands just behind the
# walker, and the last near the far end of the grass.
expect {
	walked = 137.0
	alongs = Roadside.grass(Assets.unloaded, walked).map(
		|node| match node {
			Draw(draw) => 0.0 - draw.pos.z - walked
			_ => -1000.0
		},
	)
	first = alongs.first() ?? 1000.0
	last = alongs.last() ?? -1000.0
	first > -9.0 and first < -7.0 and last > 90.0 and last < 92.0
}

expect List.repeat({}, 699).map_with_index(|_, i| tuft_offset(i) < tuft_offset(i + 1)).all(|ordered| ordered)

expect List.repeat({}, 50).map_with_index(|_, i| unit_hash(i, 3)).all(|u| u >= 0.0 and u < 1.0)

# Neighbouring items land far apart: the hashes of 200 items fill 0 to 1.
expect {
	hashes = List.repeat({}, 200).map_with_index(|_, i| unit_hash(i, 5))
	hashes.any(|u| u < 0.05) and hashes.any(|u| u > 0.95) and hashes.any(|u| u > 0.45 and u < 0.55)
}
