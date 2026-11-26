import Room
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## The Roost's animal patrons. Outside, on the road, the animals are
## animals; inside, among the human crowd, they stand on two legs and live
## as the patrons do, in waistcoats and hats, a mug at the bar, a cigar, a
## book on the fight. The barkeep and the boxers are Kangaroo.roc's; this is
## the upright zebra, the hall's drinker at the bar and the back room's
## bookie.
##
## It is built from Rocco's primitives, as the kangaroo is, in its own frame
## (y up, +z its front, its feet at the origin): a hind leg each side, in
## trousers to the shin, then a striped cannon and a black hoof; a shirt and
## a waistcoat with brass buttons and a watch chain, and a cravat; arms in
## shirt sleeves rolled to the elbow, striped forearms and hooves for
## hands; a long neck banded with stripes and a dark mane; and the head, a
## skull, a long muzzle tipped down to a dark nose, bands across both, dark
## eyes, tall ears with dark tips, and maybe a bowler hat the ears come up
## through and a cigar in the corner of the mouth. The stripes are thin
## dark rings a touch wider than the limb or the ellipsoid they ring, so
## they need no texture.
##
## The head turns to look at `gaze` (in the room), within a comfortable
## turn of the neck, so a figure can watch the walker or glance away.
Patron := [].{

	## An upright zebra: its feet at `at` (on the floor), its body facing
	## `facing`, grown `size` times (1 is about 2 m to its ears' tips), its
	## head turned toward `gaze`. One arm, `reach.side` (1 its left, +x, or -1
	## its right), reaches its hoof by `reach.share` toward `reach.to` (in the
	## room), holding a stick of chalk if `reach.chalk`; the other holds a
	## ledger to its chest or hangs at its side. `waistcoat` is the
	## waistcoat's colour; `hat` a bowler; `cigar` a cigar in the corner of
	## its mouth.
	Zebra : {
		at : Vocabulary.Vec3,
		facing : Vocabulary.Vec3,
		size : F32,
		gaze : Vocabulary.Vec3,
		reach : { side : F32, to : Vocabulary.Vec3, share : F32, chalk : Bool },
		other_arm : [Ledger, Hangs],
		waistcoat : Vocabulary.Rgb,
		hat : Bool,
		cigar : Bool,
	}

	## The upright zebra, as `Patron.Zebra` describes it.
	zebra : Patron.Zebra -> List(Vocabulary.Draw)
	zebra = |z| {
		head = Room.placed(neck_top, head_turn(z), zebra_head(z))
		Room.placed(z.at, Room.facing_turn(z.facing), Room.grown(z.size, List.join([legs, torso(z.waistcoat), arms(z), neck, head, tail])))
	}

	## Where the zebra's cigar glows, in the room: its smoke rises from here.
	cigar_tip : Patron.Zebra -> Vocabulary.Vec3
	cigar_tip = |z| in_room(z, in_head(z, cigar_end))

	## The zebra's mouth, in the room, which its puffs leave from, and the
	## way its head faces, level.
	mouth : Patron.Zebra -> { at : Vocabulary.Vec3, toward : Vocabulary.Vec3 }
	mouth = |z| {
		ahead = Quat.rotate(Quat.rotate({ x: 0.0, y: 0.0, z: 1.0 }, head_turn(z)), Room.facing_turn(z.facing))
		{ at: in_room(z, in_head(z, mouth_at)), toward: { ..ahead, y: 0.0 } }
	}
}

## The top of the neck, in the figure's frame: the head turns about it.
neck_top : Vocabulary.Vec3
neck_top = { x: 0.0, y: 1.74, z: 0.05 }

## A point in the head's frame (its origin at the top of the neck), in the
## figure's.
in_head : Patron.Zebra, Vocabulary.Vec3 -> Vocabulary.Vec3
in_head = |z, p| Vec3.add(neck_top, Quat.rotate(p, head_turn(z)))

## A point in the figure's frame, in the room.
in_room : Patron.Zebra, Vocabulary.Vec3 -> Vocabulary.Vec3
in_room = |z, p| Vec3.add(z.at, Quat.rotate(Vec3.scale(p, z.size), Room.facing_turn(z.facing)))

## The room's point `p` in the figure's frame, before it is grown.
from_room : Patron.Zebra, Vocabulary.Vec3 -> Vocabulary.Vec3
from_room = |z, p| Vec3.scale(Quat.rotate(Vec3.sub(p, z.at), Quat.conjugate(Room.facing_turn(z.facing))), 1.0 / z.size)

## The head's turn toward `gaze`: a yaw of at most 1.25 radians either way,
## and a tilt of a little up or down (down is positive).
head_turn : Patron.Zebra -> Quat.Quat
head_turn = |z| {
	toward = Vec3.sub(from_room(z, z.gaze), neck_top)
	level = (toward.x * toward.x + toward.z * toward.z).sqrt()
	yaw = clamp(F32.atan2({ x: toward.z, y: toward.x }), -1.25, 1.25)
	pitch = clamp(0.0 - F32.atan2({ x: level, y: toward.y }), -0.35, 0.45)
	Quat.mul(Quat.from_yaw(yaw), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, pitch))
}

## The hind legs, as a patron stands on them: a thigh and a shin in
## trousers, a cuff, the striped cannon below it, and a hoof.
legs : List(Vocabulary.Draw)
legs = List.join(
	[1.0, -1.0].map(
		|s| {
			hip = { x: s * 0.1, y: 0.98, z: 0.0 }
			knee = { x: s * 0.115, y: 0.56, z: 0.06 }
			cuff = { x: s * 0.12, y: 0.3, z: -0.03 }
			fetlock = { x: s * 0.12, y: 0.1, z: 0.02 }
			List.join([
				[
					cloth(Room.rod(Cylinder, hip, knee, 0.2, trousers)),
					cloth(Room.rod(Cylinder, knee, cuff, 0.15, trousers)),
					cloth(Room.rod(Cylinder, Vec3.add(cuff, { x: 0.0, y: 0.02, z: 0.0 }), Vec3.add(cuff, { x: 0.0, y: -0.02, z: 0.0 }), 0.165, trousers)),
					fur(Room.rod(Cylinder, cuff, fetlock, 0.085, coat)),
					horn(Room.piece(Cylinder, { x: s * 0.12, y: 0.05, z: 0.04 }, { x: 0.12, y: 0.1, z: 0.14 }, Quat.identity, hoof)),
				],
				rod_bands(cuff, fetlock, 0.085, [0.3, 0.65]),
			])
		},
	),
)

## The body: the seat of the trousers, the shirt, the waistcoat over it
## (the shirt shows above it, round the collar), a cravat, brass buttons
## down the front, a watch chain, and the shoulders.
torso : Vocabulary.Rgb -> List(Vocabulary.Draw)
torso = |waistcoat| {
	vest = { x: 0.452, y: 0.56, z: 0.322 }
	vest_at = { x: 0.0, y: 1.22, z: 0.006 }
	# How far forward the waistcoat's front is at height `y`.
	front = |y| {
		t = (y - vest_at.y) / (vest.y / 2.0)
		vest_at.z + vest.z / 2.0 * F32.max(0.0, 1.0 - t * t).sqrt()
	}
	buttons = [1.08, 1.16, 1.24, 1.32].map(|y| small(brass(Room.piece(Cylinder, { x: 0.0, y, z: front(y) }, { x: 0.028, y: 0.012, z: 0.028 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 1.5707964), gold))))
	[
		cloth(Room.piece(Sphere, { x: 0.0, y: 0.98, z: -0.01 }, { x: 0.4, y: 0.28, z: 0.28 }, Quat.identity, trousers)),
		cloth(Room.piece(Sphere, { x: 0.0, y: 1.24, z: 0.0 }, { x: 0.42, y: 0.58, z: 0.3 }, Quat.identity, shirt)),
		cloth(Room.piece(Sphere, vest_at, vest, Quat.identity, waistcoat)),
		small(cloth(Room.piece(Sphere, { x: 0.0, y: 1.45, z: 0.115 }, { x: 0.11, y: 0.06, z: 0.04 }, Quat.identity, cravat))),
		small(cloth(Room.piece(Sphere, { x: 0.2, y: 1.42, z: -0.01 }, { x: 0.15, y: 0.15, z: 0.15 }, Quat.identity, shirt))),
		small(cloth(Room.piece(Sphere, { x: -0.2, y: 1.42, z: -0.01 }, { x: 0.15, y: 0.15, z: 0.15 }, Quat.identity, shirt))),
		small(brass(Room.rod(Cylinder, { x: 0.0, y: 1.15, z: front(1.15) }, { x: 0.12, y: 1.1, z: front(1.1) - 0.02 }, 0.012, gold))),
	].concat(buttons)
}

## The arms: a sleeve to the elbow, rolled there, a striped forearm and a
## hoof for a hand. One reaches (`reach`), the other holds a ledger to the
## chest or hangs.
arms : Patron.Zebra -> List(Vocabulary.Draw)
arms = |z| {
	shoulder = |s| { x: s * 0.21, y: 1.42, z: -0.01 }
	r = z.reach
	s = r.side
	# The hoof reaches the place in the figure's frame, held within the
	# arm's length of the shoulder, the chalk's tip on it.
	wanted = from_room(z, r.to)
	from_shoulder = Vec3.sub(wanted, shoulder(s))
	along = Vec3.normalize(from_shoulder)
	reach_to = Vec3.add(shoulder(s), Vec3.scale(along, F32.min(arm_length, Vec3.length(from_shoulder) - 0.13)))
	rest_elbow = { x: s * 0.26, y: 1.14, z: -0.01 }
	rest_wrist = { x: s * 0.25, y: 0.95, z: 0.12 }
	wrist = Vec3.lerp(rest_wrist, reach_to, r.share)
	elbow = Vec3.lerp(rest_elbow, Vec3.add(Vec3.scale(Vec3.add(shoulder(s), wrist), 0.5), { x: s * 0.08, y: -0.1, z: -0.04 }), r.share)
	reaching = arm(shoulder(s), elbow, wrist, r.chalk)
	other = 0.0 - s
	held = match z.other_arm {
		Ledger => {
			ledger_rot = Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, -0.3)
			List.join([
				arm(shoulder(other), { x: other * 0.27, y: 1.14, z: 0.03 }, { x: other * 0.13, y: 1.1, z: 0.21 }, Bool.False),
				[cloth(Room.piece(Cube, { x: other * 0.03, y: 1.18, z: 0.2 }, { x: 0.2, y: 0.27, z: 0.04 }, ledger_rot, ledger))],
			])
		}

		Hangs => arm(shoulder(other), { x: other * 0.26, y: 1.15, z: -0.03 }, { x: other * 0.28, y: 0.88, z: 0.04 }, Bool.False)
	}
	List.join([reaching, held])
}

## How far a hoof reaches from the shoulder.
arm_length : F32
arm_length = 0.56

## One arm: the sleeve, its rolled cuff at the elbow, the forearm with two
## stripes, the hoof, and a stick of chalk in it if `chalk`.
arm : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3, Bool -> List(Vocabulary.Draw)
arm = |shoulder, elbow, wrist, chalk| {
	down = Vec3.normalize(Vec3.sub(wrist, elbow))
	List.join([
		[
			cloth(Room.rod(Cylinder, shoulder, elbow, 0.11, shirt)),
			cloth(Room.rod(Cylinder, elbow, Vec3.add(elbow, Vec3.scale(down, 0.06)), 0.13, shirt)),
			fur(Room.rod(Cylinder, elbow, wrist, 0.08, coat)),
			small(horn(Room.rod(Cylinder, wrist, Vec3.add(wrist, Vec3.scale(down, 0.085)), 0.085, hoof))),
		],
		rod_bands(elbow, wrist, 0.08, [0.45, 0.78]),
		if (chalk) [small(fur(Room.rod(Cylinder, Vec3.add(wrist, Vec3.scale(down, 0.08)), Vec3.add(wrist, Vec3.scale(down, 0.13)), 0.02, chalk_white)))] else [],
	])
}

## The neck, long and banded, from the shoulders to the head, and the
## short dark mane standing up along its back to the poll.
neck : List(Vocabulary.Draw)
neck = {
	base = { x: 0.0, y: 1.42, z: -0.02 }
	axis = Vec3.sub(neck_top, base)
	size = { x: 0.16, y: Vec3.length(axis) + 0.14, z: 0.2 }
	centre = Vec3.scale(Vec3.add(base, neck_top), 0.5)
	mane_from = { x: 0.0, y: 1.46, z: -0.11 }
	mane_to = { x: 0.0, y: 1.9, z: -0.02 }
	List.join([
		[
			fur(oval(centre, axis, size, coat)),
			small(fur(Room.piece(Cube, Vec3.scale(Vec3.add(mane_from, mane_to), 0.5), { x: 0.035, y: Vec3.length(Vec3.sub(mane_to, mane_from)), z: 0.07 }, Quat.between(up, Vec3.normalize(Vec3.sub(mane_to, mane_from))), stripe))),
		],
		bands(centre, axis, size, [-0.55, -0.2, 0.15, 0.5], 0.035),
	])
}

## The zebra's head in its own frame, the top of the neck at its origin, +z
## where it looks: the skull, the long muzzle tipped 45 degrees down to a
## dark nose, bands across both, the eyes, the ears, and the hat and the
## cigar if it wears and smokes them.
zebra_head : Patron.Zebra -> List(Vocabulary.Draw)
zebra_head = |z| {
	skull_at = { x: 0.0, y: 0.08, z: 0.0 }
	skull = { x: 0.22, y: 0.24, z: 0.26 }
	muzzle_at = { x: 0.0, y: -0.08, z: 0.14 }
	muzzle_axis = { x: 0.0, y: -1.0, z: 1.0 }
	muzzle = { x: 0.16, y: 0.44, z: 0.16 }
	ear = |s| {
		base = { x: s * 0.07, y: 0.18, z: -0.03 }
		axis = Vec3.normalize({ x: s * 0.3, y: 1.0, z: -0.15 })
		[
			fur(oval(Vec3.add(base, Vec3.scale(axis, 0.09)), axis, { x: 0.08, y: 0.23, z: 0.05 }, coat)),
			small(fur(oval(Vec3.add(base, Vec3.scale(axis, 0.17)), axis, { x: 0.052, y: 0.07, z: 0.04 }, stripe))),
		]
	}
	eye = |s| { ..Room.no_shadow(Room.piece(Sphere, { x: s * 0.088, y: 0.11, z: 0.07 }, { x: 0.058, y: 0.052, z: 0.05 }, Quat.identity, eye_dark)), material: eye_material }
	hat_tilt = Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, -0.15)
	List.join([
		[
			fur(Room.piece(Sphere, skull_at, skull, Quat.identity, coat)),
			fur(oval(muzzle_at, muzzle_axis, muzzle, coat)),
			small(horn(oval({ x: 0.0, y: -0.225, z: 0.285 }, muzzle_axis, { x: 0.15, y: 0.1, z: 0.13 }, nose))),
			eye(1.0),
			eye(-1.0),
		],
		bands(muzzle_at, muzzle_axis, muzzle, [-0.3, 0.0, 0.28, 0.52], 0.03),
		bands(skull_at, up, skull, [-0.6, 0.72], 0.026),
		ear(1.0),
		ear(-1.0),
		if (z.hat) [
			cloth(Room.piece(Cylinder, { x: 0.0, y: 0.19, z: -0.005 }, { x: 0.32, y: 0.02, z: 0.34 }, hat_tilt, felt)),
			cloth(Room.piece(Sphere, { x: 0.0, y: 0.205, z: -0.01 }, { x: 0.21, y: 0.21, z: 0.23 }, hat_tilt, felt)),
			cloth(Room.piece(Cylinder, { x: 0.0, y: 0.215, z: -0.01 }, { x: 0.215, y: 0.03, z: 0.235 }, hat_tilt, hat_band)),
		] else [],
		if (z.cigar) [
			small(cloth(Room.rod(Cylinder, cigar_from, cigar_end, 0.03, leaf))),
			Room.lamp_glow(Sphere, cigar_end, { x: 0.032, y: 0.032, z: 0.032 }, Quat.identity, { r: 5.0, g: 1.2, b: 0.2 }),
		] else [],
	])
}

## The cigar, from the corner of the mouth to its glowing tip, and the
## mouth, in the head's frame.
cigar_from : Vocabulary.Vec3
cigar_from = { x: 0.055, y: -0.2, z: 0.22 }

cigar_end : Vocabulary.Vec3
cigar_end = { x: 0.15, y: -0.23, z: 0.33 }

mouth_at : Vocabulary.Vec3
mouth_at = { x: 0.0, y: -0.25, z: 0.28 }

## The tail, out of the back of the trousers, with its dark tuft.
tail : List(Vocabulary.Draw)
tail = [
	fur(Room.rod(Cylinder, { x: 0.0, y: 0.98, z: -0.13 }, { x: 0.0, y: 0.62, z: -0.22 }, 0.04, coat)),
	small(fur(Room.piece(Sphere, { x: 0.0, y: 0.57, z: -0.23 }, { x: 0.07, y: 0.15, z: 0.07 }, Quat.identity, stripe))),
]

## An ellipsoid whose long axis (its y) lies along `axis`.
oval : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb -> Vocabulary.Draw
oval = |centre, axis, size, colour| Room.piece(Sphere, centre, size, Quat.between(up, Vec3.normalize(axis)), colour)

## Dark stripes round an ellipsoid (as `oval` lays it), each a thin ring a
## touch wider than the ellipsoid where it rings it, at `ts` along its long
## axis (-1 one end, 1 the other), `width` wide.
bands : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3, List(F32), F32 -> List(Vocabulary.Draw)
bands = |centre, axis, size, ts, width| {
	rot = Quat.between(up, Vec3.normalize(axis))
	ts.map(
		|t| {
			round = 1.04 * F32.max(0.0, 1.0 - t * t).sqrt()
			small(fur(Room.piece(Cylinder, Vec3.add(centre, Quat.rotate({ x: 0.0, y: t * size.y / 2.0, z: 0.0 }, rot)), { x: size.x * round, y: width, z: size.z * round }, rot, stripe)))
		},
	)
}

## Dark stripes round a limb from `a` to `b`, `width` thick, at `ss` of the
## way along it.
rod_bands : Vocabulary.Vec3, Vocabulary.Vec3, F32, List(F32) -> List(Vocabulary.Draw)
rod_bands = |a, b, width, ss| ss.map(
	|s| {
		at = Vec3.lerp(a, b, s)
		along = Vec3.scale(Vec3.normalize(Vec3.sub(b, a)), 0.014)
		small(fur(Room.rod(Cylinder, Vec3.sub(at, along), Vec3.add(at, along), width * 1.12, stripe)))
	},
)

up : Vocabulary.Vec3
up = { x: 0.0, y: 1.0, z: 0.0 }

## A part too small, or too hidden, to cast a shadow worth its triangles:
## the stripes, buttons, eyes, nose, ear tips, hooves for hands, chalk and
## cigar (the primitive sphere is finely tessellated).
small : Vocabulary.Draw -> Vocabulary.Draw
small = Room.no_shadow

clamp : F32, F32, F32 -> F32
clamp = |v, low, high| F32.max(low, F32.min(high, v))

## Fur and cloth take the light softly; hooves, nose, the hat's band and
## brass a little sheen; the eyes a soft gloss, never a mirror's glint.
fur : Vocabulary.Draw -> Vocabulary.Draw
fur = |draw| { ..draw, material: soft }

cloth : Vocabulary.Draw -> Vocabulary.Draw
cloth = |draw| { ..draw, material: matte }

horn : Vocabulary.Draw -> Vocabulary.Draw
horn = |draw| { ..draw, material: { ..Material.default, properties: [Roughness(0.55)] } }

brass : Vocabulary.Draw -> Vocabulary.Draw
brass = |draw| { ..draw, material: { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] } }

soft : Material.Override
soft = { ..Material.default, properties: [Roughness(0.85)] }

matte : Material.Override
matte = { ..Material.default, properties: [Roughness(0.8)] }

eye_material : Material.Override
eye_material = { ..Material.default, properties: [Roughness(0.3)] }

coat : Vocabulary.Rgb
coat = { r: 0.8, g: 0.79, b: 0.76 }

stripe : Vocabulary.Rgb
stripe = { r: 0.035, g: 0.033, b: 0.03 }

hoof : Vocabulary.Rgb
hoof = { r: 0.05, g: 0.045, b: 0.04 }

nose : Vocabulary.Rgb
nose = { r: 0.07, g: 0.065, b: 0.06 }

eye_dark : Vocabulary.Rgb
eye_dark = { r: 0.03, g: 0.02, b: 0.015 }

shirt : Vocabulary.Rgb
shirt = { r: 0.75, g: 0.72, b: 0.64 }

trousers : Vocabulary.Rgb
trousers = { r: 0.1, g: 0.095, b: 0.1 }

cravat : Vocabulary.Rgb
cravat = { r: 0.09, g: 0.07, b: 0.14 }

gold : Vocabulary.Rgb
gold = { r: 0.75, g: 0.55, b: 0.2 }

felt : Vocabulary.Rgb
felt = { r: 0.045, g: 0.04, b: 0.035 }

hat_band : Vocabulary.Rgb
hat_band = { r: 0.16, g: 0.03, b: 0.03 }

leaf : Vocabulary.Rgb
leaf = { r: 0.25, g: 0.13, b: 0.06 }

ledger : Vocabulary.Rgb
ledger = { r: 0.36, g: 0.22, b: 0.1 }

chalk_white : Vocabulary.Rgb
chalk_white = { r: 0.85, g: 0.85, b: 0.8 }

## A zebra standing at the origin facing +z, looking at a point straight
## ahead at its eyes' height, turns its head not at all.
example : Patron.Zebra
example = {
	at: { x: 0.0, y: 0.0, z: 0.0 },
	facing: { x: 0.0, y: 0.0, z: 1.0 },
	size: 1.0,
	gaze: { x: 0.0, y: 1.74, z: 5.0 },
	reach: { side: 1.0, to: { x: 0.5, y: 1.3, z: 0.4 }, share: 0.0, chalk: Bool.True },
	other_arm: Ledger,
	waistcoat: { r: 0.05, g: 0.22, b: 0.1 },
	hat: Bool.True,
	cigar: Bool.True,
}

expect Vec3.length(Vec3.sub(Patron.mouth(example).at, Vec3.add(neck_top, mouth_at))) < 0.001

# Looking at a point to its left (+x), the head turns that way, never past
# its limit.
expect {
	turned = Patron.mouth({ ..example, gaze: { x: 5.0, y: 1.74, z: 0.0 } }).toward
	turned.x > 0.9 and turned.z > 0.3
}

# Reaching for a place out of reach, the hoof stops at the arm's length
# from the shoulder; the whole zebra is under a hundred primitives.
expect {
	draws = Patron.zebra({ ..example, reach: { side: 1.0, to: { x: 3.0, y: 1.3, z: 0.3 }, share: 1.0, chalk: Bool.True } })
	draws.len() < 100 and draws.all(|draw| draw.pos.x < 0.21 + arm_length + 0.15)
}

# The figure grows about its feet.
expect {
	half = Patron.zebra({ ..example, size: 0.5 })
	half.all(|draw| draw.pos.y < 1.2)
}
