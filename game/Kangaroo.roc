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
## tessellated: spheres for the body, the haunches and the head; cylinders
## for the segments of the long thick tail and the arms; boxes for the feet
## and shins; narrow upright spheres for the tall ears; and spheres for the
## muzzle and its tip, the nose, the chin, the eyes, the paws and the pale
## chest and throat.
Kangaroo := [].{

	## Whether a tree at `z` stands clear of the kangaroo's path across.
	clear : F32 -> Bool
	clear = |z| (z - crossing_z).abs() > 3.0

	nodes : { walked : F32, eye : Vocabulary.Vec3, moment : Daylight.Moment } -> List(Vocabulary.Node)
	nodes = |{ walked, eye, moment }| {
		pose = pose_at(Walk.seconds_in(walked))
		draws(pose, eye, Daylight.dusk_tint(moment))
	}

	## The same kangaroo behind the Roost's bar, in an apron: sitting up on
	## its tail as it does on the road, its feet at `at`, facing `facing`,
	## and serving by `serve` (Roost.serve): turned away to the back bar,
	## its paws closed on a glass, and leaning to reach its paws to
	## `reach_to` on the counter. Its draw ids are 500 to 543.
	barkeep : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, light : Vocabulary.Rgb, serve : Serve, reach_to : Vocabulary.Vec3 } -> List(Vocabulary.Node)
	barkeep = |{ at, facing, light, serve, reach_to }| {
		{ pose, turn } = behind_bar({ at, facing, serve, reach_to })
		placed(List.join([parts(pose, light), apron(pose, light)]), { root: at, turn, first_id: 300 })
	}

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
## and `hold` how far its paws have closed together on a glass.
Pose : { x : F32, rise : F32, hop : F32, bounding : Bool, upright : F32, look : F32, reach : F32, reach_to : Vocabulary.Vec3, hold : F32 }

## Standing still, half up, its paws tucked.
at_rest : Pose
at_rest = { x: 0.0, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: 0.4, look: 0.0, reach: 0.0, reach_to: { x: 0.0, y: 0.0, z: 0.0 }, hold: 0.0 }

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
	heel = { x: -0.12 - 0.3 * kick + 0.12 * contact, y: 0.09 + 0.1 * kick, z: 0.0 }
	toe = Vec3.add(heel, { x: 0.38 - 0.08 * kick, y: -0.04 - 0.1 * kick, z: 0.0 })
	knee = { x: 0.2 - 0.12 * kick, y: hip.y - 0.22 + 0.06 * kick, z: 0.0 }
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
		blob(200, Vec3.add(hip, Vec3.scale(along, body_middle)), along, { x: body_size.x * (1.0 - squash / 2.0), y: body_size.y * (1.0 + squash), z: body_size.z }),
		blob(201, Vec3.add(hip, haunch_offset), haunch_axis, haunch_size),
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
		.map(|draw| { ..draw, tint: { r: draw.tint.r * fur.r * light.r, g: draw.tint.g * fur.g * light.g, b: draw.tint.b * fur.b * light.b } })
		.concat([
			# The ears' darker inner faces, toward the front.
			{ ..ear(216, 1.0, 0.01, { x: 0.026, y: 0.16, z: 0.04 }), tint: scale_rgb(inner_ear, light) },
			{ ..ear(217, -1.0, 0.01, { x: 0.026, y: 0.16, z: 0.04 }), tint: scale_rgb(inner_ear, light) },
			# The eyes: round, dark brown and glossy, set high on the sides of
			# the head.
			{ ..turned(218, Sphere, at_head({ x: 0.085, y: 0.035, z: 0.062 }), Quat.identity, { x: 0.044, y: 0.04, z: 0.034 }), tint: eye_brown, material: eye_material },
			{ ..turned(219, Sphere, at_head({ x: 0.085, y: 0.035, z: -0.062 }), Quat.identity, { x: 0.044, y: 0.04, z: 0.034 }), tint: eye_brown, material: eye_material },
			# The nose on top of the snout's tip: a dark, damp-looking pad,
			# flat and wide.
			{ ..turned(221, Sphere, at_face({ x: 0.262, y: 0.012, z: 0.0 }), face, { x: 0.055, y: 0.024, z: 0.07 }), tint: scale_rgb(nose, light), material: eye_material },
			# The chin and lower lip under the snout, a little paler than the fur,
			# which mark the mouth.
			{ ..turned(222, Sphere, at_face({ x: 0.13, y: -0.07, z: 0.0 }), face, { x: 0.16, y: 0.042, z: 0.07 }), tint: scale_rgb(chin, light) },
			# The pale throat and chest, a red kangaroo's cream front.
			{ ..blob(224, Vec3.add(neck, Vec3.scale(front, 0.045)), Vec3.sub(head, chest), { x: 0.09, y: 0.27, z: 0.1 }), tint: scale_rgb(throat, light) },
			{ ..blob(225, Vec3.add(hip, Vec3.add(Vec3.scale(along, 0.44), Vec3.scale(front, 0.11))), along, { x: 0.16, y: 0.42, z: 0.22 }), tint: scale_rgb(pale_fur, light) },
			# The paws, dark, their claws curled.
			{ ..turned(228, Sphere, left.paw, Quat.identity, { x: 0.06, y: 0.045, z: 0.045 }), tint: scale_rgb(paw_dark, light) },
			{ ..turned(229, Sphere, right.paw, Quat.identity, { x: 0.06, y: 0.045, z: 0.045 }), tint: scale_rgb(paw_dark, light) },
		])
}

## The body's line from the hips to the chest, its front, and the hips:
## low and forward when bounding, nearly upright when sitting up, and
## leaning forward over the counter as the barkeep reaches.
torso : Pose -> { along : Vocabulary.Vec3, front : Vocabulary.Vec3, hip : Vocabulary.Vec3 }
torso = |pose| {
	lean = mix(1.12, 0.22, pose.upright) + 0.32 * pose.reach
	{
		along: { x: lean.sin(), y: lean.cos(), z: 0.0 },
		front: { x: lean.cos(), y: 0.0 - lean.sin(), z: 0.0 },
		hip: { x: 0.0, y: mix(0.5, 0.46, pose.upright), z: 0.0 },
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
	held = Vec3.lerp(tucked, pose.reach_to, pose.reach)
	paw = Vec3.add(held, { x: 0.0, y: 0.0, z: side * mix(0.075, 0.042, pose.hold) })
	elbow = Vec3.add(Vec3.scale(Vec3.add(shoulder, paw), 0.5), { x: -0.05, y: -0.03 - 0.04 * pose.reach, z: side * 0.02 })
	{ shoulder, elbow, paw }
}

## The barkeep's apron, in the kangaroo's own frame: a bib apron of dark
## denim with a pouch pocket on its front, a leather strap from the bib's top corners round the back of the
## neck, fixed with brass rivets, and a band of the same leather round the
## waist, tied in a bow at the back, its ends hanging. The pale throat
## shows over the bib, and the arms and paws stay in front of it.
##
## The cloth is shaped to the body by a trick of ellipsoids: a copy of the
## body's sphere, shrunk a little and pushed forward, shows only where it
## pokes out of the body, and two such alike ellipsoids meet in a flat
## oval. So the bib is the front of the body from the waist up to the
## chest (pushed up as well as forward, so the oval tips up to the chest),
## following its curve and standing 2 to 3 cm off the fur, and the skirt is
## the same over the front of the haunches.
apron : Pose, Vocabulary.Rgb -> List(Vocabulary.Draw)
apron = |pose, light| {
	{ along, front, hip } = torso(pose)
	upright = Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, along)
	on_body = |a, f, z| Vec3.add(hip, Vec3.add(Vec3.scale(along, a), Vec3.add(Vec3.scale(front, f), { x: 0.0, y: 0.0, z })))
	# The body's sphere (the first of `parts`): its centre and size.
	body = on_body(body_middle, 0.0, 0.0)
	bib = turned(220, Sphere, Vec3.add(body, Vec3.add(Vec3.scale(front, 0.04), Vec3.scale(along, 0.04))), upright, Vec3.scale(body_size, 0.86))
	# The haunches' sphere (the second), its front a little down from level.
	haunch_front = { x: haunch_axis.y, y: 0.0 - haunch_axis.x, z: 0.0 }
	skirt = turned(230, Sphere, Vec3.add(Vec3.add(hip, haunch_offset), Vec3.scale(haunch_front, 0.054)), Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, haunch_axis), Vec3.scale(haunch_size, 0.86))
	# The strap: from each top corner of the bib over the chest to the side
	# of the neck, and across behind it.
	corner = |side| on_body(0.64, 0.11, side * 0.075)
	neck_side = |side| on_body(0.733, 0.03, side * 0.075)
	nape = |side| on_body(0.733, -0.04, side * 0.05)
	strap = [
		limb(231, Cylinder, corner(1.0), neck_side(1.0), 0.022),
		limb(232, Cylinder, corner(-1.0), neck_side(-1.0), 0.022),
		limb(233, Cylinder, neck_side(1.0), nape(1.0), 0.022),
		limb(234, Cylinder, neck_side(-1.0), nape(-1.0), 0.022),
		limb(235, Cylinder, nape(1.0), nape(-1.0), 0.022),
	]
	# The waist band, a flat ring round the body over the bib's lower part,
	# and its bow at the back: two loops and two ends hanging.
	waist = on_body(tie_at, 0.0, 0.0)
	band = turned(236, Cylinder, waist, upright, { x: 0.43, y: 0.03, z: 0.35 })
	bow_at = on_body(tie_at, -0.205, 0.0)
	bow = [
		turned(237, Sphere, Vec3.add(bow_at, { x: 0.0, y: 0.0, z: 0.04 }), upright, { x: 0.025, y: 0.05, z: 0.075 }),
		turned(238, Sphere, Vec3.add(bow_at, { x: 0.0, y: 0.0, z: -0.04 }), upright, { x: 0.025, y: 0.05, z: 0.075 }),
		limb(239, Cube, bow_at, on_body(tie_at - 0.17, -0.215, 0.035), 0.018),
		limb(240, Cube, bow_at, on_body(tie_at - 0.15, -0.21, -0.03), 0.018),
	]
	# The pocket, a patch of the denim worn a shade paler, standing just proud
	# of the bib, on its middle.
	pocket = { ..turned(243, Sphere, on_body(0.5, 0.189, 0.0), upright, { x: 0.04, y: 0.1, z: 0.13 }), tint: scale_rgb(scale_rgb(denim, { r: 1.35, g: 1.35, b: 1.35 }), light), material: cloth_material }
	rivets = [1.0, -1.0].map_with_index(|side, i| { ..turned(241 + i, Sphere, on_body(0.64, 0.12, side * 0.075), Quat.identity, { x: 0.022, y: 0.022, z: 0.022 }), tint: scale_rgb(brass, light), material: brass_material })
	List.join([
		[bib, skirt].map(|draw| { ..draw, tint: scale_rgb(denim, light), material: cloth_material }),
		List.join([strap, [band], bow]).map(|draw| { ..draw, tint: scale_rgb(strap_leather, light) }),
		[pocket],
		rivets,
	])
}

## The body's sphere along the torso from the hips, and its size; the
## haunches' sphere from the hips, the line it lies along, and its size;
## and how far up the torso the apron's band ties.
body_middle : F32
body_middle = 0.34

body_size : Vocabulary.Vec3
body_size = { x: 0.4, y: 0.8, z: 0.34 }

haunch_offset : Vocabulary.Vec3
haunch_offset = { x: 0.02, y: -0.04, z: 0.0 }

haunch_axis : Vocabulary.Vec3
haunch_axis = Vec3.normalize({ x: 0.5, y: 0.87, z: 0.0 })

haunch_size : Vocabulary.Vec3
haunch_size = { x: 0.56, y: 0.62, z: 0.5 }

tie_at : F32
tie_at = 0.24

## The apron's dark denim, matte, its leather strap and band, and its brass
## rivets.
denim : Vocabulary.Rgb
denim = { r: 0.17, g: 0.22, b: 0.32 }

cloth_material : Material.Override
cloth_material = { ..Material.default, properties: [Roughness(0.9)] }

strap_leather : Vocabulary.Rgb
strap_leather = { r: 0.3, g: 0.16, b: 0.07 }

brass : Vocabulary.Rgb
brass = { r: 0.62, g: 0.45, b: 0.2 }

brass_material : Material.Override
brass_material = { ..Material.default, properties: [Metallic(0.85), Roughness(0.38)] }

eye_material : Material.Override
eye_material = { ..Material.default, properties: [Roughness(0.12)] }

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

expect Kangaroo.nodes({ walked: 0.0, eye: { x: 0.0, y: 1.65, z: 0.0 }, moment: Daylight.moment_at(0.0) }).len() == 29

expect Kangaroo.barkeep({ at: { x: 0.0, y: 0.0, z: 0.0 }, facing: { x: 0.0, y: 0.0, z: -1.0 }, light: { r: 1.0, g: 1.0, b: 1.0 }, serve: { turn: 0.0, reach: 0.0, hold: 0.0 }, reach_to: { x: 0.0, y: 1.0, z: -0.7 } }).len() == 44

# Reaching all the way, the barkeep's paws meet where it reaches to.
expect {
	reach_to = { x: 0.1, y: 1.1, z: -0.7 }
	paws = Kangaroo.paws_at({ at: { x: 0.0, y: 0.0, z: 0.0 }, facing: { x: 0.0, y: 0.0, z: -1.0 }, serve: { turn: 0.0, reach: 1.0, hold: 1.0 }, reach_to })
	Vec3.length(Vec3.sub(paws, reach_to)) < 0.001
}
