import MenacingRobot
import Room
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## How the Roost's late model and its make look: a humanoid in smooth dark
## gunmetal, a capsule of a torso on a rounded pelvis, heavy rounded
## shoulders, cylinders for the upper and lower arms and legs, ball joints at
## the elbows and knees, and a head on a neck with a dark visor and two
## narrow red eyes slanted into a scowl, as thin and hot as a laser's line.
## How its head moves is MenacingRobot.roc's; where each sits is Roost.roc's.
GunmetalRobotArt := [].{

	## The make built in its own frame, grown `size` times, set on `seat` and
	## turned by `frame`; its head turned, tipped and rolled by `look`, its
	## eyes narrowed and brightened by `look.glare`; its forearms on a card
	## table, or one on the bar's counter and the other hand up with a
	## cigarette.
	draws : { seat : Vocabulary.Vec3, frame : Quat.Quat, size : F32, look : MenacingRobot.Look, arms : [OnTable, Smoking] } -> List(Vocabulary.Draw)
	draws = |{ seat, frame, size, look, arms }| {
		gunmetal = { r: 0.2, g: 0.21, b: 0.24 }
		joint = { r: 0.05, g: 0.05, b: 0.06 }
		sleek = { ..Material.default, properties: [Metallic(0.9), Roughness(0.24)] }
		satin = { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] }
		# The joints, the hands, the feet and the visor are too small to cast a
		# shadow worth its triangles.
		ball = |pos, across| Room.no_shadow({ ..Room.piece(Sphere, pos, { x: across, y: across, z: across }, Quat.identity, joint), material: satin })
		limb = |a, b, width| { ..Room.rod(Cylinder, a, b, width, gunmetal), material: sleek }
		shoulder = |side| { x: 0.25 * side, y: 1.13, z: -0.03 }
		elbow = |side| match arms {
			OnTable => { x: 0.3 * side, y: 0.78, z: 0.12 }
			Smoking => if (side > 0.0) { x: 0.3, y: 0.92, z: 0.2 } else { x: -0.3, y: 0.82, z: 0.18 }
		}
		wrist = |side| match arms {
			OnTable => { x: 0.14 * side, y: 0.58, z: 0.47 }
			Smoking => if (side > 0.0) Vec3.add(GunmetalRobotArt.cigarette, { x: 0.02, y: -0.06, z: -0.1 }) else { x: -0.14, y: 0.88, z: 0.48 }
		}
		hip = |side| { x: 0.11 * side, y: 0.6, z: 0.0 }
		knee = |side| { x: 0.13 * side, y: 0.6, z: 0.4 }
		ankle = |side| { x: 0.13 * side, y: 0.08, z: 0.43 }
		arm = |side| [
			{ ..Room.piece(Sphere, shoulder(side), { x: 0.17, y: 0.15, z: 0.17 }, Quat.identity, gunmetal), material: sleek },
			limb(shoulder(side), elbow(side), 0.09),
			ball(elbow(side), 0.1),
			limb(elbow(side), wrist(side), 0.08),
			Room.no_shadow({ ..Room.piece(Sphere, Vec3.add(wrist(side), { x: -0.02 * side, y: -0.01, z: 0.05 }), { x: 0.08, y: 0.06, z: 0.11 }, Quat.identity, gunmetal), material: sleek }),
		]
		leg = |side| [
			limb(hip(side), knee(side), 0.12),
			ball(knee(side), 0.12),
			limb(knee(side), ankle(side), 0.095),
			Room.no_shadow({ ..Room.piece(Sphere, Vec3.add(ankle(side), { x: 0.0, y: -0.04, z: 0.06 }), { x: 0.11, y: 0.06, z: 0.21 }, Quat.identity, gunmetal), material: sleek }),
		]
		body = [
			{ ..Room.piece(Sphere, { x: 0.0, y: 0.64, z: -0.02 }, { x: 0.38, y: 0.18, z: 0.28 }, Quat.identity, gunmetal), material: sleek },
			{ ..Room.piece(Cylinder, { x: 0.0, y: 0.92, z: -0.03 }, { x: 0.4, y: 0.42, z: 0.26 }, Quat.identity, gunmetal), material: sleek },
			{ ..Room.piece(Sphere, { x: 0.0, y: 1.13, z: -0.03 }, { x: 0.46, y: 0.18, z: 0.26 }, Quat.identity, gunmetal), material: sleek },
			{ ..Room.piece(Cylinder, { x: 0.0, y: 1.25, z: -0.03 }, { x: 0.08, y: 0.14, z: 0.08 }, Quat.identity, joint), material: satin },
		]
		# The head in its own frame, the top of the neck at its origin.
		head = [
			{ ..Room.piece(Sphere, { x: 0.0, y: 0.14, z: 0.0 }, { x: 0.2, y: 0.25, z: 0.22 }, Quat.identity, gunmetal), material: sleek },
			Room.no_shadow({ ..Room.piece(Sphere, { x: 0.0, y: 0.16, z: 0.045 }, { x: 0.18, y: 0.075, z: 0.16 }, Quat.identity, { r: 0.01, g: 0.01, b: 0.012 }), material: visor }),
			eye(1.0, look.glare),
			eye(-1.0, look.glare),
		]
		tilt = Quat.mul(Quat.from_yaw(look.yaw), Quat.mul(Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, look.pitch), Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, look.tilt)))
		turned = Room.placed(GunmetalRobotArt.neck, tilt, head)
		smoke = match arms {
			OnTable => []
			Smoking => [Room.lamp_glow(Sphere, GunmetalRobotArt.cigarette, { x: 0.02, y: 0.02, z: 0.02 }, Quat.identity, { r: 6.0, g: 1.4, b: 0.25 })]
		}
		Room.placed(seat, frame, Room.grown(size, List.join([body, arm(1.0), arm(-1.0), leg(1.0), leg(-1.0), turned, smoke])))
	}

	## Where the smoking robot's cigarette glows, in its frame before it is
	## grown: in the raised hand, in front of its visor.
	cigarette : Vocabulary.Vec3
	cigarette = { x: 0.06, y: 1.42, z: 0.26 }

	## The top of the neck in the make's frame, before it is grown: the head
	## turns about it.
	neck : Vocabulary.Vec3
	neck = { x: 0.0, y: 1.31, z: -0.03 }
}

## One red eye on the side `side` (+1 the robot's left), a thin slit slanted
## into the scowl. At rest it glows a deep laser red, enough to bloom a
## little; as the robot glares (`glare` from 0 to 1) it narrows by a third
## and burns half again as bright. It stays far under the blue-white eyes'
## old glow, whose bloom haloed the whole head.
eye : F32, F32 -> Vocabulary.Draw
eye = |side, glare| {
	glow = Room.scale(laser_red, 1.0 + 0.5 * glare)
	Room.lamp_glow(Cube, { x: 0.042 * side, y: 0.163, z: 0.118 }, { x: 0.052, y: 0.014 * (1.0 - 0.35 * glare), z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 0.22 * side), glow)
}

laser_red : Vocabulary.Rgb
laser_red = { r: 3.2, g: 0.12, b: 0.06 }

## The visor: near black and glossy.
visor : Material.Override
visor = { ..Material.default, properties: [Roughness(0.15)] }
