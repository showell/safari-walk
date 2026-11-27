import Barkoo
import Camp
import HallWalk
import MenacingRobot
import PushIn
import Room
import Roost
import Walk
import linalg.Vec3
import pf.Vocabulary

## What the walker looks at, and what is in focus, along the whole walk. The
## focus is one point that moves smoothly from one subject to the next, and
## its distance from the eye sets how far off the view is sharp
## (Daylight.environment draws the haze or the smoke in just past it).
##
## On the road, as the jeep slows past the campfire, his eyes turn a little
## toward the robots round it and the view draws in on them, while the
## drinker turns its head to him (CampCrew.acknowledge). Inside, the late
## model at the card table stares at him, and its stare catches the view a
## little, but he never looks back at it: his eyes go slowly toward the bar
## (Walk.roc's keys, then HallWalk). As it decides he is harmless the focus
## leaves it for the barkoo at the bar, and holds her all the way down the
## hall, tightening as his eyes reach hers, just before he quickens to her.
Gaze := [].{

	## The point in focus, how far the view has drawn in on it (`share`,
	## from 0 to 1), and how much of the way toward it the eyes turn at
	## full share (`turn`; PushIn.focused). Inside, the walk's own keys turn
	## the eyes, so `turn` is 0 there.
	Focus : { on : Vocabulary.Vec3, share : F32, turn : F32 }

	## The focus at `walked`, as Walk.camera places the eye there.
	at : F32, Bool -> Gaze.Focus
	at = |walked, interior| if (interior and walked > Walk.road_length) inside(Walk.since_cut(walked)) else on_road(walked)

	## The robots round the campfire, at about their heads' height, behind
	## the fire from the road.
	crew : Vocabulary.Vec3
	crew = { x: Camp.hearth.x, y: 1.4, z: Camp.hearth.z - 1.4 }

	## The barkoo's head, behind the bar.
	barkoo : Vocabulary.Vec3
	barkoo = Room.at(HallWalk.barkoo.dx, 1.85, HallWalk.barkoo.dz)
}

## Passing the camp: the view draws in on the crew from 30 m before the
## fire to 22 m, holds while the drinker looks back, and lets go as the
## fire comes abreast. The eyes turn only part of the way, a glance.
on_road : F32 -> Gaze.Focus
on_road = |walked| {
	ahead = walked - (0.0 - Camp.hearth.z)
	to_go = 0.0 - ahead
	share = camp_share * F32.min(Room.smooth((30.0 - to_go) / 8.0), Room.smooth((to_go - 2.0) / 10.0))
	{ on: Gaze.crew, share, turn: camp_turn }
}

camp_share : F32
camp_share = 0.5

camp_turn : F32
camp_turn = 0.9

## Inside, `since_cut` seconds after the cut to the porch: a light pull on
## the late model while it stares, then the barkoo from the moment it
## decides he is harmless (`moves_on`).
inside : F32 -> Gaze.Focus
inside = |since_cut| {
	robot = robot_share * MenacingRobot.focus(since_cut)
	to_her = Room.smooth((since_cut - (MenacingRobot.turns_back - 0.5)) / 2.5)
	{ on: Vec3.lerp(Roost.focus_on, Gaze.barkoo, to_her), share: robot + (barkoo_share(since_cut) - robot) * to_her, turn: 0.0 }
}

## The stare's pull on the view, against the old full draw-in on the robot.
robot_share : F32
robot_share = 0.4

## How far the view has drawn in on the barkoo: held as soon as she is the
## focus, tightening over the last 1.2 s before their eyes meet (so the
## view's pull on her comes just before his quickening), and let go over
## her serve, so he stands at the bar with an open view.
barkoo_share : F32 -> F32
barkoo_share = |since_cut| {
	found = 0.45
	met = 0.7
	rising = Room.smooth((since_cut - (Walk.eye_contact - 1.2)) / 1.2)
	letting_go = Room.smooth((since_cut - (Walk.eye_contact + 0.6)) / (Barkoo.sets_down - 0.6))
	(found + (met - found) * rising) * (1.0 - letting_go)
}

## The walker's camera at `walked` with the focus drawn in, as main.roc
## shows it.
view_at : F32, Bool -> Vocabulary.Camera
view_at = |walked, interior| PushIn.focused(Walk.camera(walked, interior), Gaze.at(walked, interior))

## The walked distance `since` seconds after the cut.
walked_since_cut : F32 -> F32
walked_since_cut = |since| Walk.doors_walked + Walk.pace * since

## The angle between the view's line and the line to `point`, level.
off_line : Vocabulary.Camera, Vocabulary.Vec3 -> F32
off_line = |camera, point| {
	ahead = Vec3.normalize({ ..Vec3.sub(camera.target, camera.eye), y: 0.0 })
	toward = Vec3.normalize({ ..Vec3.sub(point, camera.eye), y: 0.0 })
	F32.acos(F32.min(1.0, Vec3.dot(ahead, toward)))
}

## The view's heading, level, in radians.
heading : Vocabulary.Camera -> F32
heading = |camera| {
	ahead = Vec3.sub(camera.target, camera.eye)
	F32.atan2({ x: 0.0 - ahead.z, y: ahead.x })
}

# Passing the camp: none before it comes near and none past it; as the
# drinker looks back (24 to 12 m before the fire) the focus is on the crew,
# and the eyes have turned toward them a little, between 3 and 20 degrees,
# never all the way.
expect {
	at_mark = |to_go| Gaze.at(286.0 - to_go, Bool.False)
	glance = |to_go| off_line(Walk.camera(286.0 - to_go, Bool.False), Gaze.crew) - off_line(view_at(286.0 - to_go, Bool.False), Gaze.crew)
	still_far = at_mark(40.0).share == 0.0 and view_at(246.0, Bool.False) == Walk.camera(246.0, Bool.False)
	passed = at_mark(1.0).share == 0.0 and at_mark(-5.0).share == 0.0
	looking = [20.0, 16.0, 13.0].all(|d| at_mark(d).share > 0.49 and glance(d) > 0.05 and glance(d) < 0.35 and off_line(view_at(286.0 - d, Bool.False), Gaze.crew) > 0.1)
	still_far and passed and looking
}

# The glance at the camp turns the view slowly: never faster than 0.15
# radians a second of the walk's clock, at the pace the walk keeps there.
expect {
	frames = List.repeat({}, 3000).fold(
		{ walked: 240.0, last: heading(view_at(240.0, Bool.False)), fastest: 0.0 },
		|s, _| if (s.walked > 300.0) s else {
			next = Walk.walked_after(s.walked, 1.0 / 60.0, Bool.False)
			now = heading(view_at(next, Bool.False))
			{ walked: next, last: now, fastest: F32.max(s.fastest, (now - s.last).abs() * 60.0) }
		},
	)
	frames.walked > 295.0 and frames.fastest < 0.15
}

# The late model's stare draws the view in only lightly, never turns the
# eyes, and the focus is on its head while it stares.
expect {
	staring = Gaze.at(walked_since_cut(MenacingRobot.starts + 1.5), Bool.True)
	staring.share > 0.35 and staring.share <= robot_share and staring.turn == 0.0 and Vec3.length(Vec3.sub(staring.on, Roost.focus_on)) < 0.01
}

# Through the stare the walker stands still and never looks at the robot:
# its head stays at least 0.4 radians off his eyes' line, and his eyes turn
# toward the barkoo, nearer her the longer the stare goes on.
expect {
	held = MenacingRobot.starts + 0.8
	times = List.repeat({}, 20).map_with_index(|_, i| held + (MenacingRobot.turns_back - held) * i.to_f32() / 19.0)
	cameras = times.map(|t| view_at(walked_since_cut(t), Bool.True))
	first = cameras.first() ?? crash "no frames"
	last = cameras.last() ?? crash "no frames"
	still = cameras.all(|c| Vec3.length(Vec3.sub(c.eye, first.eye)) < 0.005)
	away = cameras.all(|c| off_line(c, Roost.focus_on) > 0.4)
	still and away and off_line(last, Gaze.barkoo) < off_line(first, Gaze.barkoo) - 0.05
}

# The robot stays in the picture while it stares, at the side of the view
# (horizontal field 1.43 radians at 960 by 600).
expect {
	staring = view_at(walked_since_cut(MenacingRobot.starts + 1.5), Bool.True)
	off_line(staring, Roost.focus_on) < 0.62
}

# From the moment he sets off down the hall, the barkoo is in the picture
# and in focus; the focus tightens before their eyes meet, so it leads his
# quickening; and it has let go by the time he stands at the bar.
expect {
	focus_at = |t| Gaze.at(walked_since_cut(t), Bool.True)
	set_off = MenacingRobot.turns_back + 2.0
	hall = List.repeat({}, 40).map_with_index(|_, i| set_off + (Walk.eye_contact - set_off) * i.to_f32() / 39.0)
	on_her = hall.all(|t| Vec3.length(Vec3.sub((focus_at(t)).on, Gaze.barkoo)) < 0.01 and (focus_at(t)).share >= 0.45 and off_line(view_at(walked_since_cut(t), Bool.True), Gaze.barkoo) < 0.6)
	tightened = (focus_at(Walk.eye_contact)).share > 0.69 and (focus_at(Walk.eye_contact - 1.3)).share < 0.46
	open_at_bar = (focus_at(Walk.at_bar)).share == 0.0
	on_her and tightened and open_at_bar
}

# The focus never jumps: from the doors to the bar, its point moves under
# 30 cm (it glides from the robot to the barkoo, 20 m off, over 2.5 s) and its share under 0.02 in a sixtieth of a second.
expect {
	times = List.repeat({}, 1800).map_with_index(|_, i| 2.0 + i.to_f32() / 60.0)
	times.all(
		|t| {
			a = Gaze.at(walked_since_cut(t), Bool.True)
			b = Gaze.at(walked_since_cut(t + 1.0 / 60.0), Bool.True)
			Vec3.length(Vec3.sub(a.on, b.on)) < 0.3 and (a.share - b.share).abs() < 0.02
		},
	)
}
