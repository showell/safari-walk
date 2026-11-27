import BeerGlassArt
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Vocabulary

## How the walker's right hand looks as it takes a glass: the palm against
## the glass's right side, the four fingers curling round its far side and
## the thumb across its near side, the wrist with its leather watch strap,
## and the forearm running back toward the elbow into a khaki sleeve with a
## rolled cuff. It is drawn only; Drink.roc says where the hand is and how
## far it has closed.
##
## The hand is built in the glass's frame (BeerGlassArt): +y up the glass,
## +z away from the walker and +x to his left, so the palm, on his right,
## lies toward -x. Its parts are Rocco's spheres and cylinders, skin-toned
## and matte, and none casts a shadow: so near the eye, a shadow would only
## blot the counter.
WalkerHandArt := [].{

	## The hand on a glass: `hold` the place on the glass's axis where the
	## hand closes on it, `turn` the glass's frame, `close` how far the
	## fingers have closed (0 open, reaching, to 1 wrapped round the glass),
	## and `elbow`, in the room, where the forearm runs back to. Ids run
	## from `first_id`.
	draws : { hold : Vocabulary.Vec3, turn : Quat.Quat, close : F32, elbow : Vocabulary.Vec3, first_id : U64 } -> List(Vocabulary.Draw)
	draws = |{ hold, turn, close, elbow, first_id }| {
		shut = F32.max(0.0, F32.min(1.0, close))
		in_room = |p| Vec3.add(hold, Quat.rotate(p, turn))
		hand = List.join([palm(shut), fingers(shut), thumb(shut)]).map(|draw| { ..draw, pos: in_room(draw.pos), rot: Quat.mul(turn, draw.rot) })
		wrist = in_room(around(palm_angle, -0.072, palm_out(shut) + 0.014))
		List.join([hand, forearm(wrist, elbow)]).map_with_index(|draw, i| { ..draw, id: first_id + i.to_u64(), casts_shadow: Bool.False })
	}

}

## Where round the glass the middle of the palm lies: a little toward the
## walker from the glass's right side.
palm_angle : F32
palm_angle = -0.35

## How far out from the glass's axis the palm's middle lies: on the glass
## once closed, a little off it while the hand is open.
palm_out : F32 -> F32
palm_out = |close| BeerGlassArt.radius + 0.016 + 0.02 * (1.0 - close)

## The palm and the back of the hand over it.
palm : F32 -> List(Vocabulary.Draw)
palm = |close| {
	out = palm_out(close)
	facing = Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, outward(palm_angle))
	[
		skin_part(Sphere, around(palm_angle, -0.004, out), facing, { x: 0.032, y: 0.09, z: 0.08 }),
		# The back of the hand, broad and a little domed, its knuckles toward
		# the glass's far side.
		skin_part(Sphere, around(palm_angle + 0.2, -0.002, out + 0.012), facing, { x: 0.03, y: 0.082, z: 0.084 }),
		# The heel of the hand, down toward the wrist.
		skin_part(Sphere, around(palm_angle - 0.1, -0.046, out + 0.006), facing, { x: 0.034, y: 0.05, z: 0.062 }),
	]
}

## The four fingers, the index at the top, each three joints curling round
## the glass's far side from the knuckles at the palm's far edge; open, they
## reach out straight and a little apart.
fingers : F32 -> List(Vocabulary.Draw)
fingers = |close|
	List.join(
		[
			{ up: 0.03, long: 0.092, thick: 0.0155 },
			{ up: 0.01, long: 0.1, thick: 0.0165 },
			{ up: -0.01, long: 0.094, thick: 0.0155 },
			{ up: -0.029, long: 0.076, thick: 0.014 },
		].map(|finger| finger_draws(finger, close)),
	)

finger_draws : { up : F32, long : F32, thick : F32 }, F32 -> List(Vocabulary.Draw)
finger_draws = |{ up, long, thick }, close| {
	wrap = BeerGlassArt.radius + thick / 2.0 + 0.001
	start = 0.45
	joint = |share| {
		along = long * share
		curled = around(start + along / wrap, up, wrap)
		base = around(start, up, wrap + 0.012)
		straight = Vec3.add(base, Vec3.add(Vec3.scale(tangent(start), along), Vec3.scale(outward(start), 0.3 * along)))
		Vec3.lerp(straight, curled, close)
	}
	knuckle = joint(0.0)
	middle = joint(0.45)
	last = joint(0.75)
	tip = joint(1.0)
	[
		skin_part(Sphere, knuckle, Quat.identity, { x: 1.15 * thick, y: 1.15 * thick, z: 1.15 * thick }),
		bone(knuckle, middle, thick),
		bone(middle, last, 0.95 * thick),
		bone(last, tip, 0.88 * thick),
	]
}

## The thumb, from the base of the palm across the glass's near side and up
## a little, its nail showing.
thumb : F32 -> List(Vocabulary.Draw)
thumb = |close| {
	off = 0.024 * (1.0 - close)
	base = around(-0.8, -0.03, BeerGlassArt.radius + 0.024 + off)
	bend = around(-1.2, -0.013, BeerGlassArt.radius + 0.012 + off)
	tip = around(-1.62, 0.007, BeerGlassArt.radius + 0.011 + off)
	nail_at = around(-1.58, 0.007, BeerGlassArt.radius + 0.021 + off)
	[
		bone(around(palm_angle - 0.3, -0.04, palm_out(close) + 0.004), base, 0.03),
		bone(base, bend, 0.023),
		bone(bend, tip, 0.021),
		{ ..skin_part(Sphere, nail_at, Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, outward(-1.58)), { x: 0.005, y: 0.014, z: 0.013 }), tint: nail },
	]
}

## The forearm from the `wrist` back toward the `elbow`: bare skin past
## the watch strap, then the khaki sleeve and its rolled cuff.
forearm : Vocabulary.Vec3, Vocabulary.Vec3 -> List(Vocabulary.Draw)
forearm = |wrist, elbow| {
	back = Vec3.normalize(Vec3.sub(elbow, wrist))
	at = |d| Vec3.add(wrist, Vec3.scale(back, d))
	[
		rod(wrist, at(0.07), 0.056, skin, skin_material),
		rod(at(0.012), at(0.03), 0.061, strap, strap_material),
		rod(at(0.06), at(0.095), 0.086, cuff, cloth),
		rod(at(0.09), elbow, 0.084, sleeve, cloth),
	]
}

## A point round the glass at `angle` (0 on the walker's right, a quarter
## turn on its far side, minus a quarter turn on its near side), `up` from
## the hand's middle and `out` from the glass's axis.
around : F32, F32, F32 -> Vocabulary.Vec3
around = |angle, up, out| { x: 0.0 - out * angle.cos(), y: up, z: out * angle.sin() }

## The way out from the glass's axis at `angle`, and the way round it,
## toward its far side.
outward : F32 -> Vocabulary.Vec3
outward = |angle| { x: 0.0 - angle.cos(), y: 0.0, z: angle.sin() }

tangent : F32 -> Vocabulary.Vec3
tangent = |angle| { x: angle.sin(), y: 0.0, z: angle.cos() }

## A finger's or the thumb's bone from `a` to `b`, `thick` across, rounded
## at its ends so the joints meet smoothly.
bone : Vocabulary.Vec3, Vocabulary.Vec3, F32 -> Vocabulary.Draw
bone = |a, b, thick| {
	span = Vec3.sub(b, a)
	skin_part(Sphere, Vec3.scale(Vec3.add(a, b), 0.5), Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)), { x: thick, y: Vec3.length(span) + 0.7 * thick, z: thick })
}

rod : Vocabulary.Vec3, Vocabulary.Vec3, F32, Vocabulary.Rgb, Material.Override -> Vocabulary.Draw
rod = |a, b, width, tint, material| {
	span = Vec3.sub(b, a)
	{
		..Draw.default,
		mesh: Mesh.primitive(Cylinder),
		pos: Vec3.scale(Vec3.add(a, b), 0.5),
		rot: Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)),
		scale: { x: width, y: Vec3.length(span), z: width },
		tint,
		material,
	}
}

skin_part : Mesh.Primitive, Vocabulary.Vec3, Quat.Quat, Vocabulary.Vec3 -> Vocabulary.Draw
skin_part = |shape, pos, rot, scale| { ..Draw.default, mesh: Mesh.primitive(shape), pos, rot, scale, tint: skin, material: skin_material }

## A sun-browned hand, its nails a little paler, and the safari shirt's
## khaki sleeve, its rolled cuff faded paler, and a brown leather strap.
skin : Vocabulary.Rgb
skin = { r: 0.7, g: 0.47, b: 0.34 }

nail : Vocabulary.Rgb
nail = { r: 0.8, g: 0.62, b: 0.54 }

sleeve : Vocabulary.Rgb
sleeve = { r: 0.4, g: 0.34, b: 0.2 }

cuff : Vocabulary.Rgb
cuff = { r: 0.5, g: 0.43, b: 0.27 }

strap : Vocabulary.Rgb
strap = { r: 0.17, g: 0.09, b: 0.045 }

skin_material : Material.Override
skin_material = { ..Material.default, properties: [Roughness(0.6)] }

cloth : Material.Override
cloth = { ..Material.default, properties: [Roughness(0.9)] }

strap_material : Material.Override
strap_material = { ..Material.default, properties: [Roughness(0.5)] }

# Closed, every finger's tip lies on the glass's far half, just off it, so
# the fingers wrap the glass without sinking into it.
expect {
	tips = [0.092, 0.1, 0.094, 0.076].map(
		|long| {
			wrap = BeerGlassArt.radius + 0.01 + 0.001
			around(0.45 + long / wrap, 0.0, wrap)
		},
	)
	tips.all(|tip| tip.z > -0.02 and ((tip.x * tip.x + tip.z * tip.z).sqrt() - BeerGlassArt.radius) > 0.005)
}

# A hand is its three palm parts, four fingers of four, the thumb's four and
# the forearm's four.
expect {
	hand = WalkerHandArt.draws({ hold: { x: 0.0, y: 1.0, z: 0.0 }, turn: Quat.identity, close: 1.0, elbow: { x: -0.3, y: 0.6, z: -0.2 }, first_id: 0 })
	hand.len() == 27 and hand.all(|d| !d.casts_shadow)
}
