import Daylight
import Walk
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Vocabulary

## A kangaroo that bounds across the road ahead, past the duck pond and the
## first zebra, stops halfway to sit up on its tail and look at the walker,
## then bounds off the far side. It is timed by the walk down the road, as
## the zebras are, and every hop is worked out here from the walk's clock,
## so a pause holds it mid-air.
##
## No CC0 kangaroo model could be fetched, so it is built from Rocco's
## primitives, few of them because the primitive sphere is finely
## tessellated: spheres for the heavy belly, the narrow chest, the two
## thighs and the head; cylinders for the segments of the long thick tail
## and the arms; boxes for the feet and shins; narrow upright spheres for
## the tall ears; spheres for the muzzle and its tip, the nose, the chin,
## the eyes, the paws and the pale throat and belly; and she is a female, so
## a pouch on her lower belly: a bulge, the lip of its opening (two short
## cylinders) and the dark crescent inside it.
Kangaroo := [].{

	## Whether a tree at `z` stands clear of the kangaroo's path across.
	clear : F32 -> Bool
	clear = |z| (z - crossing_z).abs() > 3.0

	nodes : { walked : F32, eye : Vocabulary.Vec3, moment : Daylight.Moment } -> List(Vocabulary.Node)
	nodes = |{ walked, eye, moment }| {
		pose = pose_at(Walk.seconds_in(walked))
		draws(pose, eye, Daylight.dusk_tint(moment))
	}

	## The same kangaroo behind the Roost's bar: sitting up on its tail as
	## it does on the road, its feet at `at`, facing `facing`, and serving
	## by `serve` (Roost.serve): turned away to the back bar, its paws
	## closed on a glass, and leaning to reach its paws to `reach_to` on the
	## counter. Its draw ids are 500 to 535.
	barkeep : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, light : Vocabulary.Rgb, serve : Serve, reach_to : Vocabulary.Vec3 } -> List(Vocabulary.Node)
	barkeep = |{ at, facing, light, serve, reach_to }| {
		{ pose, turn } = behind_bar({ at, facing, serve, reach_to })
		placed(parts(pose, light), { root: at, turn, first_id: 300 })
	}

	## A boxer in the back room's ring: the same kangaroo, a buck (no pouch),
	## standing up tall on its tail, its feet at `at`, facing `facing`,
	## `rise` off the canvas as it bounces on its toes; its gloves up before
	## its face by `guard`, a jab thrown with either glove, or a tail kick,
	## rocked back on its tail with both feet thrust out. `coat` tints its fur
	## (`Kangaroo.grey_coat` for an eastern grey), and `gloves` and `trunks`
	## are its corner's colours.
	boxer : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, rise : F32, guard : F32, jab_left : F32, jab_right : F32, tail_kick : F32, coat : Vocabulary.Rgb, gloves : Vocabulary.Rgb, trunks : Vocabulary.Rgb } -> List(Vocabulary.Draw)
	boxer = |{ at, facing, rise, guard, jab_left, jab_right, tail_kick, coat, gloves, trunks }| {
		pose = { ..at_rest, upright: 1.0, look: 1.0, guard, jab_left, jab_right, tail_kick }
		{ along, hip, .. } = torso(pose)
		glove = |id, side| { ..turned(id, Sphere, (arm(pose, side)).paw, Quat.identity, { x: 0.13, y: 0.11, z: 0.11 }), tint: gloves, material: glove_material }
		kit = [
			glove(240, 1.0),
			glove(241, -1.0),
			# The trunks round the hips and the tops of the thighs, and their
			# pale waistband.
			{ ..blob(242, Vec3.add(hip, Vec3.scale(along, 0.04)), along, { x: 0.6, y: 0.38, z: 0.72 }), tint: trunks, material: glove_material },
			{ ..blob(243, Vec3.add(hip, Vec3.scale(along, 0.2)), along, { x: 0.53, y: 0.05, z: 0.6 }), tint: waistband, material: fur_material },
		]
		turn = Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))
		root = Vec3.add(at, { x: 0.0, y: rise, z: 0.0 })
		buck = parts(pose, coat).drop_if(|draw| pouch_ids.contains(draw.id))
		List.join([buck, kit]).map(|draw| { ..draw, pos: Vec3.add(root, Quat.rotate(Vec3.scale(draw.pos, drawn_size), turn)), rot: Quat.mul(turn, draw.rot), scale: Vec3.scale(draw.scale, drawn_size) })
	}

	## The tints a boxer's `coat` takes: none for the red kangaroo's own red
	## coat, and the tint that turns it an eastern grey's.
	red_coat : Vocabulary.Rgb
	red_coat = { r: 1.0, g: 1.0, b: 1.0 }

	grey_coat : Vocabulary.Rgb
	grey_coat = { r: 0.85, g: 1.55, b: 2.6 }

	## Where the barkeep's paws meet, in the room: what it holds is held
	## there.
	paws_at : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, serve : Serve, reach_to : Vocabulary.Vec3 } -> Vocabulary.Vec3
	paws_at = |{ at, facing, serve, reach_to }| {
		{ pose, turn } = behind_bar({ at, facing, serve, reach_to })
		Vec3.add(at, Quat.rotate(Vec3.scale((arm(pose, 0.0)).paw, drawn_size), turn))
	}
}

## How far through serving the barkeep is: `turn` how far it has turned
## away to the back bar (0 facing the counter, 1 turned away), `reach` how
## far it leans and reaches its paws out to the counter, `hold` how far its
## paws have closed together on a glass.
Serve : { turn : F32, reach : F32, hold : F32 }

## The barkeep's pose and turn behind the bar: sitting up, turned from
## `facing` by `serve.turn`, its paws reaching toward `reach_to` (in the
## room), which the pose takes in its own frame.
behind_bar : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, serve : Serve, reach_to : Vocabulary.Vec3 } -> { pose : Pose, turn : Quat.Quat }
behind_bar = |{ at, facing, serve, reach_to }| {
	base = Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))
	turn = Quat.mul(Quat.from_axis_angle({ x: 0.0, y: 1.0, z: 0.0 }, turned_away * serve.turn), base)
	to = Vec3.scale(Quat.rotate(Vec3.sub(reach_to, at), Quat.conjugate(base)), 1.0 / drawn_size)
	{ pose: { ..at_rest, upright: 1.0, look: 1.0, reach: serve.reach, reach_to: to, hold: serve.hold }, turn }
}

## How far the barkeep turns to the back bar, in radians: well round, to its
## left, its tail swinging along behind the counter.
turned_away : F32
turned_away = 2.0

## The road's z where it crosses, and the second of the walk when it reaches
## the road's middle and sits up: the walker is then 20 m away (110 m down
## the road). It sits 1.75 seconds, facing the walker, and bounds off when
## the walker is about 9 m away: near enough to see it look, not so near
## that its primitive shapes give it away.
crossing_z : F32
crossing_z = -130.0

sits_at : F32
sits_at = Walk.seconds_in(sits_walked)

## How far the walker has walked when it sits up.
sits_walked : F32
sits_walked = 110.0

## How much larger than the body plan below it is drawn: a big red
## kangaroo, about 1.5 m sitting up.
drawn_size : F32
drawn_size = 1.25

## How long it sits, how fast it bounds, and where it starts and ends.
sitting : F32
sitting = 1.75

bound_speed : F32
bound_speed = 6.0

start_x : F32
start_x = -28.0

end_x : F32
end_x = 40.0

## Seconds a hop takes, and how high it rises.
hop_time : F32
hop_time = 0.62

hop_height : F32
hop_height = 0.55

## Where the kangaroo is and how it holds itself at one second of the walk:
## `x` across the road, `rise` off the ground, `hop` how far through the
## current hop (0 to 1; 0 when still), `upright` how far it has sat up (0
## bounding, 1 sitting up on its tail), and `look` how far it has turned
## from its path to face the walker; behind the bar, `reach` how far it
## leans and reaches its paws to `reach_to` (in its own frame, unscaled),
## and `hold` how far its paws have closed together on a glass; in the
## back room's ring, `guard` how far its gloves are up before its face,
## `jab_left` and `jab_right` how far each glove is thrown out at the
## other boxer's head, and `tail_kick` how far it has rocked back onto its
## tail and thrust both feet out in front.
Pose : { x : F32, rise : F32, hop : F32, bounding : Bool, upright : F32, look : F32, reach : F32, reach_to : Vocabulary.Vec3, hold : F32, guard : F32, jab_left : F32, jab_right : F32, tail_kick : F32 }

## Standing still, half up, its paws tucked.
at_rest : Pose
at_rest = { x: 0.0, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: 0.4, look: 0.0, reach: 0.0, reach_to: { x: 0.0, y: 0.0, z: 0.0 }, hold: 0.0, guard: 0.0, jab_left: 0.0, jab_right: 0.0, tail_kick: 0.0 }

pose_at : F32 -> Pose
pose_at = |s| {
	arrive = sits_at - (0.0 - start_x) / bound_speed
	leave = sits_at + sitting
	gone = leave + end_x / bound_speed
	if s < arrive {
		{ ..at_rest, x: start_x }
	} else if s < sits_at {
		hopping(start_x + bound_speed * (s - arrive), s - arrive)
	} else if s < leave {
		into = s - sits_at
		up = F32.min(smooth(into / 0.4), smooth((sitting - into) / 0.4))
		look = F32.min(smooth((into - 0.15) / 0.5), smooth((sitting - 0.2 - into) / 0.4))
		{ ..at_rest, upright: up, look }
	} else if s < gone {
		hopping(bound_speed * (s - leave), s - leave)
	} else {
		{ ..at_rest, x: end_x }
	}
}

hopping : F32, F32 -> Pose
hopping = |x, since| {
	hop = since / hop_time - (since / hop_time).div_floor_by(1.0)
	{ ..at_rest, x, rise: hop_height * 4.0 * hop * (1.0 - hop), hop, bounding: Bool.True, upright: 0.0 }
}

smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

## The kangaroo on the road: its parts, turned from its path (+x) to face
## the walker as it sits up and looks, and back as it bounds off.
draws : Pose, Vocabulary.Vec3, Vocabulary.Rgb -> List(Vocabulary.Node)
draws = |pose, eye, light| {
	to_eye = Vec3.normalize({ x: eye.x - pose.x, y: 0.0, z: eye.z - crossing_z })
	facing = Vec3.normalize(mix_vec({ x: 1.0, y: 0.0, z: 0.0 }, to_eye, pose.look))
	turn = Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, facing)
	placed(parts(pose, light), { root: { x: pose.x, y: pose.rise * drawn_size, z: crossing_z }, turn, first_id: 0 })
}

## Each part turned by `turn` and moved to `root`, drawn at the kangaroo's
## size, its id moved on by `first_id`.
placed : List(Vocabulary.Draw), { root : Vocabulary.Vec3, turn : Quat.Quat, first_id : U64 } -> List(Vocabulary.Node)
placed = |draws_here, { root, turn, first_id }| draws_here.map(|draw| Draw({ ..draw, id: draw.id + first_id, pos: Vec3.add(root, Quat.rotate(Vec3.scale(draw.pos, drawn_size), turn)), rot: Quat.mul(turn, draw.rot), scale: Vec3.scale(draw.scale, drawn_size) }))

## The parts, in the kangaroo's own frame (x forward, y up, z to its left),
## placed by the pose.
parts : Pose, Vocabulary.Rgb -> List(Vocabulary.Draw)
parts = |pose, light| {
	hop = pose.hop
	# Squash at the ground, stretch just after take-off.
	contact = if (pose.bounding) 1.0 - smooth(F32.min(hop, 1.0 - hop) / 0.12) else 0.0
	stretch = if (pose.bounding) bell(hop, 0.18, 0.12) else 0.0
	squash = 0.16 * stretch - 0.14 * contact
	{ along, front, hip } = torso(pose)
	on_torso = |a, f, z| Vec3.add(hip, Vec3.add(Vec3.scale(along, a), Vec3.add(Vec3.scale(front, f), { x: 0.0, y: 0.0, z })))
	chest = Vec3.add(hip, Vec3.scale(along, 0.62 * (1.0 + squash)))
	# The head sits forward of the chest on a slender neck; the long face
	# tips a little nose-down from it, as a deer's does.
	head = Vec3.add(chest, { x: 0.08 + 0.06 * pose.upright, y: 0.16 + 0.04 * pose.upright, z: 0.0 })
	at_head = |offset| Vec3.add(head, offset)
	face = Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, -0.2)
	at_face = |offset| Vec3.add(head, Quat.rotate(offset, face))
	neck = Vec3.scale(Vec3.add(chest, head), 0.5)
	# The feet: under the haunches on the ground, trailing back in the air
	# (the kick), and coming forward to land.
	kick = if (pose.bounding) (hop * 3.1415927).sin() else 0.0
	# A tail kick swings both feet up and out in front, the toes forward.
	thrust = pose.tail_kick
	heel = Vec3.lerp({ x: -0.12 - 0.3 * kick + 0.12 * contact, y: 0.09 + 0.1 * kick, z: 0.0 }, { x: 0.46, y: hip.y + 0.12, z: 0.0 }, thrust)
	toe = Vec3.add(heel, Vec3.lerp({ x: 0.38 - 0.08 * kick, y: -0.04 - 0.1 * kick, z: 0.0 }, { x: 0.36, y: 0.16, z: 0.0 }, thrust))
	knee = Vec3.lerp({ x: 0.2 - 0.12 * kick, y: hip.y - 0.22 + 0.06 * kick, z: 0.0 }, { x: 0.3, y: hip.y + 0.14, z: 0.0 }, thrust)
	# The tail counter-swings: up as the body rises, down to the ground on
	# landing, and flat on the ground as a prop when sitting.
	tail_base = Vec3.add(hip, { x: -0.22, y: -0.08, z: 0.0 })
	tail_mid = Vec3.add(tail_base, { x: -0.42, y: -0.18 + 0.16 * kick - 0.1 * pose.upright, z: 0.0 })
	tail_tip = { x: tail_mid.x - 0.45, y: F32.max(0.04 - pose.rise, tail_mid.y - 0.22 + 0.3 * kick), z: 0.0 }
	tail_end = Vec3.scale(Vec3.add(tail_mid, tail_tip), 0.5)
	# The arms, short and slender, the paws held in front of the chest or
	# reaching out; the ears tall, narrow and pointed, a little apart.
	left = arm(pose, 1.0)
	right = arm(pose, -1.0)
	ear = |id, side, forward, size| blob(id, at_head({ x: -0.07 + forward, y: 0.19, z: side * 0.085 }), { x: -0.15, y: 1.0, z: side * 0.34 }, size)
	[
		# The body, the haunches and the head: a narrow skull, the long face
		# tapering from it.
		# The heavy belly low down, and the narrow chest over it, a little
		# forward: the body narrows from the hips to the shoulders.
		blob(200, on_torso(belly_at, 0.0, 0.0), along, squashed(belly_size, squash)),
		blob(230, on_torso(chest_at, 0.03, 0.0), along, squashed(chest_size, squash)),
		# The haunches: a heavy thigh either side.
		blob(201, Vec3.add(hip, Vec3.add(haunch_offset, { x: 0.0, y: 0.0, z: thigh_apart })), haunch_axis, haunch_size),
		blob(231, Vec3.add(hip, Vec3.add(haunch_offset, { x: 0.0, y: 0.0, z: 0.0 - thigh_apart })), haunch_axis, haunch_size),
		turned(202, Sphere, head, Quat.identity, { x: 0.27, y: 0.19, z: 0.165 }),
		# The muzzle and its tip, narrowing to the nose, a little paler and
		# greyer than the fur round the mouth.
		{ ..turned(203, Sphere, at_face({ x: 0.13, y: -0.03, z: 0.0 }), face, { x: 0.25, y: 0.115, z: 0.1 }), tint: muzzle_fur },
		{ ..turned(223, Sphere, at_face({ x: 0.235, y: -0.035, z: 0.0 }), face, { x: 0.11, y: 0.08, z: 0.072 }), tint: muzzle_fur },
		# The slender neck, joining the chest to the head.
		blob(214, neck, Vec3.sub(head, chest), { x: 0.14, y: 0.3, z: 0.13 }),
		# The ears.
		ear(204, 1.0, 0.0, { x: 0.03, y: 0.21, z: 0.062 }),
		ear(205, -1.0, 0.0, { x: 0.03, y: 0.21, z: 0.062 }),
		# The legs: haunch to knee to heel, and the long feet, a little darker.
		limb(206, Cube, knee, Vec3.add(heel, { x: 0.0, y: 0.0, z: 0.1 }), 0.08),
		limb(207, Cube, knee, Vec3.add(heel, { x: 0.0, y: 0.0, z: -0.1 }), 0.08),
		{ ..limb(208, Cube, Vec3.add(heel, { x: 0.0, y: 0.0, z: 0.1 }), Vec3.add(toe, { x: 0.0, y: 0.0, z: 0.1 }), 0.07), tint: darker },
		{ ..limb(209, Cube, Vec3.add(heel, { x: 0.0, y: 0.0, z: -0.1 }), Vec3.add(toe, { x: 0.0, y: 0.0, z: -0.1 }), 0.07), tint: darker },
		# The tail, thick at the base, darker toward its tip.
		limb(210, Cylinder, Vec3.add(tail_base, { x: 0.12, y: 0.03, z: 0.0 }), tail_mid, 0.17),
		limb(211, Cylinder, tail_mid, tail_end, 0.11),
		{ ..limb(215, Cylinder, tail_end, tail_tip, 0.065), tint: darker },
		# The arms: upper arm and forearm.
		limb(212, Cylinder, left.shoulder, left.elbow, 0.07),
		limb(213, Cylinder, right.shoulder, right.elbow, 0.07),
		limb(226, Cylinder, left.elbow, left.paw, 0.05),
		limb(227, Cylinder, right.elbow, right.paw, 0.05),
	]
		.map(|draw| { ..draw, tint: { r: draw.tint.r * fur.r * light.r, g: draw.tint.g * fur.g * light.g, b: draw.tint.b * fur.b * light.b }, material: fur_material })
		.concat([
			# The ears' darker inner faces, toward the front.
			{ ..ear(216, 1.0, 0.01, { x: 0.026, y: 0.16, z: 0.04 }), tint: scale_rgb(inner_ear, light), material: fur_material },
			{ ..ear(217, -1.0, 0.01, { x: 0.026, y: 0.16, z: 0.04 }), tint: scale_rgb(inner_ear, light), material: fur_material },
			# The eyes: round, dark brown and glossy, set high on the sides of
			# the head.
			{ ..turned(218, Sphere, at_head({ x: 0.085, y: 0.035, z: 0.062 }), Quat.identity, { x: 0.044, y: 0.04, z: 0.034 }), tint: eye_brown, material: eye_material },
			{ ..turned(219, Sphere, at_head({ x: 0.085, y: 0.035, z: -0.062 }), Quat.identity, { x: 0.044, y: 0.04, z: 0.034 }), tint: eye_brown, material: eye_material },
			# The nose on top of the snout's tip: a dark, damp-looking pad,
			# flat and wide.
			{ ..turned(221, Sphere, at_face({ x: 0.262, y: 0.012, z: 0.0 }), face, { x: 0.055, y: 0.024, z: 0.07 }), tint: scale_rgb(nose, light), material: nose_material },
			# The chin and lower lip under the snout, a little paler than the fur,
			# which mark the mouth.
			{ ..turned(222, Sphere, at_face({ x: 0.13, y: -0.07, z: 0.0 }), face, { x: 0.16, y: 0.042, z: 0.07 }), tint: scale_rgb(chin, light), material: fur_material },
			# The pale throat and chest, and the cream belly, a red kangaroo's
			# pale front, from the throat down to the pouch.
			{ ..blob(224, Vec3.add(neck, Vec3.scale(front, 0.045)), Vec3.sub(head, chest), { x: 0.09, y: 0.27, z: 0.1 }), tint: scale_rgb(throat, light), material: fur_material },
			{ ..blob(225, on_torso(0.4, 0.12, 0.0), along, { x: 0.2, y: 0.62, z: 0.26 }), tint: scale_rgb(pale_fur, light), material: fur_material },
			# The pouch on the lower belly: a soft bulge; its lip, a band of
			# darker, pinker skin round the bulge's top (a flatter copy of the
			# bulge, which shows only where it pokes out of it); and the dark
			# crescent of the opening over the lip, a flat dark ellipsoid
			# whose lower half the bulge hides, so its edge follows the lip's
			# curve.
			{ ..blob(232, on_torso(pouch_at, 0.17, 0.0), along, { x: 0.18, y: 0.26, z: 0.28 }), tint: scale_rgb(pale_fur, light), material: fur_material },
			{ ..blob(233, on_torso(pouch_at + 0.085, 0.174, 0.0), along, { x: 0.186, y: 0.1, z: 0.272 }), tint: scale_rgb(pouch_skin, light), material: fur_material },
			{ ..blob(235, on_torso(pouch_at + 0.125, 0.19, 0.0), along, { x: 0.11, y: 0.045, z: 0.22 }), tint: scale_rgb(pouch_shadow, light), material: fur_material },
			# The paws, dark, their claws curled.
			{ ..turned(228, Sphere, left.paw, Quat.identity, { x: 0.06, y: 0.045, z: 0.045 }), tint: scale_rgb(paw_dark, light), material: fur_material },
			{ ..turned(229, Sphere, right.paw, Quat.identity, { x: 0.06, y: 0.045, z: 0.045 }), tint: scale_rgb(paw_dark, light), material: fur_material },
		])
}

## The body's line from the hips to the chest, its front, and the hips:
## low and forward when bounding, nearly upright when sitting up, and
## leaning forward over the counter as the barkeep reaches.
torso : Pose -> { along : Vocabulary.Vec3, front : Vocabulary.Vec3, hip : Vocabulary.Vec3 }
torso = |pose| {
	# A tail kick rocks the body back and lifts the hips onto the tail.
	lean = mix(1.12, 0.3, pose.upright) + 0.3 * pose.reach - 0.5 * pose.tail_kick
	{
		along: { x: lean.sin(), y: lean.cos(), z: 0.0 },
		front: { x: lean.cos(), y: 0.0 - lean.sin(), z: 0.0 },
		hip: { x: -0.06 * pose.tail_kick, y: mix(0.5, 0.46, pose.upright) + 0.16 * pose.tail_kick, z: 0.0 },
	}
}

## One arm, `side` 1 the left and -1 the right (0 the middle between the
## paws): the shoulder, the elbow and the paw. The paws are held in front
## of the chest (further out and lower as it sits up, and higher as
## they hold a glass), close together as they close on a glass, and reach out to
## `reach_to`.
arm : Pose, F32 -> { shoulder : Vocabulary.Vec3, elbow : Vocabulary.Vec3, paw : Vocabulary.Vec3 }
arm = |pose, side| {
	{ along, hip, .. } = torso(pose)
	shoulder = Vec3.add(Vec3.add(hip, Vec3.scale(along, 0.5)), { x: 0.0, y: 0.0, z: side * 0.1 })
	tucked = Vec3.add(shoulder, { x: 0.14 + 0.1 * pose.upright, y: -0.18 - 0.1 * pose.upright + 0.12 * pose.hold, z: 0.0 - side * 0.1 })
	# A boxer's guard, its gloves up before its chin, and a jab thrown
	# straight out at the other boxer's head.
	guarded = Vec3.lerp(tucked, Vec3.add(shoulder, { x: 0.2, y: 0.1, z: 0.0 - side * 0.03 }), pose.guard)
	jab = if (side > 0.0) pose.jab_left else if (side < 0.0) pose.jab_right else 0.0
	thrown = Vec3.lerp(guarded, Vec3.add(shoulder, { x: 0.5, y: 0.14, z: 0.0 - side * 0.07 }), jab)
	held = Vec3.lerp(thrown, pose.reach_to, pose.reach)
	paw = Vec3.add(held, { x: 0.0, y: 0.0, z: side * mix(0.075, 0.042, pose.hold) })
	elbow = Vec3.add(Vec3.scale(Vec3.add(shoulder, paw), 0.5), { x: -0.05, y: -0.03 - 0.04 * pose.reach, z: side * 0.02 })
	{ shoulder, elbow, paw }
}

## The torso's two spheres along its line from the hips: the belly, wide
## and heavy low down, and the chest, narrow and a little forward, so the
## body narrows from the hips to the shoulders; each one's place along the
## line and its size (forward and back, along, side to side).
belly_at : F32
belly_at = 0.26

belly_size : Vocabulary.Vec3
belly_size = { x: 0.44, y: 0.62, z: 0.4 }

chest_at : F32
chest_at = 0.56

chest_size : Vocabulary.Vec3
chest_size = { x: 0.3, y: 0.44, z: 0.25 }

## The haunches: two heavy thighs either side of the hips, from the hips,
## the line they lie along, and each one's size.
haunch_offset : Vocabulary.Vec3
haunch_offset = { x: 0.02, y: -0.04, z: 0.0 }

haunch_axis : Vocabulary.Vec3
haunch_axis = Vec3.normalize({ x: 0.5, y: 0.87, z: 0.0 })

haunch_size : Vocabulary.Vec3
haunch_size = { x: 0.54, y: 0.6, z: 0.32 }

thigh_apart : F32
thigh_apart = 0.11

## The pouch on the lower belly, in the torso's own terms (along its line,
## out in front of it, across): the bulge, its soft lip and the dark
## crescent of its opening just above the lip.
pouch_at : F32
pouch_at = 0.26

## The pouch's skin, a little darker and pinker than the cream belly, and
## the shadow inside its opening.
pouch_skin : Vocabulary.Rgb
pouch_skin = { r: 0.6, g: 0.41, b: 0.28 }

pouch_shadow : Vocabulary.Rgb
pouch_shadow = { r: 0.06, g: 0.035, b: 0.025 }

## Fur takes the light softly: no sheen on the snout or the body under a
## lamp. The nose is damp but not glassy, so a lamp over the head leaves no
## pin-point glint on top of the snout to come and go between frames.
fur_material : Material.Override
fur_material = { ..Material.default, properties: [Roughness(0.85)] }

nose_material : Material.Override
nose_material = { ..Material.default, properties: [Roughness(0.6)] }

## The eyes keep a soft sheen, not a mirror's: at 0.12 an eye turning
## under the lamp over the barkeep's head caught it as a pin-point glint.
eye_material : Material.Override
eye_material = { ..Material.default, properties: [Roughness(0.3)] }

## A boxer's gloves and trunks: leather and satin, a soft sheen but no
## glint under the ring's lamp, and the trunks' pale waistband.
glove_material : Material.Override
glove_material = { ..Material.default, properties: [Roughness(0.55)] }

waistband : Vocabulary.Rgb
waistband = { r: 0.8, g: 0.78, b: 0.72 }

## The pouch's three parts, which a buck leaves out.
pouch_ids : List(U64)
pouch_ids = [232, 233, 235]

eye_brown : Vocabulary.Rgb
eye_brown = { r: 0.035, g: 0.02, b: 0.012 }

nose : Vocabulary.Rgb
nose = { r: 0.11, g: 0.075, b: 0.065 }

chin : Vocabulary.Rgb
chin = { r: 0.44, g: 0.27, b: 0.17 }

## The muzzle's tint against the body's fur: a touch paler and greyer.
muzzle_fur : Vocabulary.Rgb
muzzle_fur = { r: 1.08, g: 1.12, b: 1.25 }

## A red kangaroo's cream throat and chest, its dark paws, and the fur's
## shade on its feet and its tail's tip, against the body's.
pale_fur : Vocabulary.Rgb
pale_fur = { r: 0.66, g: 0.47, b: 0.31 }

throat : Vocabulary.Rgb
throat = { r: 0.58, g: 0.38, b: 0.24 }

paw_dark : Vocabulary.Rgb
paw_dark = { r: 0.09, g: 0.055, b: 0.04 }

darker : Vocabulary.Rgb
darker = { r: 0.72, g: 0.7, b: 0.7 }

inner_ear : Vocabulary.Rgb
inner_ear = { r: 0.27, g: 0.15, b: 0.11 }

scale_rgb : Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Rgb
scale_rgb = |a, b| { r: a.r * b.r, g: a.g * b.g, b: a.b * b.b }

## A torso sphere's size, squashed at landing (`squash` below 0) and
## stretched after take-off: longer along the body and a little thinner.
squashed : Vocabulary.Vec3, F32 -> Vocabulary.Vec3
squashed = |size, squash| { x: size.x * (1.0 - squash / 2.0), y: size.y * (1.0 + squash), z: size.z }

## A sphere whose long axis (its y) lies along `axis`.
blob : U64, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Vec3 -> Vocabulary.Draw
blob = |id, centre, axis, size| turned(id, Sphere, centre, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(axis)), size)

## A box or a cylinder from `a` to `b`, `width` thick.
limb : U64, Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, F32 -> Vocabulary.Draw
limb = |id, shape, a, b, width| {
	span = Vec3.sub(b, a)
	length = Vec3.length(span)
	turned(id, shape, Vec3.scale(Vec3.add(a, b), 0.5), Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)), { x: width, y: length, z: width })
}

turned : U64, Mesh.Primitive, Vocabulary.Vec3, Quat.Quat, Vocabulary.Vec3 -> Vocabulary.Draw
turned = |id, shape, pos, rot, scale| { ..Draw.default, id, mesh: Mesh.primitive(shape), pos, rot, scale }

## A smooth bump of height 1 at `at`, `width` wide either side.
bell : F32, F32, F32 -> F32
bell = |t, at, width| {
	d = (t - at) / width
	F32.max(0.0, 1.0 - d * d)
}

mix : F32, F32, F32 -> F32
mix = |a, b, t| a + (b - a) * t

mix_vec : Vocabulary.Vec3, Vocabulary.Vec3, F32 -> Vocabulary.Vec3
mix_vec = |a, b, t| { x: mix(a.x, b.x, t), y: mix(a.y, b.y, t), z: mix(a.z, b.z, t) }

## A red kangaroo's fur, deep enough to stand out against the dry grass.
fur : Vocabulary.Rgb
fur = { r: 0.46, g: 0.22, b: 0.11 }

# It reaches the road's middle and sits there, facing the walker.

# It bounds off before the walker reaches its spot, with the walker still
# about 9 m away.
expect {
	left_at = (0.0 - crossing_z) - (sits_walked + Walk.pace * sitting)
	left_at > 8.0 and left_at < 10.0
}

expect {
	pose = pose_at(sits_at + 1.0)
	pose.x == 0.0 and pose.upright > 0.99 and pose.look > 0.9
}

# Bounding, it leaves the ground between landings.
expect {
	pose = pose_at(sits_at - 1.0 - hop_time / 2.0)
	pose.bounding and pose.rise > 0.0
}

expect Kangaroo.nodes({ walked: 0.0, eye: { x: 0.0, y: 1.65, z: 0.0 }, moment: Daylight.moment_at(0.0) }).len() == 34

expect Kangaroo.barkeep({ at: { x: 0.0, y: 0.0, z: 0.0 }, facing: { x: 0.0, y: 0.0, z: -1.0 }, light: { r: 1.0, g: 1.0, b: 1.0 }, serve: { turn: 0.0, reach: 0.0, hold: 0.0 }, reach_to: { x: 0.0, y: 1.0, z: -0.7 } }).len() == 34

# Reaching all the way, the barkeep's paws meet where it reaches to.
expect {
	reach_to = { x: 0.1, y: 1.1, z: -0.7 }
	paws = Kangaroo.paws_at({ at: { x: 0.0, y: 0.0, z: 0.0 }, facing: { x: 0.0, y: 0.0, z: -1.0 }, serve: { turn: 0.0, reach: 1.0, hold: 1.0 }, reach_to })
	Vec3.length(Vec3.sub(paws, reach_to)) < 0.001
}
