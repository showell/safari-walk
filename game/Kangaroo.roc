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
## for the segments of the long thick tail; boxes for the feet, shins,
## forearms and ears; and spheres for the muzzle, the nose, the chin and the eyes.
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
	## its tail as it does on the road, its feet at `at`, facing `facing`.
	## It stands still this round. Its draw ids are 500 to 522.
	barkeep : { at : Vocabulary.Vec3, facing : Vocabulary.Vec3, light : Vocabulary.Rgb } -> List(Vocabulary.Node)
	barkeep = |{ at, facing, light }| {
		pose = { x: 0.0, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: 1.0, look: 1.0 }
		turn = Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))
		placed(List.join([parts(pose, light), [apron(pose, light)]]), { root: at, turn, first_id: 300 })
	}
}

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
## from its path to face the walker.
Pose : { x : F32, rise : F32, hop : F32, bounding : Bool, upright : F32, look : F32 }

pose_at : F32 -> Pose
pose_at = |s| {
	arrive = sits_at - (0.0 - start_x) / bound_speed
	leave = sits_at + sitting
	gone = leave + end_x / bound_speed
	if s < arrive {
		{ x: start_x, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: 0.4, look: 0.0 }
	} else if s < sits_at {
		hopping(start_x + bound_speed * (s - arrive), s - arrive)
	} else if s < leave {
		into = s - sits_at
		up = F32.min(smooth(into / 0.4), smooth((sitting - into) / 0.4))
		look = F32.min(smooth((into - 0.15) / 0.5), smooth((sitting - 0.2 - into) / 0.4))
		{ x: 0.0, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: up, look }
	} else if s < gone {
		hopping(bound_speed * (s - leave), s - leave)
	} else {
		{ x: end_x, rise: 0.0, hop: 0.0, bounding: Bool.False, upright: 0.4, look: 0.0 }
	}
}

hopping : F32, F32 -> Pose
hopping = |x, since| {
	hop = since / hop_time - (since / hop_time).div_floor_by(1.0)
	{ x, rise: hop_height * 4.0 * hop * (1.0 - hop), hop, bounding: Bool.True, upright: 0.0, look: 0.0 }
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
	# The body's angle from upright: low and forward when bounding, nearly
	# upright when sitting up.
	lean = mix(1.12, 0.22, pose.upright)
	along = { x: lean.sin(), y: lean.cos(), z: 0.0 }
	hip = { x: 0.0, y: mix(0.5, 0.46, pose.upright), z: 0.0 }
	chest = Vec3.add(hip, Vec3.scale(along, 0.62 * (1.0 + squash)))
	# The head turns with the whole kangaroo.
	head_turn = Quat.identity
	head = Vec3.add(chest, { x: 0.08 + 0.06 * pose.upright, y: 0.16 + 0.04 * pose.upright, z: 0.0 })
	at_head = |offset| Vec3.add(head, Quat.rotate(offset, head_turn))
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
	shoulder = Vec3.add(hip, Vec3.scale(along, 0.5))
	paw = Vec3.add(shoulder, { x: 0.14, y: -0.18 + 0.06 * pose.upright, z: 0.0 })
	[
		# The body, the haunches and the head.
		blob(200, Vec3.add(hip, Vec3.scale(along, 0.34)), along, { x: 0.4 * (1.0 - squash / 2.0), y: 0.8 * (1.0 + squash), z: 0.36 }),
		blob(201, Vec3.add(hip, { x: 0.02, y: -0.04, z: 0.0 }), { x: 0.5, y: 0.87, z: 0.0 }, { x: 0.56, y: 0.62, z: 0.5 }),
		turned(202, Sphere, head, head_turn, { x: 0.34, y: 0.2, z: 0.19 }),
		# The muzzle: a long rounded snout tapering forward from the head, its
		# fur a little paler and greyer round the mouth.
		{ ..turned(203, Sphere, at_head({ x: 0.15, y: -0.035, z: 0.0 }), head_turn, { x: 0.21, y: 0.11, z: 0.105 }), tint: muzzle_fur },
		# The neck, joining the chest to the head.
		blob(214, Vec3.scale(Vec3.add(chest, head), 0.5), Vec3.sub(head, chest), { x: 0.17, y: 0.3, z: 0.16 }),
		# The ears.
		limb(204, Cube, at_head({ x: -0.05, y: 0.09, z: 0.06 }), at_head({ x: -0.09, y: 0.29, z: 0.08 }), 0.07),
		limb(205, Cube, at_head({ x: -0.05, y: 0.09, z: -0.06 }), at_head({ x: -0.09, y: 0.29, z: -0.08 }), 0.07),
		# The legs: haunch to knee to heel, and the long feet.
		limb(206, Cube, knee, Vec3.add(heel, { x: 0.0, y: 0.0, z: 0.1 }), 0.08),
		limb(207, Cube, knee, Vec3.add(heel, { x: 0.0, y: 0.0, z: -0.1 }), 0.08),
		limb(208, Cube, Vec3.add(heel, { x: 0.0, y: 0.0, z: 0.1 }), Vec3.add(toe, { x: 0.0, y: 0.0, z: 0.1 }), 0.07),
		limb(209, Cube, Vec3.add(heel, { x: 0.0, y: 0.0, z: -0.1 }), Vec3.add(toe, { x: 0.0, y: 0.0, z: -0.1 }), 0.07),
		# The tail, thick at the base.
		limb(210, Cylinder, Vec3.add(tail_base, { x: 0.12, y: 0.03, z: 0.0 }), tail_mid, 0.17),
		limb(211, Cylinder, tail_mid, Vec3.scale(Vec3.add(tail_mid, tail_tip), 0.5), 0.11),
		limb(215, Cylinder, Vec3.scale(Vec3.add(tail_mid, tail_tip), 0.5), tail_tip, 0.065),
		# The small forearms, tucked.
		limb(212, Cube, Vec3.add(shoulder, { x: 0.0, y: 0.0, z: 0.1 }), Vec3.add(paw, { x: 0.0, y: 0.0, z: 0.08 }), 0.05),
		limb(213, Cube, Vec3.add(shoulder, { x: 0.0, y: 0.0, z: -0.1 }), Vec3.add(paw, { x: 0.0, y: 0.0, z: -0.08 }), 0.05),
	]
		.map(|draw| { ..draw, tint: { r: draw.tint.r * fur.r * light.r, g: draw.tint.g * fur.g * light.g, b: draw.tint.b * fur.b * light.b } })
		.concat([
			# The ears' darker inner faces.
			{ ..limb(216, Cube, at_head({ x: -0.025, y: 0.11, z: 0.06 }), at_head({ x: -0.055, y: 0.27, z: 0.08 }), 0.045), tint: scale_rgb(inner_ear, light) },
			{ ..limb(217, Cube, at_head({ x: -0.025, y: 0.11, z: -0.06 }), at_head({ x: -0.055, y: 0.27, z: -0.08 }), 0.045), tint: scale_rgb(inner_ear, light) },
			# The eyes: round, dark brown and glossy, set high on the sides of
			# the head.
			{ ..turned(218, Sphere, at_head({ x: 0.095, y: 0.04, z: 0.068 }), head_turn, { x: 0.046, y: 0.042, z: 0.036 }), tint: eye_brown, material: eye_material },
			{ ..turned(219, Sphere, at_head({ x: 0.095, y: 0.04, z: -0.068 }), head_turn, { x: 0.046, y: 0.042, z: 0.036 }), tint: eye_brown, material: eye_material },
			# The nose on top of the snout's tip: a dark, damp-looking pad,
			# flat and wide.
			{ ..turned(221, Sphere, at_head({ x: 0.235, y: -0.008, z: 0.0 }), head_turn, { x: 0.04, y: 0.026, z: 0.058 }), tint: scale_rgb(nose, light), material: eye_material },
			# The chin and lower lip under the snout, a little paler than the fur,
			# which mark the mouth.
			{ ..turned(222, Sphere, at_head({ x: 0.13, y: -0.074, z: 0.0 }), head_turn, { x: 0.15, y: 0.045, z: 0.075 }), tint: scale_rgb(chin, light) },
		])
}

## The barkeep's apron: a pale cloth down the front of its body, from the
## chest to the belly, in the kangaroo's own frame.
apron : Pose, Vocabulary.Rgb -> Vocabulary.Draw
apron = |pose, light| {
	lean = mix(1.12, 0.22, pose.upright)
	along = { x: lean.sin(), y: lean.cos(), z: 0.0 }
	front = { x: lean.cos(), y: 0.0 - lean.sin(), z: 0.0 }
	middle = Vec3.add({ x: 0.0, y: mix(0.5, 0.46, pose.upright), z: 0.0 }, Vec3.add(Vec3.scale(along, 0.3), Vec3.scale(front, 0.19)))
	cloth = { r: 0.78, g: 0.74, b: 0.64 }
	{ ..turned(220, Cube, middle, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, along), { x: 0.04, y: 0.6, z: 0.3 }), tint: scale_rgb(cloth, light) }
}

eye_material : Material.Override
eye_material = { ..Material.default, properties: [Roughness(0.12)] }

eye_brown : Vocabulary.Rgb
eye_brown = { r: 0.035, g: 0.02, b: 0.012 }

nose : Vocabulary.Rgb
nose = { r: 0.05, g: 0.035, b: 0.03 }

chin : Vocabulary.Rgb
chin = { r: 0.5, g: 0.34, b: 0.23 }

## The muzzle's tint against the body's fur: a touch paler and greyer.
muzzle_fur : Vocabulary.Rgb
muzzle_fur = { r: 1.08, g: 1.12, b: 1.25 }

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

expect Kangaroo.nodes({ walked: 0.0, eye: { x: 0.0, y: 1.65, z: 0.0 }, moment: Daylight.moment_at(0.0) }).len() == 22

expect Kangaroo.barkeep({ at: { x: 0.0, y: 0.0, z: 0.0 }, facing: { x: 0.0, y: 0.0, z: -1.0 }, light: { r: 1.0, g: 1.0, b: 1.0 } }).len() == 23
