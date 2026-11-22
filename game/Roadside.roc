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
## conifers, a patch of grass on both verges, and a radio tower whose beacon
## blinks.
Roadside := [].{

	## The ground: one wide plane whose Surface shader paints the dry grass
	## and the dirt road down its middle.
	ground : Vocabulary.Node
	ground = Draw({
		..Draw.default,
		id: 2,
		mesh: Mesh.primitive(Plane),
		pos: { x: 0.0, y: 0.0, z: -150.0 },
		scale: { x: 900.0, y: 1.0, z: 900.0 },
		material: Material.surface(Ground.material(Assets.pack, Ground.material_default)),
	})

	## Twenty conifers, ten to a side, at steady but uneven spacing, darkening
	## as the sun drops.
	trees : Assets.Ids, Daylight.Moment -> List(Vocabulary.Node)
	trees = |ids, moment| List.repeat({}, tree_count).map_with_index(
		|_, i| {
			side = if (i % 2 == 0) -1.0 else 1.0
			spread = unit_hash(i, 1)
			{
				..Draw.default,
				id: 100 + i,
				mesh: shape_of(ids.trees, i),
				pos: { x: side * (6.5 + 9.0 * spread), y: 0.0, z: -8.0 - i.to_f32() * 9.0 - 5.0 * unit_hash(i, 2) },
				rot: Quat.from_yaw(6.2831853 * unit_hash(i, 3)),
				scale: uniform(1.05 + 0.55 * unit_hash(i, 4)),
				tint: Daylight.dusk_tint(moment),
			}
		},
	).map(|draw| Draw(draw))

	## Grass tufts on both verges, thickest near the road. The Grass shader
	## bends them in the wind.
	grass : Assets.Ids -> List(Vocabulary.Node)
	grass = |ids| {
		material = { ..Material.surface(Grass.material(Assets.pack, Grass.material_default)), properties: [DoubleSided(Bool.True), Alpha(Mask(0.3))] }
		List.repeat({}, grass_count).map_with_index(
			|_, i| {
				side = if (i % 2 == 0) -1.0 else 1.0
				Draw({
					..Draw.default,
					id: 1000 + i,
					mesh: shape_of(ids.grasses, i // 2),
					pos: { x: side * (2.4 + 14.0 * unit_hash(i, 5) * unit_hash(i, 6)), y: 0.0, z: 4.0 - 190.0 * unit_hash(i, 7) },
					rot: Quat.from_yaw(6.2831853 * unit_hash(i, 8)),
					scale: uniform(0.45 + 0.4 * unit_hash(i, 9)),
					casts_shadow: Bool.False,
					material,
				})
			},
		)
	}

	## A thin steel mast with cross bars, and a red beacon on top that is on
	## for 0.6 seconds in every 1.6. The beacon glows hot enough to bloom and
	## lights the mast's top.
	tower : F32 -> List(Vocabulary.Node)
	tower = |seconds| {
		base = { x: 26.0, y: 0.0, z: -170.0 }
		steel = { ..Material.default, properties: [Metallic(0.7), Roughness(0.45)] }
		mast = {
			..Draw.default,
			id: 50,
			mesh: Mesh.primitive(Cylinder),
			pos: { ..base, y: tower_height / 2.0 },
			scale: { x: 0.45, y: tower_height, z: 0.45 },
			tint: { r: 0.35, g: 0.34, b: 0.33 },
			material: steel,
		}
		bars = List.repeat({}, 8).map_with_index(
			|_, i| {
				..mast,
				id: 51 + i,
				mesh: Mesh.primitive(Cube),
				pos: { ..base, y: 3.0 + i.to_f32() * 4.6 },
				rot: Quat.from_yaw(if (i % 2 == 0) 0.0 else 1.5707964),
				scale: { x: 2.6 - 0.22 * i.to_f32(), y: 0.12, z: 0.12 },
			},
		)
		lit = seconds - 1.6 * seconds.div_floor_by(1.6) < 0.6
		beacon_at = { ..base, y: tower_height + 0.5 }
		beacon = {
			..Draw.default,
			id: 60,
			mesh: Mesh.primitive(Sphere),
			pos: beacon_at,
			scale: uniform(0.9),
			tint: { r: 0.3, g: 0.02, b: 0.02 },
			glow: if (lit) { r: 60.0, g: 4.0, b: 2.0 } else { r: 0.4, g: 0.02, b: 0.01 },
			casts_shadow: Bool.False,
		}
		glow_light = if (lit) [Light(Light.point(beacon_at, { r: 6.0, g: 0.3, b: 0.15 }, 14.0))] else []
		List.join([[Draw(mast)], bars.map(|bar| Draw(bar)), [Draw(beacon)], glow_light])
	}
}

tree_count : U64
tree_count = 20

grass_count : U64
grass_count = 1400

tower_height : F32
tower_height = 38.0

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

expect Roadside.trees(Assets.unloaded, Daylight.moment_at(0.0)).len() == 20

expect List.repeat({}, 50).map_with_index(|_, i| unit_hash(i, 3)).all(|u| u >= 0.0 and u < 1.0)

# Neighbouring items land far apart: the hashes of 200 items fill 0 to 1.
expect {
	hashes = List.repeat({}, 200).map_with_index(|_, i| unit_hash(i, 5))
	hashes.any(|u| u < 0.05) and hashes.any(|u| u > 0.95) and hashes.any(|u| u > 0.45 and u < 0.55)
}
