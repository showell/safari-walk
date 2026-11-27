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
## read like a tyre: a hard ring of one colour. So the lip is a row of soft
## clumps of fur, each its own size and shade, rolled over a little and
## catching the light along their tops, with a darker crease under the roll
## and a few wisps of fur standing up from its edge, and the opening behind
## it shades from warm brown to dark, so no edge is hard.
PouchArt := [].{

	## The pouch's draws in the kangaroo's own frame. `on_torso(a, out,
	## across)` is a place on her torso, `a` up its line from the hips; `along`
	## is that line, `front` the way out of her belly; `fur` is her pale
	## belly fur, `skin` the pouch's skin and `shadow` its dark inside, each
	## lit as she is; `material` the fur's.
	draws : { on_torso : F32, F32, F32 -> Vocabulary.Vec3, along : Vocabulary.Vec3, front : Vocabulary.Vec3, fur : Vocabulary.Rgb, skin : Vocabulary.Rgb, shadow : Vocabulary.Rgb, material : Material.Override } -> List(Vocabulary.Draw)
	draws = |{ on_torso, along, front, fur, skin, shadow, material }| {
		lip = lip_places.map_with_index(
			|across, i| {
				shade = 0.94 + 0.08 * ((i * 5) % 3).to_f32() / 2.0
				size = 1.0 + 0.12 * ((i * 3) % 4).to_f32() / 3.0 - 0.06
				{ ..blob(244 + i.to_u64(), lip_at(on_torso, across), along, { x: 0.05 * size, y: 0.042 * size, z: 0.062 * size }), tint: shaded(fur, shade) }
			},
		)
		wisp_axis = Vec3.add(along, Vec3.scale(front, 0.8))
		wisps = [-0.8, -0.4, 0.05, 0.45, 0.8].map_with_index(
			|across, i| {
				at = Vec3.add(lip_at(on_torso, across), Vec3.add(Vec3.scale(along, 0.024), Vec3.scale(front, 0.008)))
				{ ..blob(251 + i.to_u64(), at, wisp_axis, { x: 0.009, y: 0.03, z: 0.008 }), tint: shaded(fur, 1.12) }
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
			wisps,
		])
			.map(|draw| { ..draw, material })
	}

	## Every pouch draw's id, which a buck leaves out.
	ids : List(U64)
	ids = List.join([[232, 233, 234, 235], List.repeat({}, 12).map_with_index(|_, i| 244 + i.to_u64())])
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
	z = 0.115 * across
	round = (F32.max(0.0, 1.0 - (z / 0.14) * (z / 0.14))).sqrt()
	on_torso(bulge_at + 0.1 - 0.035 * across * across, 0.17 + 0.07 * round, z)
}

shaded : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
shaded = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

## A sphere whose long axis (its y) lies along `axis`.
blob : U64, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3 -> Vocabulary.Draw
blob = |id, centre, axis, size| { ..Draw.default, id, mesh: Mesh.primitive(Sphere), pos: centre, rot: Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(axis)), scale: size }

expect PouchArt.ids.len() == 16

expect {
	at = |a, f, z| { x: f, y: a, z }
	pouch = PouchArt.draws({ on_torso: at, along: { x: 0.0, y: 1.0, z: 0.0 }, front: { x: 1.0, y: 0.0, z: 0.0 }, fur: { r: 1.0, g: 1.0, b: 1.0 }, skin: { r: 1.0, g: 1.0, b: 1.0 }, shadow: { r: 0.0, g: 0.0, b: 0.0 }, material: Material.default })
	pouch.len() == PouchArt.ids.len() and pouch.all(|d| PouchArt.ids.contains(d.id))
}
