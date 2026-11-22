import Assets
import Daylight
import Grass
import Ground
import linalg.Quat
import mesh.Mesh
import pf.Draw
import pf.Light
import pf.Material
import pf.Vocabulary

## What stands still along the road: the ground and the road itself, the
## conifers, grass on both verges, and three broadcast towers whose aviation
## lamps blink.
##
## The trees and the grass repeat every `tile` metres of road: each item has
## its place in a tile, and stands in the copy of the tile that puts it
## between `behind` metres behind the walker and the rest of the tile ahead.
## Each copy (a lap) gets its own shape, offset, turn and size, and its own
## draw id, so the host never pairs an item that went behind with its next
## copy far ahead. However long the road, the draws stay 20 trees and 1,400
## tufts.
Roadside := [].{

	## The ground: one wide plane whose Surface shader paints the dry grass
	## and the dirt road down its middle.
	ground : Vocabulary.Node
	ground = Draw({
		..Draw.default,
		id: 2,
		mesh: Mesh.primitive(Plane),
		pos: { x: 0.0, y: 0.0, z: -350.0 },
		scale: { x: 1800.0, y: 1.0, z: 1800.0 },
		material: Material.surface(Ground.material(Assets.pack, Ground.material_default)),
	})

	## Twenty conifers a tile, ten to a side, at steady but uneven spacing,
	## darkening as the sun drops. A tree near the far end of the window grows
	## out of the ground over 24 metres, so none pops into view.
	trees : Assets.Ids, Daylight.Moment, F32 -> List(Vocabulary.Node)
	trees = |ids, moment, walked| List.repeat({}, tree_count).map_with_index(
		|_, i| {
			side = if (i % 2 == 0) -1.0 else 1.0
			{ along, lap } = placed(walked, i.to_f32() * 10.0 + 5.0 * unit_hash(i, 2))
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
	).map(|draw| Draw(draw))

	## Grass tufts on both verges, thickest near the road. The Grass shader
	## bends them in the wind.
	grass : Assets.Ids, F32 -> List(Vocabulary.Node)
	grass = |ids, walked| {
		material = { ..Material.surface(Grass.material(Assets.pack, Grass.material_default)), properties: [DoubleSided(Bool.True), Alpha(Mask(0.3))] }
		List.repeat({}, grass_count).map_with_index(
			|_, i| {
				side = if (i % 2 == 0) -1.0 else 1.0
				{ along, lap } = placed(walked, tile * unit_hash(i, 7))
				copy = i + grass_count * lap
				Draw({
					..Draw.default,
					id: 100000 + copy,
					mesh: shape_of(ids.grasses, i // 2 + lap),
					pos: { x: side * (2.4 + 14.0 * unit_hash(copy, 5) * unit_hash(copy, 6)), y: 0.0, z: -along },
					rot: Quat.from_yaw(6.2831853 * unit_hash(copy, 8)),
					scale: uniform(0.45 + 0.4 * unit_hash(copy, 9)),
					casts_shadow: Bool.False,
					material,
				})
			},
		)
	}

	## Three broadcast towers, from scripts/tower/make_towers.roc: a guyed
	## mast beside the road, a self-supporting tower farther on to the left,
	## and a taller mast far ahead toward the sunset. Each is one Draw; its
	## aviation lamps are its mesh's fourth material, which glows hot enough
	## to bloom for 0.6 seconds in every 1.6, each tower at its own phase.
	## The near mast's top lamp lights the mast around it. No tower casts a
	## shadow: the lattice is finer than the shadow map, and would only
	## flicker.
	towers : Assets.Ids, Daylight.Moment, F32 -> List(Vocabulary.Node)
	towers = |ids, moment, seconds| {
		standing = [
			{ mesh: ids.mast, asset: Assets.mast_name, pos: { x: 38.0, y: 0.0, z: -150.0 }, yaw: 0.0, size: 1.0, phase: 0.0 },
			{ mesh: ids.tower, asset: Assets.tower_name, pos: { x: -55.0, y: 0.0, z: -330.0 }, yaw: 0.4, size: 1.0, phase: 0.5 },
			{ mesh: ids.mast, asset: Assets.mast_name, pos: { x: 150.0, y: 0.0, z: -620.0 }, yaw: 0.9, size: 1.3, phase: 1.1 },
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
					slot_materials: [{ slot: { mesh: { pack: Assets.pack, asset: one.asset }, source_material: lamp_material }, material: { ..Material.default, properties: [Emission(lamps)] } }],
				})
			},
		)
		top = { x: 38.0, y: mast_top, z: -150.0 }
		glow_light = if (lit(seconds)) [Light(Light.point(top, { r: 6.0, g: 0.3, b: 0.15 }, 14.0))] else []
		List.join([draws, glow_light])
	}
}

## The length of road after which the trees and grass repeat, and how far
## behind the walker an item stays before it moves to the next copy ahead.
tile : F32
tile = 200.0

behind : F32
behind = 8.0

## Where an item whose place in its tile is `offset` metres stands, as
## metres down the road, and which copy of the tile it is in.
placed : F32, F32 -> { along : F32, lap : U64 }
placed = |walked, offset| {
	lap = 0.0 - (offset + behind - walked).div_floor_by(tile)
	{ along: offset + lap * tile, lap: (lap + 1.0).to_u64_wrap() }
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

tree_count : U64
tree_count = 20

grass_count : U64
grass_count = 1400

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

expect Roadside.trees(Assets.unloaded, Daylight.moment_at(0.0), 0.0).len() == 20

# An item stays put until it is `behind` metres behind the walker, then
# stands a tile further on, in the next lap.
expect placed(0.0, 30.0) == { along: 30.0, lap: 1 } and placed(37.0, 30.0) == { along: 30.0, lap: 1 }
expect placed(39.0, 30.0) == { along: 230.0, lap: 2 }
expect placed(0.0, 2.0).along == 2.0

expect List.repeat({}, 50).map_with_index(|_, i| unit_hash(i, 3)).all(|u| u >= 0.0 and u < 1.0)

# Neighbouring items land far apart: the hashes of 200 items fill 0 to 1.
expect {
	hashes = List.repeat({}, 200).map_with_index(|_, i| unit_hash(i, 5))
	hashes.any(|u| u < 0.05) and hashes.any(|u| u > 0.95) and hashes.any(|u| u > 0.45 and u < 0.55)
}
