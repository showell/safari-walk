import linalg.Quat
import linalg.Vec3
import pf.Vocabulary

## A worker robot of the radio company's tower crew: a modern machine, lean
## and muscular and very humanoid, in the line of the Roost's late model,
## dressed for a day on the towers (WorkRobotArt.roc draws it).
##
## A robot is drawn from a `Pose` in its own frame: where its pelvis is, how
## far its torso leans, where its head looks, and where its hands and feet
## are. The elbows and knees are worked out from those (`bend`), so a
## caller moves a robot by its hands and feet alone, as a puppeteer would.
## This module holds the pose and the skeleton it hangs on; how each part
## looks is WorkRobotArt's.
WorkRobot := [].{

	## How one robot is built: its body's `paint`, the darker `trim` of its
	## joints and waist, its `vest`'s hi-vis colour, its `face`, and the
	## `glow` of its eyes.
	Build : {
		paint : Vocabulary.Rgb,
		trim : Vocabulary.Rgb,
		vest : Vocabulary.Rgb,
		face : Face,
		glow : Vocabulary.Rgb,
	}

	## The crew's three faces, each with two eyes that read from the road:
	## round eyes over a grille of a mouth, round eyes alone, or two oval
	## eyes in a visor band.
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

	## A side of the body: the robot's left is +x in its own frame.
	Side : [Left, Right]

	sign : Side -> F32
	sign = |side| match side {
		Left => 1.0
		Right => -1.0
	}

	## The top of the neck, the shoulders and the hips, in the torso's frame
	## (the pelvis at its origin).
	neck_top : Vocabulary.Vec3
	neck_top = { x: 0.0, y: 0.66, z: 0.0 }

	shoulder : Side -> Vocabulary.Vec3
	shoulder = |side| { x: 0.25 * WorkRobot.sign(side), y: 0.53, z: 0.0 }

	hip : Side -> Vocabulary.Vec3
	hip = |side| { x: 0.11 * WorkRobot.sign(side), y: -0.02, z: 0.0 }

	## How long each bone of an arm is, shoulder to elbow and elbow to wrist,
	## and each of a leg, hip to knee and knee to ankle.
	arm_bone : F32
	arm_bone = 0.32

	leg_bone : F32
	leg_bone = 0.44

	## The torso's lean, about its left-right axis.
	lean : WorkRobot.Pose -> Quat.Quat
	lean = |pose| Quat.from_axis_angle(x_axis, pose.stoop)

	## The head's turn: the torso's lean, then its yaw, then its pitch.
	head_turn : WorkRobot.Pose -> Quat.Quat
	head_turn = |pose| {
		look = Quat.mul(Quat.from_yaw(pose.head.yaw), Quat.from_axis_angle(x_axis, pose.head.pitch))
		Quat.mul(WorkRobot.lean(pose), look)
	}

	## Where a point of the torso's frame is in the robot's.
	on_torso : WorkRobot.Pose, Vocabulary.Vec3 -> Vocabulary.Vec3
	on_torso = |pose, local| Vec3.add(pose.pelvis, Quat.rotate(local, WorkRobot.lean(pose)))

	## Where the robot's mouth is in `pose`, in its own frame: under its
	## eyes, where a bottle's neck goes.
	mouth : WorkRobot.Pose -> Vocabulary.Vec3
	mouth = |pose| Vec3.add(WorkRobot.on_torso(pose, WorkRobot.neck_top), Quat.rotate(mouth_on_head, WorkRobot.head_turn(pose)))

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

	## A pose standing at ease, for tests and a first look.
	standing : WorkRobot.Pose
	standing = {
		pelvis: { x: 0.0, y: 0.95, z: 0.0 },
		stoop: 0.0,
		head: { yaw: 0.0, pitch: 0.0 },
		hands: { left: { x: 0.3, y: 0.4, z: 0.05 }, right: { x: -0.3, y: 0.4, z: 0.05 } },
		feet: { left: { x: 0.13, y: 0.09, z: 0.0 }, right: { x: -0.13, y: 0.09, z: 0.0 } },
		face_glow: 1.0,
	}
}

x_axis : Vocabulary.Vec3
x_axis = { x: 1.0, y: 0.0, z: 0.0 }

## The mouth, in the head's frame (the top of the neck at its origin).
mouth_on_head : Vocabulary.Vec3
mouth_on_head = { x: 0.0, y: 0.09, z: 0.13 }

# A limb that can reach bends at a joint each bone's length from both ends;
# one asked to reach too far stops short, straight.
expect {
	from = { x: 0.0, y: 1.0, z: 0.0 }
	{ joint, end } = WorkRobot.bend({ from, to: { x: 0.0, y: 0.3, z: 0.0 }, bone: 0.45, pole: { x: 0.0, y: 0.0, z: 1.0 } })
	upper = Vec3.length(Vec3.sub(joint, from))
	lower = Vec3.length(Vec3.sub(end, joint))
	bones_kept = (upper - 0.45).abs() < 0.001 and (lower - 0.45).abs() < 0.001
	bones_kept and joint.z > 0.0 and (end.y - 0.3).abs() < 0.001
}

expect {
	{ end, .. } = WorkRobot.bend({ from: { x: 0.0, y: 0.0, z: 0.0 }, to: { x: 0.0, y: 2.0, z: 0.0 }, bone: 0.5, pole: { x: 1.0, y: 0.0, z: 0.0 } })
	(end.y - 0.99).abs() < 0.001
}

# The mouth is in front of the face, and rises as the head tips back.
expect {
	ahead = WorkRobot.mouth(WorkRobot.standing)
	tipped = WorkRobot.mouth({ ..WorkRobot.standing, head: { yaw: 0.0, pitch: -0.5 } })
	ahead.z > 0.1 and ahead.y > 1.6 and tipped.y > ahead.y
}
