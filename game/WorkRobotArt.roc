import Camp
import Room
import WorkRobot
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## How a worker robot of the tower crew looks (WorkRobot.roc holds its pose
## and skeleton). A modern machine in the line of the Roost's late model:
## lean and muscular, very humanoid, in smooth enamelled paint. A V of a
## chest over a narrow waist, rounded deltoids, biceps and forearms that
## swell along the bone, ball joints at the elbows and knees, long thighs
## and calves, rounded boots and gloved hands; a smooth head with a dark
## visor and two bright eyes, which read from the road. Dressed for work: a
## hi-vis vest with two reflective bands and the company's emblem on its
## back, a tool belt with pouches, a tape and a hammer, rubber knee pads, a
## white hard hat with the company's red stripe, and paint scuffed to bare
## steel on one shoulder.
WorkRobotArt := [].{

	## The robot built by `build`, in `pose`, in its own frame.
	parts : WorkRobot.Build, WorkRobot.Pose -> List(Vocabulary.Draw)
	parts = |build, pose| List.join([
		Room.placed(pose.pelvis, WorkRobot.lean(pose), torso_draws(build)),
		Room.placed(WorkRobot.on_torso(pose, WorkRobot.neck_top), WorkRobot.head_turn(pose), head_draws(build, pose.face_glow)),
		arm_draws(build, { from: WorkRobot.on_torso(pose, WorkRobot.shoulder(Left)), to: pose.hands.left, side: Left }),
		arm_draws(build, { from: WorkRobot.on_torso(pose, WorkRobot.shoulder(Right)), to: pose.hands.right, side: Right }),
		leg_draws(build, { from: WorkRobot.on_torso(pose, WorkRobot.hip(Left)), to: pose.feet.left, side: Left }),
		leg_draws(build, { from: WorkRobot.on_torso(pose, WorkRobot.hip(Right)), to: pose.feet.right, side: Right }),
	])
}

up_axis : Vocabulary.Vec3
up_axis = { x: 0.0, y: 1.0, z: 0.0 }

# ── The materials and colours every robot of the crew shares ──

## Enamelled steel, smooth and a little metallic, as the late model's; the
## dark joints a satin; cloth, rubber and leather matte; and the glossy
## visor, hard hat and reflective bands.
enamel : Material.Override
enamel = { ..Material.default, properties: [Metallic(0.5), Roughness(0.32)] }

satin : Material.Override
satin = { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] }

matte : Material.Override
matte = { ..Material.default, properties: [Roughness(0.9)] }

glossy : Material.Override
glossy = { ..Material.default, properties: [Roughness(0.2)] }

## The same draws, all in `material`.
in_material : List(Vocabulary.Draw), Material.Override -> List(Vocabulary.Draw)
in_material = |draws, material| draws.map(|draw| { ..draw, material })

bare_steel : Vocabulary.Rgb
bare_steel = { r: 0.55, g: 0.55, b: 0.56 }

reflective : Vocabulary.Rgb
reflective = { r: 0.78, g: 0.8, b: 0.8 }

leather : Vocabulary.Rgb
leather = { r: 0.2, g: 0.12, b: 0.06 }

rubber : Vocabulary.Rgb
rubber = { r: 0.05, g: 0.05, b: 0.05 }

glove : Vocabulary.Rgb
glove = { r: 0.5, g: 0.38, b: 0.22 }

visor_black : Vocabulary.Rgb
visor_black = { r: 0.01, g: 0.01, b: 0.012 }

tape_yellow : Vocabulary.Rgb
tape_yellow = { r: 0.75, g: 0.6, b: 0.05 }

handle_wood : Vocabulary.Rgb
handle_wood = { r: 0.4, g: 0.26, b: 0.12 }

## A rounded part along a bone: an ellipsoid `across` thick and `long`
## long, its middle `share` of the way from `a` to `b`, nudged by `nudge`.
swell : { a : Vocabulary.Vec3, b : Vocabulary.Vec3, share : F32, across : F32, long : F32, nudge : Vocabulary.Vec3 }, Vocabulary.Rgb -> Vocabulary.Draw
swell = |{ a, b, share, across, long, nudge }, colour| {
	along = Vec3.normalize(Vec3.sub(b, a))
	Room.piece(Sphere, Vec3.add(Vec3.lerp(a, b, share), nudge), { x: across, y: long, z: across }, Quat.between(up_axis, along), colour)
}

no_nudge : Vocabulary.Vec3
no_nudge = { x: 0.0, y: 0.0, z: 0.0 }

# ── The robot, part by part ──

## The torso in its own frame, the pelvis at its origin: a rounded pelvis,
## a narrow waist, a broad chest with the muscles of the breast and back,
## the vest over it with its reflective bands and open front, the tool belt
## with its pouches, tape and hammer, the bare steel where the paint has
## worn, and the company's emblem on the vest's back.
torso_draws : WorkRobot.Build -> List(Vocabulary.Draw)
torso_draws = |build| List.join([
	in_material(
		[
			Room.piece(Sphere, { x: 0.0, y: 0.02, z: 0.0 }, { x: 0.29, y: 0.18, z: 0.21 }, Quat.identity, build.trim),
			Room.piece(Cylinder, { x: 0.0, y: 0.2, z: 0.0 }, { x: 0.2, y: 0.24, z: 0.16 }, Quat.identity, build.trim),
			Room.piece(Cylinder, { x: 0.0, y: 0.62, z: 0.0 }, { x: 0.09, y: 0.1, z: 0.09 }, Quat.identity, build.trim),
		],
		satin,
	),
	in_material(
		[
			Room.piece(Sphere, { x: 0.0, y: 0.42, z: 0.0 }, { x: 0.44, y: 0.34, z: 0.26 }, Quat.identity, build.paint),
			Room.piece(Sphere, { x: 0.0, y: 0.53, z: -0.02 }, { x: 0.42, y: 0.13, z: 0.22 }, Quat.identity, build.paint),
			Room.piece(Sphere, { x: 0.075, y: 0.47, z: 0.07 }, { x: 0.17, y: 0.14, z: 0.13 }, Quat.identity, build.paint),
			Room.piece(Sphere, { x: -0.075, y: 0.47, z: 0.07 }, { x: 0.17, y: 0.14, z: 0.13 }, Quat.identity, build.paint),
			Room.piece(Sphere, { x: 0.0, y: 0.3, z: 0.03 }, { x: 0.17, y: 0.16, z: 0.15 }, Quat.identity, build.paint),
			Room.piece(Sphere, { x: 0.215, y: 0.595, z: 0.02 }, { x: 0.07, y: 0.025, z: 0.08 }, Quat.identity, bare_steel),
		],
		enamel,
	),
	in_material(
		[
			Room.piece(Cylinder, { x: 0.0, y: 0.36, z: 0.0 }, { x: 0.46, y: 0.24, z: 0.3 }, Quat.identity, build.vest),
			Room.piece(Cylinder, { x: 0.0, y: 0.12, z: 0.0 }, { x: 0.25, y: 0.06, z: 0.2 }, Quat.identity, leather),
			Room.block({ x: 0.13, y: 0.07, z: 0.07 }, { x: 0.06, y: 0.1, z: 0.08 }, leather),
			Room.block({ x: -0.13, y: 0.07, z: 0.05 }, { x: 0.06, y: 0.09, z: 0.09 }, leather),
			Room.rod(Cylinder, { x: -0.15, y: 0.1, z: -0.05 }, { x: -0.16, y: -0.13, z: -0.04 }, 0.025, handle_wood),
		],
		matte,
	),
	in_material(
		[
			Room.piece(Cylinder, { x: 0.0, y: 0.3, z: 0.0 }, { x: 0.47, y: 0.03, z: 0.31 }, Quat.identity, reflective),
			Room.piece(Cylinder, { x: 0.0, y: 0.42, z: 0.0 }, { x: 0.47, y: 0.03, z: 0.31 }, Quat.identity, reflective),
			Room.block({ x: 0.0, y: 0.36, z: 0.152 }, { x: 0.06, y: 0.25, z: 0.01 }, build.paint),
		],
		glossy,
	),
	in_material(
		[
			Room.block({ x: -0.15, y: 0.11, z: -0.06 }, { x: 0.04, y: 0.03, z: 0.1 }, bare_steel),
			Room.piece(Cylinder, { x: 0.15, y: 0.1, z: -0.06 }, { x: 0.06, y: 0.035, z: 0.06 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 1.5707964), tape_yellow),
		],
		enamel,
	),
	Room.placed({ x: 0.0, y: 0.37, z: -0.155 }, Quat.from_yaw(3.1415927), Camp.emblem_draws(0.13)),
])

## The head in its own frame, the top of the neck at its origin: a smooth
## skull over a narrower jaw, the dark visor and the eyes in it (brighter by
## `face_glow`), audio pods for ears, and the white hard hat with its brim,
## its ridge and the company's red stripe.
head_draws : WorkRobot.Build, F32 -> List(Vocabulary.Draw)
head_draws = |build, face_glow| {
	white = Camp.company_white
	pod = |side| Room.piece(Cylinder, { x: 0.1 * side, y: 0.13, z: 0.0 }, { x: 0.06, y: 0.025, z: 0.06 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 1.5707964), build.trim)
	List.join([
		in_material(
			[
				Room.piece(Sphere, { x: 0.0, y: 0.135, z: 0.0 }, { x: 0.19, y: 0.23, z: 0.21 }, Quat.identity, build.paint),
				Room.piece(Sphere, { x: 0.0, y: 0.075, z: 0.025 }, { x: 0.15, y: 0.11, z: 0.17 }, Quat.identity, build.paint),
			],
			enamel,
		),
		in_material([pod(1.0), pod(-1.0)], satin),
		in_material(
			[
				Room.piece(Sphere, { x: 0.0, y: 0.15, z: 0.04 }, { x: 0.17, y: 0.08, z: 0.16 }, Quat.identity, visor_black),
				Room.piece(Sphere, { x: 0.0, y: 0.25, z: -0.005 }, { x: 0.24, y: 0.14, z: 0.26 }, Quat.identity, white),
				Room.piece(Cylinder, { x: 0.0, y: 0.235, z: 0.02 }, { x: 0.28, y: 0.014, z: 0.31 }, Quat.identity, white),
				Room.block({ x: 0.0, y: 0.32, z: -0.005 }, { x: 0.035, y: 0.025, z: 0.22 }, white),
				Room.block({ x: 0.0, y: 0.275, z: 0.118 }, { x: 0.09, y: 0.028, z: 0.012 }, Camp.company_red),
			],
			glossy,
		),
		face_lights(build, face_glow),
	])
}

## The face's lights in the visor: two eyes, bright enough to bloom so they
## read from the road; for a grille, round eyes over a mouth that brightens
## by `face_glow`; for eyes, two round eyes; for a visor, two wide ovals.
face_lights : WorkRobot.Build, F32 -> List(Vocabulary.Draw)
face_lights = |build, face_glow| {
	eye = |{ side, size }| Room.lamp_glow(Sphere, { x: 0.042 * side, y: 0.155, z: 0.116 }, size, Quat.identity, Room.scale(build.glow, eye_bright * face_glow))
	round = { x: 0.05, y: 0.05, z: 0.022 }
	oval = { x: 0.062, y: 0.036, z: 0.022 }
	match build.face {
		Grille => [
			eye({ side: 1.0, size: round }),
			eye({ side: -1.0, size: round }),
			Room.lamp_glow(Cube, { x: 0.0, y: 0.087, z: 0.11 }, { x: 0.07, y: 0.018, z: 0.01 }, Quat.identity, Room.scale(build.glow, 0.35 * face_glow)),
		]
		Eyes => [eye({ side: 1.0, size: round }), eye({ side: -1.0, size: round })]
		Visor => [eye({ side: 1.0, size: oval }), eye({ side: -1.0, size: oval })]
	}
}

## How much brighter than its `glow` a robot's eyes burn, so they bloom.
eye_bright : F32
eye_bright = 4.0

## An arm from the shoulder at `from` to the hand at `to` on `side`: the
## deltoid, the upper arm and its biceps, the elbow (bent out and back), the
## forearm swelling below the elbow, and a work glove on the hand.
arm_draws : WorkRobot.Build, { from : Vocabulary.Vec3, to : Vocabulary.Vec3, side : WorkRobot.Side } -> List(Vocabulary.Draw)
arm_draws = |build, { from, to, side }| {
	{ joint, end } = WorkRobot.bend({ from, to, bone: WorkRobot.arm_bone, pole: { x: 0.7 * WorkRobot.sign(side), y: -0.4, z: -0.6 } })
	toward = Vec3.normalize(Vec3.sub(end, joint))
	palm = Vec3.add(end, Vec3.scale(toward, 0.045))
	List.join([
		in_material(
			[
				Room.piece(Sphere, from, { x: 0.15, y: 0.14, z: 0.15 }, Quat.identity, build.paint),
				Room.rod(Cylinder, from, joint, 0.075, build.paint),
				swell({ a: from, b: joint, share: 0.45, across: 0.1, long: 0.2, nudge: no_nudge }, build.paint),
				Room.rod(Cylinder, joint, end, 0.065, build.paint),
				swell({ a: joint, b: end, share: 0.3, across: 0.085, long: 0.17, nudge: no_nudge }, build.paint),
			],
			enamel,
		),
		in_material([Room.piece(Sphere, joint, { x: 0.075, y: 0.075, z: 0.075 }, Quat.identity, build.trim)], satin),
		in_material([Room.piece(Sphere, palm, { x: 0.085, y: 0.11, z: 0.065 }, Quat.between(up_axis, toward), glove)], matte),
	])
}

## A leg from the hip at `from` to the ankle at `to` on `side`: the thigh
## and its quadriceps, the knee (bent forward) with its rubber pad, the shin
## and its calf, and a rounded work boot.
leg_draws : WorkRobot.Build, { from : Vocabulary.Vec3, to : Vocabulary.Vec3, side : WorkRobot.Side } -> List(Vocabulary.Draw)
leg_draws = |build, { from, to, side }| {
	{ joint, end } = WorkRobot.bend({ from, to, bone: WorkRobot.leg_bone, pole: { x: 0.12 * WorkRobot.sign(side), y: 0.0, z: 1.0 } })
	behind = { x: 0.0, y: 0.0, z: -0.02 }
	List.join([
		in_material(
			[
				Room.rod(Cylinder, from, joint, 0.1, build.paint),
				swell({ a: from, b: joint, share: 0.45, across: 0.13, long: 0.3, nudge: no_nudge }, build.paint),
				Room.rod(Cylinder, joint, end, 0.075, build.paint),
				swell({ a: joint, b: end, share: 0.32, across: 0.1, long: 0.22, nudge: behind }, build.paint),
			],
			enamel,
		),
		in_material([Room.piece(Sphere, joint, { x: 0.09, y: 0.09, z: 0.09 }, Quat.identity, build.trim)], satin),
		in_material(
			[
				Room.piece(Sphere, Vec3.add(joint, { x: 0.0, y: -0.01, z: 0.045 }), { x: 0.1, y: 0.12, z: 0.05 }, Quat.identity, rubber),
				Room.piece(Cylinder, Vec3.add(end, { x: 0.0, y: 0.01, z: 0.0 }), { x: 0.1, y: 0.08, z: 0.1 }, Quat.identity, rubber),
				Room.piece(Sphere, Vec3.add(end, { x: 0.0, y: -0.04, z: 0.05 }), { x: 0.12, y: 0.1, z: 0.25 }, Quat.identity, rubber),
			],
			matte,
		),
	])
}

## A plain build, for the tests.
plain_build : WorkRobot.Build
plain_build = { paint: bare_steel, trim: rubber, vest: reflective, face: Eyes, glow: reflective }

# Standing at ease, the robot stands about 1.85 m to the top of its hard
# hat (its crew place grows it), and its boots are on the ground.
expect {
	draws = WorkRobotArt.parts(plain_build, WorkRobot.standing)
	top = draws.map(|draw| draw.pos.y + 0.5 * draw.scale.y).fold(0.0, F32.max)
	bottom = draws.map(|draw| draw.pos.y - 0.5 * draw.scale.y).fold(10.0, F32.min)
	top > 1.8 and top < 1.95 and bottom.abs() < 0.02
}

# Every face has two eyes, lit.
expect [Grille, Eyes, Visor].all(|face| face_lights({ ..plain_build, face }, 1.0).len() >= 2)
