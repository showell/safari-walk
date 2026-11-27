import Room
import linalg.Quat
import pf.Vocabulary

## The late model at the card table sizes up the walker coming in: it turns,
## stares him down with narrowed red eyes, decides he is harmless, and turns
## back to its cards. GunmetalRobotArt draws it; Roost.roc seats it.
MenacingRobot := [].{

	Look : { share : F32, yaw : F32, pitch : F32, tilt : F32, glare : F32 }

	look : { eye : Vocabulary.Vec3, since_cut : F32, neck : Vocabulary.Vec3, frame : Quat.Quat, rest_pitch : F32 } -> MenacingRobot.Look
	look = |{ eye, since_cut, neck, frame, rest_pitch }| {
		t = since_cut - MenacingRobot.starts
		turned = Room.ease(t / turn_for) * (1.0 - Room.ease((t - turn_back_at) / back_for))
		glaring = Room.ease((t - turn_for) / 0.4) * (1.0 - Room.ease((t - harmless_at) / harmless_for))
		gaze = Room.gaze(eye, { neck, frame })
		{
			share: turned,
			yaw: turned * gaze.yaw,
			pitch: rest_pitch + turned * (gaze.pitch + 0.06 * glaring - rest_pitch),
			tilt: 0.09 * glaring,
			glare: glaring,
		}
	}

	resting : { yaw : F32, pitch : F32 } -> MenacingRobot.Look
	resting = |{ yaw, pitch }| { share: 0.0, yaw, pitch, tilt: 0.0, glare: 0.0 }

	## How far the view has drawn in on the robot (Roost.focus_on): in as
	## its eyes find the walker's, held through the stare, let go as it
	## turns back to its cards.
	focus : F32 -> F32
	focus = |since_cut| {
		t = since_cut - MenacingRobot.starts
		Room.ease((t - 0.3) / 1.0) * (1.0 - Room.ease((t - turn_back_at) / 1.6))
	}

	starts : F32
	starts = 3.6

	## When it starts to turn back, the walker's cue to walk on.
	turns_back : F32
	turns_back = MenacingRobot.starts + turn_back_at

	turned_back : F32
	turned_back = MenacingRobot.turns_back + back_for

	## From the turn until the view lets go.
	lasts : F32
	lasts = turn_back_at + 1.6
}

turn_for = 0.65

stare_for = 1.6

harmless_at = turn_for + stare_for

harmless_for = 0.45

turn_back_at = harmless_at + harmless_for

back_for = 0.85

expect {
	at = |t| MenacingRobot.look({ eye: { x: 3.0, y: 2.0, z: 3.0 }, since_cut: MenacingRobot.starts + t, neck: { x: 0.0, y: 1.8, z: 0.0 }, frame: Quat.identity, rest_pitch: 0.3 })
	before = at(-0.5)
	staring = at(turn_for + 0.8)
	harmless = at(turn_back_at - 0.02)
	after = at(turn_back_at + back_for + 0.1)
	before.share == 0.0 and staring.share > 0.999 and staring.glare > 0.999 and harmless.share > 0.999 and harmless.glare < 0.001 and after.share == 0.0 and after.pitch == 0.3
}

# The view is drawn in all through the stare, and lets go as the head turns back.
expect MenacingRobot.focus(MenacingRobot.starts + 0.2) == 0.0 and MenacingRobot.focus(MenacingRobot.starts + turn_for + 0.7) > 0.999 and MenacingRobot.focus(MenacingRobot.turns_back) > 0.999 and MenacingRobot.focus(MenacingRobot.starts + MenacingRobot.lasts + 0.01) == 0.0
