import Camp
import Room
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## A worker robot of the radio company's tower crew: a modern, sturdy build
## for outdoor work, nothing like an office model. Broad shoulders on a
## squared chest, thick limbs with ball joints at the elbows and knees,
## rubber knee pads and heavy boots, work gloves, a hi-vis vest with two
## reflective bands and the company's emblem on its back, a tool belt with
## pouches, a tape and a hammer, and a white hard hat with the company's red
## stripe. Its paint is worn: scuffed to bare steel on the shoulders.
## Each robot of the crew has its own paint, vest and face: a grille that
## lights as it laughs, two round eyes, or a visor strip.
##
## A robot is drawn from a `Pose` in its own frame: where its pelvis is, how
## far its torso leans, where its head looks, and where its hands and feet
## are. The elbows and knees are worked out from those (`bend`), so a
## caller moves a robot by its hands and feet alone, as a puppeteer would.
WorkRobot := [].{

	## How one robot is built: its body's `paint`, the darker `trim` of its
	## joints and hips, its `vest`'s hi-vis colour, its `face`, and that
	## face's `glow`.
	Build : {
		paint : Vocabulary.Rgb,
		trim : Vocabulary.Rgb,
		vest : Vocabulary.Rgb,
		face : Face,
		glow : Vocabulary.Rgb,
	}

	## The crew's three faces: a grille of a mouth under two slit eyes, two
	## round eyes, or one visor strip.
	Face : [Grille, Eyes, Visor]

	## A robot's pose in its own frame (y up, +z its front, the ground at y
	## 0, its left toward +x): its `pelvis`; its torso's `stoop`, in radians
	## forward (negative leans back); its head's `yaw`, toward its left, and
	## `pitch`, down; where its `hands` are and its `feet` (at the ankles);
	## and how bright its face glows, `face_glow`, 1 at rest.
	Pose : {
		pelvis : Vocabulary.Vec3,
		stoop : F32,
		head : { yaw : F32, pitch : F32 },
		hands : { left : Vocabulary.Vec3, right : Vocabulary.Vec3 },
		feet : { left : Vocabulary.Vec3, right : Vocabulary.Vec3 },
		face_glow : F32,
	}

	## The robot built by `build`, in `pose`, in its own frame.
	parts : Build, Pose -> List(Vocabulary.Draw)
	parts = |build, pose| {
		lean = Quat.from_axis_angle(x_axis, pose.stoop)
		on_torso = |local| Vec3.add(pose.pelvis, Quat.rotate(local, lean))
		List.join([
			Room.placed(pose.pelvis, lean, torso_draws(build)),
			Room.placed(
				on_torso(neck_top),
				head_turn(pose),
				head_draws(build, pose.face_glow),
			),
			arm_draws(
				build,
				{
					from: on_torso(shoulder(Left)),
					to: pose.hands.left,
					side: Left,
				},
			),
			arm_draws(
				build,
				{
					from: on_torso(shoulder(Right)),
					to: pose.hands.right,
					side: Right,
				},
			),
			leg_draws(
				build,
				{
					from: on_torso(hip(Left)),
					to: pose.feet.left,
					side: Left,
				},
			),
			leg_draws(
				build,
				{
					from: on_torso(hip(Right)),
					to: pose.feet.right,
					side: Right,
				},
			),
		])
	}

	## Where the robot's mouth is in `pose`, in its own frame: under its
	## face, where a bottle's neck goes.
	mouth : Pose -> Vocabulary.Vec3
	mouth = |pose| {
		lean = Quat.from_axis_angle(x_axis, pose.stoop)
		neck = Vec3.add(pose.pelvis, Quat.rotate(neck_top, lean))
		turn = head_turn(pose)
		Vec3.add(neck, Quat.rotate(mouth_on_head, turn))
	}
}

## A side of the body: the robot's left is +x in its own frame.
Side : [Left, Right]

sign : Side -> F32
sign = |side| match side {
	Left => 1.0
	Right => -1.0
}

x_axis : Vocabulary.Vec3
x_axis = {
	x: 1.0,
	y: 0.0,
	z: 0.0,
}

up_axis : Vocabulary.Vec3
up_axis = {
	x: 0.0,
	y: 1.0,
	z: 0.0,
}

## The top of the neck, the shoulders and the hips, in the torso's frame
## (the pelvis at its origin).
neck_top : Vocabulary.Vec3
neck_top = {
	x: 0.0,
	y: 0.66,
	z: 0.0,
}

shoulder : Side -> Vocabulary.Vec3
shoulder = |side| {
	x: 0.31 * sign(side),
	y: 0.53,
	z: 0.0,
}

hip : Side -> Vocabulary.Vec3
hip = |side| {
	x: 0.13 * sign(side),
	y: -0.02,
	z: 0.0,
}

## The mouth, in the head's frame (the top of the neck at its origin).
mouth_on_head : Vocabulary.Vec3
mouth_on_head = {
	x: 0.0,
	y: 0.085,
	z: 0.16,
}

## How long each bone of an arm is, shoulder to elbow and elbow to wrist,
## and each of a leg, hip to knee and knee to ankle.
arm_bone : F32
arm_bone = 0.32

leg_bone : F32
leg_bone = 0.44

## The head's turn: the torso's lean, then its yaw, then its pitch.
head_turn : WorkRobot.Pose -> Quat.Quat
head_turn = |pose| {
	lean = Quat.from_axis_angle(x_axis, pose.stoop)
	look = Quat.mul(Quat.from_yaw(pose.head.yaw), Quat.from_axis_angle(x_axis, pose.head.pitch))
	Quat.mul(lean, look)
}

## A limb of two bones, each `bone` long, from `from` toward `to`: its
## joint, bent toward `pole`, and where it ends (`to`, or as near as the
## limb reaches).
bend : {
	from : Vocabulary.Vec3,
	to : Vocabulary.Vec3,
	bone : F32,
	pole : Vocabulary.Vec3,
} -> { joint : Vocabulary.Vec3, end : Vocabulary.Vec3 }
bend = |{ from, to, bone, pole }| {
	span = Vec3.sub(to, from)
	reach = F32.min(Vec3.length(span), 1.98 * bone)
	along = Vec3.normalize(span)
	pole_along = Vec3.scale(along, Vec3.dot(pole, along))
	out = Vec3.normalize(Vec3.sub(pole, pole_along))
	rise = (bone * bone - 0.25 * reach * reach).sqrt()
	middle = Vec3.add(from, Vec3.scale(along, 0.5 * reach))
	{
		joint: Vec3.add(middle, Vec3.scale(out, rise)),
		end: Vec3.add(from, Vec3.scale(along, reach)),
	}
}

# ── The materials and colours every robot of the crew shares ──

## Painted steel, worn to a satin; cloth, rubber and leather; and the
## glossy face plate, hard hat and reflective bands.
painted : Material.Override
painted = { ..Material.default, properties: [Metallic(0.4), Roughness(0.55)] }

matte : Material.Override
matte = { ..Material.default, properties: [Roughness(0.9)] }

glossy : Material.Override
glossy = { ..Material.default, properties: [Roughness(0.25)] }

## The same draws, all in `material`.
draws_in_material : List(Vocabulary.Draw), Material.Override -> List(Vocabulary.Draw)
draws_in_material = |draws, material| draws.map(|draw| { ..draw, material })

bare_steel : Vocabulary.Rgb
bare_steel = {
	r: 0.55,
	g: 0.55,
	b: 0.56,
}

reflective : Vocabulary.Rgb
reflective = {
	r: 0.78,
	g: 0.8,
	b: 0.8,
}

leather : Vocabulary.Rgb
leather = {
	r: 0.2,
	g: 0.12,
	b: 0.06,
}

rubber : Vocabulary.Rgb
rubber = {
	r: 0.05,
	g: 0.05,
	b: 0.05,
}

glove : Vocabulary.Rgb
glove = {
	r: 0.5,
	g: 0.38,
	b: 0.22,
}

face_plate : Vocabulary.Rgb
face_plate = {
	r: 0.02,
	g: 0.02,
	b: 0.025,
}

tape_yellow : Vocabulary.Rgb
tape_yellow = {
	r: 0.75,
	g: 0.6,
	b: 0.05,
}

handle_wood : Vocabulary.Rgb
handle_wood = {
	r: 0.4,
	g: 0.26,
	b: 0.12,
}

# ── The robot, part by part ──

## The torso in its own frame, the pelvis at its origin: the hips, the
## vest over the chest with its reflective bands and open front, the broad
## shoulder yoke scuffed at both ends, the collar, the tool belt with its
## pouches, tape and hammer, and the company's emblem on the vest's back.
torso_draws : WorkRobot.Build -> List(Vocabulary.Draw)
torso_draws = |build| List.join([
	draws_in_material(
		[
			Room.block(
				{
					x: 0.0,
					y: 0.04,
					z: 0.0,
				},
				{
					x: 0.4,
					y: 0.2,
					z: 0.27,
				},
				build.trim,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.33,
					z: 0.163,
				},
				{
					x: 0.1,
					y: 0.34,
					z: 0.01,
				},
				build.paint,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.56,
					z: 0.0,
				},
				{
					x: 0.64,
					y: 0.13,
					z: 0.31,
				},
				build.paint,
			),
			Room.block(
				{
					x: 0.27,
					y: 0.625,
					z: 0.06,
				},
				{
					x: 0.08,
					y: 0.01,
					z: 0.12,
				},
				bare_steel,
			),
			Room.block(
				{
					x: -0.25,
					y: 0.58,
					z: 0.157,
				},
				{
					x: 0.09,
					y: 0.05,
					z: 0.005,
				},
				bare_steel,
			),
			Room.piece(
				Cylinder,
				{
					x: 0.0,
					y: 0.64,
					z: 0.0,
				},
				{
					x: 0.13,
					y: 0.06,
					z: 0.13,
				},
				Quat.identity,
				build.trim,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.12,
					z: 0.158,
				},
				{
					x: 0.07,
					y: 0.05,
					z: 0.01,
				},
				bare_steel,
			),
			Room.block(
				{
					x: 0.235,
					y: 0.12,
					z: -0.08,
				},
				{
					x: 0.04,
					y: 0.07,
					z: 0.07,
				},
				tape_yellow,
			),
			Room.block(
				{
					x: -0.245,
					y: 0.11,
					z: -0.07,
				},
				{
					x: 0.05,
					y: 0.04,
					z: 0.13,
				},
				bare_steel,
			),
		],
		painted,
	),
	draws_in_material(
		[
			Room.block(
				{
					x: 0.0,
					y: 0.33,
					z: 0.0,
				},
				{
					x: 0.52,
					y: 0.36,
					z: 0.33,
				},
				build.vest,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.12,
					z: 0.0,
				},
				{
					x: 0.44,
					y: 0.07,
					z: 0.31,
				},
				leather,
			),
			Room.block(
				{
					x: 0.21,
					y: 0.06,
					z: 0.09,
				},
				{
					x: 0.08,
					y: 0.13,
					z: 0.1,
				},
				leather,
			),
			Room.block(
				{
					x: -0.21,
					y: 0.06,
					z: 0.06,
				},
				{
					x: 0.08,
					y: 0.11,
					z: 0.12,
				},
				leather,
			),
			Room.rod(
				Cylinder,
				{
					x: -0.24,
					y: 0.1,
					z: -0.07,
				},
				{
					x: -0.25,
					y: -0.16,
					z: -0.06,
				},
				0.03,
				handle_wood,
			),
		],
		matte,
	),
	draws_in_material(
		[
			Room.block(
				{
					x: 0.0,
					y: 0.24,
					z: 0.0,
				},
				{
					x: 0.535,
					y: 0.035,
					z: 0.345,
				},
				reflective,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.41,
					z: 0.0,
				},
				{
					x: 0.535,
					y: 0.035,
					z: 0.345,
				},
				reflective,
			),
		],
		glossy,
	),
	Room.placed(
		{
			x: 0.0,
			y: 0.34,
			z: -0.166,
		},
		Quat.from_yaw(3.1415927),
		Camp.emblem_draws(0.15),
	),
])

## The head in its own frame, the top of the neck at its origin: the neck,
## a squared skull over a jaw, the dark face plate and the face's lights
## (brighter by `face_glow`), round ear housings, and the white hard hat with
## its brim, its ridge and the company's red stripe.
head_draws : WorkRobot.Build, F32 -> List(Vocabulary.Draw)
head_draws = |build, face_glow| {
	white = Camp.company_white
	ear = |side| Room.piece(
		Cylinder,
		{
			x: 0.13 * side,
			y: 0.14,
			z: 0.0,
		},
		{
			x: 0.08,
			y: 0.03,
			z: 0.08,
		},
		Quat.from_axis_angle(
			{
				x: 0.0,
				y: 0.0,
				z: 1.0,
			},
			1.5707964,
		),
		build.trim,
	)
	List.join([
		draws_in_material(
			[
				Room.piece(
					Cylinder,
					{
						x: 0.0,
						y: 0.02,
						z: 0.0,
					},
					{
						x: 0.09,
						y: 0.07,
						z: 0.09,
					},
					Quat.identity,
					build.trim,
				),
				Room.block(
					{
						x: 0.0,
						y: 0.15,
						z: 0.0,
					},
					{
						x: 0.25,
						y: 0.22,
						z: 0.26,
					},
					build.paint,
				),
				Room.block(
					{
						x: 0.0,
						y: 0.055,
						z: 0.02,
					},
					{
						x: 0.21,
						y: 0.05,
						z: 0.22,
					},
					build.trim,
				),
				ear(1.0),
				ear(-1.0),
			],
			painted,
		),
		draws_in_material(
			[
				Room.block(
					{
						x: 0.0,
						y: 0.135,
						z: 0.131,
					},
					{
						x: 0.21,
						y: 0.15,
						z: 0.012,
					},
					face_plate,
				),
				Room.piece(
					Sphere,
					{
						x: 0.0,
						y: 0.26,
						z: -0.005,
					},
					{
						x: 0.29,
						y: 0.16,
						z: 0.31,
					},
					Quat.identity,
					white,
				),
				Room.piece(
					Cylinder,
					{
						x: 0.0,
						y: 0.255,
						z: 0.025,
					},
					{
						x: 0.33,
						y: 0.016,
						z: 0.37,
					},
					Quat.identity,
					white,
				),
				Room.block(
					{
						x: 0.0,
						y: 0.335,
						z: -0.005,
					},
					{
						x: 0.04,
						y: 0.03,
						z: 0.25,
					},
					white,
				),
				Room.block(
					{
						x: 0.0,
						y: 0.29,
						z: 0.137,
					},
					{
						x: 0.1,
						y: 0.03,
						z: 0.012,
					},
					Camp.company_red,
				),
			],
			glossy,
		),
		face_lights(build, face_glow),
	])
}

## The face's lights, on the face plate: for a grille, two slit eyes and a
## wide mouth that brightens by `face_glow`; for eyes, two round lamps; for
## a visor, one strip and a faint mouth slot under it.
face_lights : WorkRobot.Build, F32 -> List(Vocabulary.Draw)
face_lights = |build, face_glow| {
	lit = |{ shape, at, size, share }| Room.lamp_glow(
		shape,
		at,
		size,
		Quat.identity,
		Room.scale(build.glow, share),
	)
	match build.face {
		Grille => [
			lit({
				shape: Cube,
				at: {
					x: 0.055,
					y: 0.165,
					z: 0.138,
				},
				size: {
					x: 0.045,
					y: 0.022,
					z: 0.01,
				},
				share: 1.0,
			}),
			lit({
				shape: Cube,
				at: {
					x: -0.055,
					y: 0.165,
					z: 0.138,
				},
				size: {
					x: 0.045,
					y: 0.022,
					z: 0.01,
				},
				share: 1.0,
			}),
			lit({
				shape: Cube,
				at: {
					x: 0.0,
					y: 0.09,
					z: 0.138,
				},
				size: {
					x: 0.13,
					y: 0.03,
					z: 0.01,
				},
				share: 0.5 * face_glow,
			}),
		]
		Eyes => [
			lit({
				shape: Sphere,
				at: {
					x: 0.055,
					y: 0.155,
					z: 0.134,
				},
				size: {
					x: 0.05,
					y: 0.05,
					z: 0.03,
				},
				share: face_glow,
			}),
			lit({
				shape: Sphere,
				at: {
					x: -0.055,
					y: 0.155,
					z: 0.134,
				},
				size: {
					x: 0.05,
					y: 0.05,
					z: 0.03,
				},
				share: face_glow,
			}),
		]
		Visor => [
			lit({
				shape: Cube,
				at: {
					x: 0.0,
					y: 0.16,
					z: 0.138,
				},
				size: {
					x: 0.18,
					y: 0.035,
					z: 0.01,
				},
				share: face_glow,
			}),
			lit({
				shape: Cube,
				at: {
					x: 0.0,
					y: 0.09,
					z: 0.138,
				},
				size: {
					x: 0.08,
					y: 0.012,
					z: 0.01,
				},
				share: 0.3 * face_glow,
			}),
		]
	}
}

## An arm from the shoulder at `from` to the hand at `to` on `side`: the
## shoulder's ball, the upper arm, the elbow (bent out and back), the
## forearm and a work glove along it.
arm_draws : WorkRobot.Build,
{
	from : Vocabulary.Vec3,
	to : Vocabulary.Vec3,
	side : Side,
} -> List(Vocabulary.Draw)
arm_draws = |build, { from, to, side }| {
	{ joint, end } = bend({
		from,
		to,
		bone: arm_bone,
		pole: {
			x: 0.7 * sign(side),
			y: -0.4,
			z: -0.6,
		},
	})
	toward = Vec3.normalize(Vec3.sub(end, joint))
	palm = Vec3.add(end, Vec3.scale(toward, 0.04))
	List.join([
		draws_in_material(
			[
				Room.piece(
					Sphere,
					from,
					{
						x: 0.17,
						y: 0.16,
						z: 0.17,
					},
					Quat.identity,
					build.paint,
				),
				Room.rod(Cylinder, from, joint, 0.11, build.paint),
				Room.piece(
					Sphere,
					joint,
					{
						x: 0.115,
						y: 0.115,
						z: 0.115,
					},
					Quat.identity,
					build.trim,
				),
				Room.rod(Cylinder, joint, end, 0.1, build.paint),
			],
			painted,
		),
		draws_in_material(
			[
				Room.piece(
					Cube,
					palm,
					{
						x: 0.11,
						y: 0.13,
						z: 0.08,
					},
					Quat.between(up_axis, toward),
					glove,
				),
			],
			matte,
		),
	])
}

## A leg from the hip at `from` to the ankle at `to` on `side`: the thigh,
## the knee (bent forward) with its rubber pad, the shin and a heavy boot.
leg_draws : WorkRobot.Build,
{
	from : Vocabulary.Vec3,
	to : Vocabulary.Vec3,
	side : Side,
} -> List(Vocabulary.Draw)
leg_draws = |build, { from, to, side }| {
	{ joint, end } = bend({
		from,
		to,
		bone: leg_bone,
		pole: {
			x: 0.12 * sign(side),
			y: 0.0,
			z: 1.0,
		},
	})
	List.join([
		draws_in_material(
			[
				Room.rod(Cylinder, from, joint, 0.14, build.paint),
				Room.piece(
					Sphere,
					joint,
					{
						x: 0.13,
						y: 0.13,
						z: 0.13,
					},
					Quat.identity,
					build.trim,
				),
				Room.rod(Cylinder, joint, end, 0.12, build.paint),
			],
			painted,
		),
		draws_in_material(
			[
				Room.block(
					Vec3.add(
						joint,
						{
							x: 0.0,
							y: -0.02,
							z: 0.06,
						},
					),
					{
						x: 0.13,
						y: 0.14,
						z: 0.05,
					},
					rubber,
				),
				Room.block(
					Vec3.add(
						end,
						{
							x: 0.0,
							y: -0.04,
							z: 0.05,
						},
					),
					{
						x: 0.16,
						y: 0.11,
						z: 0.28,
					},
					rubber,
				),
			],
			matte,
		),
	])
}

## A pose standing at ease, and a plain build, for the tests.
standing : WorkRobot.Pose
standing = {
	pelvis: {
		x: 0.0,
		y: 0.95,
		z: 0.0,
	},
	stoop: 0.0,
	head: { yaw: 0.0, pitch: 0.0 },
	hands: {
		left: {
			x: 0.33,
			y: 0.4,
			z: 0.05,
		},
		right: {
			x: -0.33,
			y: 0.4,
			z: 0.05,
		},
	},
	feet: {
		left: {
			x: 0.15,
			y: 0.09,
			z: 0.0,
		},
		right: {
			x: -0.15,
			y: 0.09,
			z: 0.0,
		},
	},
	face_glow: 1.0,
}

plain_build : WorkRobot.Build
plain_build = {
	paint: bare_steel,
	trim: rubber,
	vest: reflective,
	face: Eyes,
	glow: reflective,
}

# A limb that can reach bends at a joint each bone's length from both ends;
# one asked to reach too far stops short, straight.
expect {
	{ joint, end } = bend({
		from: {
			x: 0.0,
			y: 1.0,
			z: 0.0,
		},
		to: {
			x: 0.0,
			y: 0.3,
			z: 0.0,
		},
		bone: 0.45,
		pole: {
			x: 0.0,
			y: 0.0,
			z: 1.0,
		},
	})
	upper = Vec3.length(
		Vec3.sub(
			joint,
			{
				x: 0.0,
				y: 1.0,
				z: 0.0,
			},
		),
	)
	lower = Vec3.length(Vec3.sub(end, joint))
	bones_kept = (upper - 0.45).abs() < 0.001 and (lower - 0.45).abs() < 0.001
	bones_kept and joint.z > 0.0 and (end.y - 0.3).abs() < 0.001
}

expect {
	{ end, .. } = bend({
		from: {
			x: 0.0,
			y: 0.0,
			z: 0.0,
		},
		to: {
			x: 0.0,
			y: 2.0,
			z: 0.0,
		},
		bone: 0.5,
		pole: {
			x: 1.0,
			y: 0.0,
			z: 0.0,
		},
	})
	(end.y - 0.99).abs() < 0.001
}

# Standing at ease, the robot stands about 1.9 m to the top of its hard hat,
# a big worker, and its boots are on the ground.
expect {
	draws = WorkRobot.parts(plain_build, standing)
	top = draws.map(|draw| draw.pos.y + 0.5 * draw.scale.y).fold(0.0, F32.max)
	bottom = draws.map(|draw| draw.pos.y - 0.5 * draw.scale.y).fold(10.0, F32.min)
	top > 1.85 and top < 2.0 and bottom.abs() < 0.01
}

# The mouth is under the face, and rises as the head tips back.
expect {
	ahead = WorkRobot.mouth(standing)
	tipped = WorkRobot.mouth({ ..standing, head: { yaw: 0.0, pitch: -0.5 } })
	ahead.z > 0.1 and ahead.y > 1.6 and tipped.y > ahead.y
}
