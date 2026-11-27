import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Vocabulary

## How a female kangaroo's pouch looks: a soft bulge of pale fur on her
## lower belly, its upper edge a lip of fur that rolls over into the
## opening, and the opening itself, shadowed brown deepening to dark. It is
## drawn only; Kangaroo.roc says where her body is.
##
## The lip is what reads as a pouch or not. One even band round the bulge
## read like a tyre: a hard ring of one colour. So the lip is a roll of
## soft, overlapping clumps of fur, each a little its own size and shade,
## proud of the bulge, with a darker crease under the roll, and the opening
## behind it shades from warm brown to dark, so no edge is hard.
PouchArt := [].{

	## The pouch's draws in the kangaroo's own frame. `on_torso(a, out,
	## across)` is a place on her torso, `a` up its line from the hips; `along`
	## is that line; `fur` is her pale
	## belly fur, `skin` the pouch's skin and `shadow` its dark inside, each
	## lit as she is; `material` the fur's.
	draws : { on_torso : F32, F32, F32 -> Vocabulary.Vec3, along : Vocabulary.Vec3, fur : Vocabulary.Rgb, skin : Vocabulary.Rgb, shadow : Vocabulary.Rgb, material : Material.Override } -> List(Vocabulary.Draw)
	draws = |{ on_torso, along, fur, skin, shadow, material }| {
		lip = lip_places.map_with_index(
			|across, i| {
				shade = 0.97 + 0.05 * ((i * 5) % 3).to_f32() / 2.0
				size = 0.97 + 0.06 * ((i * 3) % 4).to_f32() / 3.0
				# Each clump lies along the lip, long and low, half again as wide
				# as the gap to the next, so the roll reads as one soft fold.
				{ ..blob(244 + i.to_u64(), lip_at(on_torso, across), along, { x: 0.042 * size, y: 0.03 * size, z: (0.09 - 0.02 * across * across) * size }), tint: shaded(fur, shade) }
			},
		)
		List.join([
			[
				# The bulge.
				{ ..blob(232, on_torso(bulge_at, 0.17, 0.0), along, { x: 0.18, y: 0.26, z: 0.28 }), tint: fur },
				# The crease under the lip's roll: a flatter copy of the bulge in
				# shaded fur, showing only as a thin dark line under the lip.
				{ ..blob(233, on_torso(bulge_at + 0.072, 0.166, 0.0), along, { x: 0.186, y: 0.09, z: 0.266 }), tint: shaded(fur, 0.6) },
				# The opening over the lip: warm brown at its edge, dark within.
				{ ..blob(234, on_torso(bulge_at + 0.122, 0.184, 0.0), along, { x: 0.12, y: 0.058, z: 0.236 }), tint: shaded(skin, 0.5) },
				{ ..blob(235, on_torso(bulge_at + 0.128, 0.193, 0.0), along, { x: 0.1, y: 0.036, z: 0.2 }), tint: shadow },
			],
			lip,
		])
			.map(|draw| { ..draw, material })
	}

	## Every pouch draw's id, which a buck leaves out.
	ids : List(U64)
	ids = List.join([[232, 233, 234, 235], List.repeat({}, lip_places.len()).map_with_index(|_, i| 244 + i.to_u64())])
}

## The bulge's middle, up the torso's line from the hips.
bulge_at : F32
bulge_at = 0.26

## Where along the lip, from one side (-1) to the other (1), each clump of
## fur sits.
lip_places : List(F32)
lip_places = [-1.0, -0.67, -0.33, 0.0, 0.33, 0.67, 1.0]

## A place on the lip, `across` it from -1 to 1: along the bulge's top,
## curving down at the sides as the bulge does, on its surface.
lip_at : (F32, F32, F32 -> Vocabulary.Vec3), F32 -> Vocabulary.Vec3
lip_at = |on_torso, across| {
	z = 0.092 * across
	round = (F32.max(0.0, 1.0 - (z / 0.14) * (z / 0.14))).sqrt()
	on_torso(bulge_at + 0.1 - 0.035 * across * across, 0.17 + 0.07 * round, z)
}

shaded : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
shaded = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

## A sphere whose long axis (its y) lies along `axis`.
blob : U64, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3 -> Vocabulary.Draw
blob = |id, centre, axis, size| { ..Draw.default, id, mesh: Mesh.primitive(Sphere), pos: centre, rot: Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(axis)), scale: size }

expect PouchArt.ids.len() == 11

expect {
	at = |a, f, z| { x: f, y: a, z }
	pouch = PouchArt.draws({ on_torso: at, along: { x: 0.0, y: 1.0, z: 0.0 }, fur: { r: 1.0, g: 1.0, b: 1.0 }, skin: { r: 1.0, g: 1.0, b: 1.0 }, shadow: { r: 0.0, g: 0.0, b: 0.0 }, material: Material.default })
	pouch.len() == PouchArt.ids.len() and pouch.all(|d| PouchArt.ids.contains(d.id))
}
