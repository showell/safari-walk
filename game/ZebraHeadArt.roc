import Room
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## How the upright zebra's head looks (Patron.roc's patrons), in its own
## frame: the top of the neck at the origin, +y up, +z where it looks.
##
## A zebra's head is a horse's: a broad, flat brow between the eyes, round
## cheeks over the jaw at the back, and a long face that narrows down the
## nasal bone to a dark, soft muzzle, its nostrils set on the front and a
## lower lip under them, all hanging nose-down from the poll. Its ears are
## tall, rounded and pointed, pale inside, with a dark band at the root and
## dark tips; its mane stands up short and stiff, striped light and dark,
## from between the ears down the back of the neck. The stripes follow the
## head: narrow bands across the face that close up toward the muzzle,
## wider ones over the brow, and bands curving down and back over the
## cheeks to the jaw. Each band is a thin dark ring a touch wider than the
## ellipsoid it rings, so it needs no texture.
ZebraHeadArt := [].{

	## The head, bare (Patron.roc puts on the hat and the cigar).
	head : List(Vocabulary.Draw)
	head = List.join([
		[
			fur(oval(brow_at, face_axis, brow, ZebraHeadArt.coat)),
			fur(oval(cheeks_at, cheek_axis, cheeks, ZebraHeadArt.coat)),
			fur(oval(face_at, face_axis, face, ZebraHeadArt.coat)),
			fur(oval(muzzle_at, face_axis, muzzle, muzzle_dark)),
			small(fur(oval(on_muzzle(0.015, -0.055, 0.0), face_axis, { x: 0.09, y: 0.08, z: 0.06 }, muzzle_dark))),
			nostril(1.0),
			nostril(-1.0),
			eye(1.0),
			eye(-1.0),
		],
		ZebraHeadArt.bands(face_at, face_axis, face, face_stripes),
		ZebraHeadArt.bands(brow_at, face_axis, brow, [-0.5, -0.12]),
		ZebraHeadArt.bands(cheeks_at, cheek_axis, cheeks, [-0.3, 0.25]),
		ear(1.0),
		ear(-1.0),
		ZebraHeadArt.mane({ from: { x: 0.0, y: 0.2, z: -0.05 }, to: { x: 0.0, y: 0.1, z: -0.13 } }),
	])

	## The mouth, which the cigar sits in the corner of, in the head's frame.
	mouth : Vocabulary.Vec3
	mouth = on_muzzle(0.03, -0.06, 0.0)

	## The short, stiff mane from `from` to `to`, along the poll or the back
	## of the neck: tufts standing up across it, light and dark in turn, with
	## a dark edge.
	mane : { from : Vocabulary.Vec3, to : Vocabulary.Vec3 } -> List(Vocabulary.Draw)
	mane = |{ from, to }| {
		along = Vec3.sub(to, from)
		tufts = 5
		each = Vec3.length(along) / tufts.to_f32()
		turn = Quat.between(up, Vec3.normalize(along))
		List.repeat({}, tufts).map_with_index(
			|_, i| {
				at = Vec3.add(from, Vec3.scale(along, (i.to_f32() + 0.5) / tufts.to_f32()))
				colour = if (i % 2 == 0) ZebraHeadArt.stripe else mane_light
				small(fur(Room.piece(Cube, at, { x: 0.034, y: each * 1.02, z: 0.075 }, turn, colour)))
			},
		)
	}

	## Dark stripes round an ellipsoid (as `oval` lays it), each a thin ring a
	## touch wider than the ellipsoid where it rings it, at `ts` along its long
	## axis (-1 one end, 1 the other).
	bands : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3, List(F32) -> List(Vocabulary.Draw)
	bands = |centre, axis, size, ts| {
		rot = Quat.between(up, Vec3.normalize(axis))
		ts.map(
			|t| {
				round = 1.025 * F32.max(0.0, 1.0 - t * t).sqrt()
				width = 0.011 + 0.008 * size.x / 0.2
				small(fur(Room.piece(Cylinder, Vec3.add(centre, Quat.rotate({ x: 0.0, y: t * size.y / 2.0, z: 0.0 }, rot)), { x: size.x * round, y: width, z: size.z * round }, rot, ZebraHeadArt.stripe)))
			},
		)
	}

	coat : Vocabulary.Rgb
	coat = { r: 0.8, g: 0.79, b: 0.76 }

	stripe : Vocabulary.Rgb
	stripe = { r: 0.035, g: 0.033, b: 0.03 }
}

## The way the face runs, from the brow down to the muzzle, nose-down, and
## the cheeks' tilt.
face_axis : Vocabulary.Vec3
face_axis = Vec3.normalize({ x: 0.0, y: -1.0, z: 1.05 })

cheek_axis : Vocabulary.Vec3
cheek_axis = Vec3.normalize({ x: 0.0, y: -1.0, z: 0.35 })

## The face's front, square to its run: the nasal ridge looks this way.
face_front : Vocabulary.Vec3
face_front = Vec3.normalize({ x: 0.0, y: 1.05, z: 1.0 })

## Each part's middle and size (its y along its axis): the broad brow, the
## round cheeks behind and under it, the long face narrowing down, and the
## soft muzzle at its end.
brow_at : Vocabulary.Vec3
brow_at = { x: 0.0, y: 0.06, z: 0.03 }

brow : Vocabulary.Vec3
brow = { x: 0.2, y: 0.25, z: 0.16 }

cheeks_at : Vocabulary.Vec3
cheeks_at = { x: 0.0, y: -0.045, z: 0.0 }

cheeks : Vocabulary.Vec3
cheeks = { x: 0.175, y: 0.2, z: 0.165 }

face_at : Vocabulary.Vec3
face_at = { x: 0.0, y: -0.08, z: 0.15 }

face : Vocabulary.Vec3
face = { x: 0.145, y: 0.34, z: 0.125 }

muzzle_at : Vocabulary.Vec3
muzzle_at = { x: 0.0, y: -0.205, z: 0.265 }

muzzle : Vocabulary.Vec3
muzzle = { x: 0.13, y: 0.15, z: 0.135 }

## Where the face's bands lie along it, from the brow (-1) to the muzzle
## (1): closer together toward the nose, as a zebra's are.
face_stripes : List(F32)
face_stripes = [-0.62, -0.4, -0.18, 0.03, 0.22, 0.4, 0.56]

## A place on the muzzle: `down` along the face from its middle, `front`
## out of its front, `side` to its left.
on_muzzle : F32, F32, F32 -> Vocabulary.Vec3
on_muzzle = |down, front, side| Vec3.add(Vec3.add(Vec3.add(muzzle_at, Vec3.scale(face_axis, down)), Vec3.scale(face_front, front)), { x: side, y: 0.0, z: 0.0 })

## A nostril, `s` 1 the left and -1 the right: a dark slit on the muzzle's
## front corner.
nostril : F32 -> Vocabulary.Draw
nostril = |s| small(fur(oval(on_muzzle(0.055, 0.035, s * 0.038), Vec3.normalize({ x: s * 0.5, y: -0.6, z: 1.0 }), { x: 0.026, y: 0.05, z: 0.022 }, nostril_dark)))

## An eye on the side of the brow, dark and softly glossy.
eye : F32 -> Vocabulary.Draw
eye = |s| { ..small(Room.piece(Sphere, { x: s * 0.093, y: 0.075, z: 0.07 }, { x: 0.05, y: 0.046, z: 0.05 }, Quat.identity, eye_dark)), material: eye_material }

## An ear, `s` 1 the left and -1 the right: tall, rounded and pointed,
## leaning out, its pale inside to the front, a dark band at its root and a
## dark tip.
ear : F32 -> List(Vocabulary.Draw)
ear = |s| {
	root = { x: s * 0.07, y: 0.17, z: -0.035 }
	axis = Vec3.normalize({ x: s * 0.32, y: 1.0, z: -0.18 })
	up_ear = |d| Vec3.add(root, Vec3.scale(axis, d))
	[
		fur(oval(up_ear(0.1), axis, { x: 0.085, y: 0.22, z: 0.045 }, ZebraHeadArt.coat)),
		small(fur(oval(Vec3.add(up_ear(0.1), { x: 0.0, y: 0.0, z: 0.013 }), axis, { x: 0.058, y: 0.16, z: 0.022 }, inner_ear))),
		small(fur(oval(up_ear(0.185), axis, { x: 0.052, y: 0.07, z: 0.047 }, ZebraHeadArt.stripe))),
		small(fur(oval(up_ear(0.025), axis, { x: 0.09, y: 0.035, z: 0.05 }, ZebraHeadArt.stripe))),
	]
}

## An ellipsoid whose long axis (its y) lies along `axis`.
oval : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb -> Vocabulary.Draw
oval = |centre, axis, size, colour| Room.piece(Sphere, centre, size, Quat.between(up, Vec3.normalize(axis)), colour)

up : Vocabulary.Vec3
up = { x: 0.0, y: 1.0, z: 0.0 }

## The stripes, the nostrils, the eyes and the ears' insides cast no
## shadow: too small to be worth their triangles.
small : Vocabulary.Draw -> Vocabulary.Draw
small = Room.no_shadow

## Fur takes the light softly; the eyes a soft gloss, never a mirror's glint.
fur : Vocabulary.Draw -> Vocabulary.Draw
fur = |draw| { ..draw, material: { ..Material.default, properties: [Roughness(0.85)] } }

eye_material : Material.Override
eye_material = { ..Material.default, properties: [Roughness(0.3)] }

muzzle_dark : Vocabulary.Rgb
muzzle_dark = { r: 0.085, g: 0.075, b: 0.07 }

nostril_dark : Vocabulary.Rgb
nostril_dark = { r: 0.015, g: 0.013, b: 0.012 }

eye_dark : Vocabulary.Rgb
eye_dark = { r: 0.03, g: 0.02, b: 0.015 }

inner_ear : Vocabulary.Rgb
inner_ear = { r: 0.88, g: 0.86, b: 0.8 }

mane_light : Vocabulary.Rgb
mane_light = { r: 0.72, g: 0.7, b: 0.66 }

# The face runs nose-down from the brow, longer than the brow is wide, and
# narrows toward the muzzle; the mouth is at the muzzle's end, below the
# eyes and well in front of them.
expect {
	tip = Vec3.add(muzzle_at, Vec3.scale(face_axis, muzzle.y / 2.0))
	long = Vec3.length(Vec3.sub(tip, brow_at)) > 2.0 * brow.x
	narrows = face.x < brow.x and muzzle.x < face.x
	mouth_low = ZebraHeadArt.mouth.y < 0.075 - 0.25 and ZebraHeadArt.mouth.z > 0.07 + 0.15
	long and narrows and mouth_low
}

# The face's bands close up toward the muzzle: each gap is no wider than
# the one above it.
expect {
	gaps = face_stripes.drop_first(1).map_with_index(|t, i| t - (face_stripes.get(i) ?? t))
	gaps.drop_first(1).map_with_index(|g, i| g <= (gaps.get(i) ?? g) + 0.0001).all(|ok| ok)
}

# The bare head is about three dozen primitives.
expect ZebraHeadArt.head.len() > 30 and ZebraHeadArt.head.len() < 40
