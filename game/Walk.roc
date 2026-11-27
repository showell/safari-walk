import Barkoo
import Camp
import Drink
import MenacingRobot
import Tavern
import linalg.Vec3
import pf.Vocabulary

## The walker: how far down the road, and the eye that sways with each step.
## The road runs from z = 0 toward -z.
##
## With the interior on, the ride goes on past the road's end: the jeep
## slows and stops by the tavern, the walker climbs out, walks up onto the
## porch and through the swinging doors, and drifts down the room past the
## booths to stop at the bar (the visit). `walked` keeps counting at the
## jeep's pace through the visit, so it is the walk's place on one line from
## the start to the visit's end, and a key or `?start=` can jump anywhere
## on it.
Walk := [].{

	## The road's length in metres. At its end the picture fades to black and
	## the walk starts again from the afternoon, unless the interior is on.
	## The trees and the grass repeat along it (Roadside), so a longer road
	## costs no more draws.
	road_length : F32
	road_length = 320.0

	## The jeep's speed, in metres a second: an easy drive, so the verges
	## stream past; one walk down the road takes about 50 seconds. What happens on
	## the road (the zebras, the pond, the kangaroo, the sunset) is placed by
	## the walker's distance, so a change of pace moves none of it.
	pace : F32
	pace = 6.4

	## How fast the walk's clock runs against real time: 1.2, so the drive
	## goes at 7.68 m a real second (the road in about 42 s) and the walk
	## inside, the doors, the cast's moves and the late model's stare all run
	## a fifth faster together. Everything here is placed in walk seconds (at
	## `pace`) or in metres, so nothing synced to the walker drifts.
	tempo : F32
	tempo = 1.2

	## Where the walk starts again: the road's end, or with the interior the
	## visit's end.
	ride_end : Bool -> F32
	ride_end = |interior| if (interior) road_length + pace * visit_seconds else road_length

	## Where R jumps to with the interior on: the cut from the parked
	## jeep to the walker on the porch, just short of the doors.
	doors_walked : F32
	doors_walked = road_length + pace * (stop_time + cut_at)

	## Where the walker passes through the doorway, on the walk's line: the
	## path crosses the front wall about 3 seconds after the cut.
	through_doors : F32
	through_doors = road_length + pace * (stop_time + cut_at + 3.0)

	## Seconds since the jeep stopped at `walked` (negative before), the
	## clock the Roost's cast moves by: a jump with a key or a pause moves or
	## holds it with the walk.
	on_foot : F32 -> F32
	on_foot = |walked| visit_time(walked) - stop_time

	## Seconds since the cut to the porch at `walked` (negative before): the
	## clock of the walk-in and of the late model's stare (MenacingRobot.look).
	since_cut : F32 -> F32
	since_cut = |walked| Walk.on_foot(walked) - cut_at

	## The walked distance after `seconds` more, back to the start past the end,
	## at the pace the walk keeps there (it slows by the camp, Camp.pace_share).
	walked_after : F32, F32, Bool -> F32
	walked_after = |walked, seconds, interior| {
		next = walked + pace * Camp.pace_share(walked) * seconds
		end = ride_end(interior)
		if (next >= end) next - end else next
	}

	## The walked distance `seconds` earlier: `walked_after` run backward,
	## so a step back undoes a step on (to well under a millimetre, the slow
	## stretch included), and back past the start to the ride's end.
	walked_before : F32, F32, Bool -> F32
	walked_before = |walked, seconds, interior| {
		# The pace at the place stepped back to, found by refining a guess:
		# the pace changes so slowly over one step that three rounds settle it.
		back_from = |guess| walked - pace * Camp.pace_share(guess) * seconds
		earlier = back_from(back_from(back_from(walked)))
		if (earlier < 0.0) earlier + ride_end(interior) else earlier
	}

	## The walk's clock at `walked`, as a walk from the start reads it: the
	## seconds the walk takes to get there at the pace it keeps (slowing by
	## the camp, Camp.pace_share). A jump to a chapter sets the clock to it,
	## so everything that moves on the clock (the camp's round, its fire, the
	## grass, the lamps) starts each chapter the same way every time, as it
	## does on the walk from its start.
	clock_at : F32 -> F32
	clock_at = |walked| {
		steps = 2000
		metres = walked / steps.to_f32()
		List.repeat({}, steps).map_with_index(|_, i| metres * (i.to_f32() + 0.5)).fold(0.0, |sum, w| sum + metres / (pace * Camp.pace_share(w)))
	}

	## How much of the road is behind the walker, from 0 to 1.
	fraction : F32 -> F32
	fraction = |walked| walked / road_length

	## Seconds since this walk down the road began.
	seconds_in : F32 -> F32
	seconds_in = |walked| walked / pace

	## How far down the road the jeep is: `walked` on the road, and in the
	## visit the jeep's place as it slows to its stop and stands there. What
	## stands along the road (the trees, the grass, the animals) is placed
	## by this, so it stays put while the walker is on foot.
	along : F32 -> F32
	along = |walked| if (walked <= road_length) walked else road_length + driven(visit_time(walked))

	## How much of the picture shows, from 0 (black) to 1: it fades in over
	## the first 6 metres and out over the last 12 of the road (one and a
	## half seconds and three), or with the interior over the visit's last
	## three seconds, so the jump back to the start is never seen.
	shown : F32, Bool -> F32
	shown = |walked, interior| {
		fade_in = F32.min(1.0, walked / 6.0)
		fade_out = if (interior) F32.min(1.0, (visit_seconds - visit_time(walked)) / 3.0) else F32.min(1.0, (road_length - walked) / 12.0)
		F32.max(0.0, F32.min(fade_in, fade_out))
	}

	## The eye: on the road, 1.65 m up, riding down it and drifting a little
	## across it. It rolls slowly from side to side and jolts a little over
	## the dirt road's bumps, as a vehicle would. In the visit it follows the
	## path below.
	camera : F32, Bool -> Vocabulary.Camera
	camera = |walked, interior| if (interior and walked > road_length) visit_camera(visit_time(walked)) else road_camera(walked)

	## When the walker leaves the bar for the back room, his beer drunk
	## (Drink.roc), in seconds after the cut. The walk on to the curtain and
	## the ring is timed from here.
	leaves_bar : F32
	leaves_bar = Walk.at_bar + Drink.lasts

	## When the walker's eyes meet the barkoo's as he bears left to the bar,
	## in seconds after the cut: she turns to pour him a beer (Barkoo). The
	## walk down the hall is timed from the end of the late model's stare
	## (MenacingRobot.lasts), so a longer stare moves it and all that follows.
	eye_contact : F32
	eye_contact = stared + 19.3

	## When the walker reaches the bar: he hurries the last steps, thirsty,
	## and arrives just as the barkoo sets his beer down.
	at_bar : F32
	at_bar = Walk.eye_contact + Barkoo.sets_down

	## The middle of the curtain's doorway in the booths' wall, which leads to
	## the back room: metres in from the front wall.
	curtain_dx : F32
	curtain_dx = 29.2

	## How far the back room's curtain is drawn aside, from 0 to 1: as the
	## walker comes up to it, held while the walker goes through, then
	## falling closed behind.
	curtain_open : F32 -> F32
	curtain_open = |walked| {
		t = Walk.since_cut(walked) - Walk.leaves_bar
		if (t < 11.0) 0.0
		else if (t < 12.5) smooth((t - 11.0) / 1.5)
		else if (t < 15.3) 1.0
		else 1.0 - smooth((t - 15.3) / 1.8)
	}

	## How far the swinging doors stand open, in radians: pushed open as the
	## walker reaches them, held while the walker goes through, then
	## swinging back and forth to rest.
	doors_open : F32 -> F32
	doors_open = |walked| {
		t = Walk.on_foot(walked) - cut_at
		if (t < 0.0) 0.0
		else if (t < 1.0) 1.25 * smooth(t / 1.0)
		else if (t < 4.0) 1.25
		else {
			since = t - 4.0
			1.25 * (3.2 * since).cos() / (1.0 + 1.2 * since + 0.8 * since * since)
		}
	}
}

## The eye on the road at `walked` metres (and past the road's end, as the
## jeep slows to its stop).
road_camera : F32 -> Vocabulary.Camera
road_camera = |walked| {
	eye = { x: 0.03 * (walked * 0.37).sin() + 0.4 * (walked * 0.021).sin(), y: 1.65 + bump(walked), z: -walked }
	ahead = { x: 0.6 * (walked * 0.013).sin(), y: -0.25, z: -12.0 }
	{ eye, target: Vec3.add(eye, ahead), up: { x: roll(walked), y: 1.0, z: 0.0 }, fov_y: 1.0 }
}

## The jeep body's roll at `walked`: a slow sway, two waves of different
## lengths so it never repeats exactly.
roll : F32 -> F32
roll = |walked| 0.0045 * (walked * 0.29).sin() + 0.002 * (walked * 0.83).sin()

## How far the dirt road lifts the jeep at `walked`: small bumps, uneven in
## size and spacing, never more than about 2 cm.
bump : F32 -> F32
bump = |walked| {
	a = (walked * 1.9).sin() * (walked * 0.47).sin()
	b = (walked * 3.3 + 1.0).sin() * (walked * 0.21).sin()
	0.012 * a + 0.008 * b
}

## Seconds into the visit at `walked` (negative on the road).
visit_time : F32 -> F32
visit_time = |walked| (walked - Walk.road_length) / Walk.pace

## Past the road's end the jeep drives on `cruise` metres down the road,
## then turns left off it into the tavern's lot, round a curve of
## `turn_length` metres, to park facing the tavern's front. It cruises at
## its pace, then eases off before the turn, the way a driver slows to turn
## in, and rolls round it slowing, to a soft stop `stop_time` seconds after
## the road's end: its speed falls along a smoothstep over `brake_for`
## seconds, so it starts and ends the braking gently.
cruise : F32
cruise = 18.0

stop_distance : F32
stop_distance = cruise + turn_length

stop_time : F32
stop_time = 10.9375

brake_for : F32
brake_for = 2.0 * (stop_time - stop_distance / Walk.pace)

brake_from : F32
brake_from = stop_time - brake_for

## Metres the jeep has gone past the road's end, `t` seconds into the visit,
## along its path: at its pace until `brake_from`, then the smoothstep's
## fall in speed, integrated.
driven : F32 -> F32
driven = |t|
	if t <= brake_from {
		Walk.pace * t
	} else {
		x = F32.min(1.0, (t - brake_from) / brake_for)
		Walk.pace * (brake_from + brake_for * (x - x * x * x + 0.5 * x * x * x * x))
	}

## Where the jeep parks in the lot, its eye 1.65 m up, a little left of the
## porch's end and side on to the road; and the corner its turn off the
## road bends round (a quadratic curve from the road, through that corner's
## pull, to the parking place).
parked_at : Vocabulary.Vec3
parked_at = { x: -5.0, y: 1.65, z: Tavern.front.door_z + 0.5 }

turn_from : Vocabulary.Vec3
turn_from = (road_camera(Walk.road_length + cruise)).eye

turn_corner : Vocabulary.Vec3
turn_corner = { x: turn_from.x, y: 1.65, z: parked_at.z + 5.0 }

## The turn's curve at `u`, from 0 at its start to 1 where the jeep parks.
turn_point : F32 -> Vocabulary.Vec3
turn_point = |u| Vec3.lerp(Vec3.lerp(turn_from, turn_corner, u), Vec3.lerp(turn_corner, parked_at, u), u)

## The turn's length from its start to each of `turn_steps` even steps of
## `u`, so the jeep's place round it goes by the metres it has driven, not
## by `u`, which runs fast down the curve's long first leg.
turn_steps : U64
turn_steps = 256

turn_lengths : List(F32)
turn_lengths = List.repeat({}, turn_steps).map_with_index(|_, i| i).fold(
	[0.0],
	|lengths, i| {
		piece = Vec3.length(Vec3.sub(turn_point((i + 1).to_f32() / turn_steps.to_f32()), turn_point(i.to_f32() / turn_steps.to_f32())))
		lengths.append((lengths.last() ?? 0.0) + piece)
	},
)

turn_length : F32
turn_length = turn_lengths.last() ?? 0.0

## The curve's `u` `metres` into the turn, found in the table's steps from
## `low` to `high` by halves.
turn_u : F32, U64, U64 -> F32
turn_u = |metres, low, high|
	if high - low > 1 {
		middle = (low + high) // 2
		if (metres < (turn_lengths.get(middle) ?? 0.0)) turn_u(metres, low, middle) else turn_u(metres, middle, high)
	} else {
		here = turn_lengths.get(low) ?? 0.0
		next = turn_lengths.get(high) ?? turn_length
		(low.to_f32() + F32.max(0.0, F32.min(1.0, (metres - here) / (next - here)))) / turn_steps.to_f32()
	}

## The jeep's place and heading `d` metres past the road's end: down the
## road, then round the turn into the lot.
drive_at : F32 -> { eye : Vocabulary.Vec3, heading : Vocabulary.Vec3 }
drive_at = |d|
	if d <= cruise {
		road = road_camera(Walk.road_length + d)
		{ eye: road.eye, heading: Vec3.normalize(Vec3.sub(road.target, road.eye)) }
	} else {
		u = turn_u(d - cruise, 0, turn_steps)
		a = Vec3.lerp(turn_from, turn_corner, u)
		b = Vec3.lerp(turn_corner, parked_at, u)
		p = Vec3.lerp(a, b, u)
		tangent = Vec3.normalize(Vec3.sub(b, a))
		{ eye: { ..p, y: 1.65 + bump(Walk.road_length + d) }, heading: Vec3.normalize({ ..tangent, y: -0.0208 }) }
	}

## The quick cut: the jeep stands parked `cut_at` seconds, then the picture
## cuts to the walker on the porch, just short of the batwing doors.
cut_at : F32
cut_at = 1.5625

## The visit's length: the drive into the lot, the moment parked, then 74
## seconds on foot from the porch: through the doors, down the hall to the
## bar, a beer there, drunk, then through the curtain to the ring in the back
## room, and 14 seconds there watching the bout, the last 3 fading out.
visit_seconds : F32
visit_seconds = stop_time + cut_at + at_ring + 14.0

## One place on the path on foot: when (seconds after the jeep stops), the
## eye, and where it looks, as a heading (`yaw`, as Quat.from_yaw turns +z)
## and a tilt (`pitch`, up from level).
Key : { at : F32, eye : Vocabulary.Vec3, yaw : F32, pitch : F32 }

## The eye and its heading where the jeep stops: still turned toward the
## tavern's doors, as the drive's last seconds turned it.
stop_key : Key
stop_key = {
	eye = (drive_at(stop_distance)).eye
	look = Vec3.sub(door_mark, eye)
	{ at: 0.0, eye, yaw: F32.atan2({ x: look.z, y: look.x }), pitch: F32.atan2({ x: (look.x * look.x + look.z * look.z).sqrt(), y: look.y }) }
}

## The middle of the doorway, at the height of the batwing doors.
door_mark : Vocabulary.Vec3
door_mark = { x: Tavern.front.x, y: 1.3, z: Tavern.front.door_z }

## A place by the door: `dx` metres out from the front wall (negative is
## inside), `dz` along it from the door's middle.
by_door : F32, F32, F32 -> Vocabulary.Vec3
by_door = |dx, y, dz| { x: Tavern.front.x + dx, y, z: Tavern.front.door_z + dz }

## A place on the floor inside, `dx` metres in from the front wall and `dz`
## across from the room's middle (+ toward the bar), at the eye's height
## there, as Roost.roc places the room.
in_room : F32, F32 -> Vocabulary.Vec3
in_room = |dx, dz| { x: Tavern.front.x - dx, y: 1.96, z: Tavern.front.z + dz }

## The path on foot, from the cut: each key `at` seconds after the jeep
## stops. The eye stands 1.96 m up on the porch and the floor inside, which
## stand 0.24 m up. Looking -x (yaw -1.57) is down the hall, with the bar
## on the left and the booths on the right; yaw 0 faces the bar's wall.
keys : List(Key)
keys = [
	# On the porch, just short of the doors as they swing open.
	{ at: cut_at, eye: by_door(2.4, 1.96, 0.3), yaw: -1.62, pitch: -0.03 },
	# Through the swinging doors, toward the card table on the right, where
	# the late model turns to stare (MenacingRobot.look): the walker slows as
	# its head comes round, stops with his eyes on it as its eyes find his,
	# holds still through the stare, and walks on as it turns back.
	{ at: cut_at + 2.0, eye: by_door(0.7, 1.96, 0.0), yaw: -1.6, pitch: -0.05 },
	{ at: cut_at + held_from, eye: in_room(1.3, 0.4), yaw: -2.45, pitch: 0.05 },
	{ at: cut_at + MenacingRobot.turns_back, eye: in_room(1.3, 0.4), yaw: -2.45, pitch: 0.05 },
	# Once the stare is over, straight down the hall between the tables at a
	# brisk walk, the bar on the left and the booths on the right, the pool
	# table at the back just off the path.
	{ at: cut_at + stared + 4.8, eye: in_room(9.0, 0.3), yaw: -1.7, pitch: -0.08 },
	# Bearing left toward the barkoo, who watches him come: a slow, even
	# turn over the last 13 seconds, the walk easing as it comes round in
	# front of her, until the eye settles on her: eye contact. Then straight
	# at her across the floor, his pace picked up, to the bar.
	{ at: cut_at + stared + 10.8, eye: in_room(17.0, 0.4), yaw: -1.15, pitch: -0.07 },
	{ at: cut_at + stared + 15.3, eye: in_room(22.6, 0.3), yaw: -0.6, pitch: -0.075 },
	{ at: cut_at + Walk.eye_contact, eye: in_room(25.6, 0.6), yaw: -0.12, pitch: -0.08 },
	{ at: cut_at + Walk.at_bar, eye: in_room(26.0, 4.4), yaw: 0.0, pitch: -0.08 },
	# The beer set down, the walker leaves it and turns slowly away from the
	# bar toward the back of the hall, then crosses the floor behind the
	# tables to the red curtain in the booths' wall, near the back, and
	# goes through it into the back room.
	{ at: cut_at + Walk.leaves_bar, eye: in_room(26.0, 4.4), yaw: 0.0, pitch: -0.08 },
	{ at: cut_at + Walk.leaves_bar + 4.5, eye: in_room(26.5, 2.4), yaw: -0.95, pitch: -0.06 },
	{ at: cut_at + Walk.leaves_bar + 8.5, eye: in_room(27.8, -1.6), yaw: -2.05, pitch: -0.05 },
	{ at: cut_at + Walk.leaves_bar + 11.5, eye: in_room(28.8, -5.4), yaw: -2.75, pitch: -0.04 },
	{ at: cut_at + Walk.leaves_bar + 14.0, eye: in_room(29.2, -8.3), yaw: -3.02, pitch: -0.03 },
	# In the back room, turning a little right as the ring comes into view,
	# to stand square to its near side, behind the crowd's gap.
	{ at: cut_at + Walk.leaves_bar + 17.0, eye: in_room(27.4, -9.6), yaw: -3.2, pitch: -0.02 },
	{ at: cut_at + at_ring, eye: ringside, yaw: -3.245, pitch: -0.02 },
]

## When the late model's stare is over and the view has let go of it, in
## seconds after the cut: the walker sets off down the hall from here.
stared : F32
stared = MenacingRobot.starts + MenacingRobot.lasts

## When the walker stands still in front of the late model, in seconds after
## the cut: just as its head has come round to him.
held_from : F32
held_from = MenacingRobot.starts + 0.8

## When the walker comes to rest at the ring in the back room, in seconds
## after the cut, and where: in front of its near side, facing it.
at_ring : F32
at_ring = Walk.leaves_bar + 20.5

ringside : Vocabulary.Vec3
ringside = in_room(24.6, -10.0)

## The eye in the visit, `t` seconds after the road's end: in the jeep down
## the road and round the turn into the lot, facing where it goes and over
## the last 2.5 seconds turning to the doors; parked a moment, the jeep's
## sway easing off; then, cut to the porch, on foot through the doors and
## down the hall.
visit_camera : F32 -> Vocabulary.Camera
visit_camera = |t|
	if t < stop_time {
		d = driven(t)
		at_d = drive_at(d)
		turn = smooth((t - (stop_time - 2.5)) / 2.5)
		toward = Vec3.normalize(Vec3.sub(door_mark, at_d.eye))
		look = Vec3.normalize(Vec3.lerp(at_d.heading, toward, turn))
		{ eye: at_d.eye, target: Vec3.add(at_d.eye, Vec3.scale(look, 12.0)), up: { x: roll(Walk.road_length + d), y: 1.0, z: 0.0 }, fov_y: 1.0 }
	} else {
		on_foot = t - stop_time
		place = if (on_foot < cut_at) stop_key else spline(on_foot)
		look = { x: place.yaw.sin() * place.pitch.cos(), y: place.pitch.sin(), z: place.yaw.cos() * place.pitch.cos() }
		# Parked, the jeep's sway eases off.
		settled = 1.0 - smooth(on_foot / cut_at)
		{ eye: place.eye, target: Vec3.add(place.eye, Vec3.scale(look, 12.0)), up: { x: roll(Walk.road_length + stop_distance) * settled, y: 1.0, z: 0.0 }, fov_y: 1.0 }
	}

## The path at `t` seconds on foot: a cubic through the keys, its slope at
## each key the slope between its neighbours, and still at the first and
## the last, so the eye eases off the stop, never jerks, and comes to rest
## at the bar.
spline : F32 -> Key
spline = |t| {
	i = segment(t, 0)
	a = key(i)
	b = key(i + 1)
	h = b.at - a.at
	s = F32.max(0.0, F32.min(1.0, (t - a.at) / h))
	sa = slope(i)
	sb = slope(i + 1)
	{
		at: t,
		eye: {
			x: hermite(a.eye.x, sa.eye.x, b.eye.x, sb.eye.x, s, h),
			y: hermite(a.eye.y, sa.eye.y, b.eye.y, sb.eye.y, s, h),
			z: hermite(a.eye.z, sa.eye.z, b.eye.z, sb.eye.z, s, h),
		},
		yaw: hermite(a.yaw, sa.yaw, b.yaw, sb.yaw, s, h),
		pitch: hermite(a.pitch, sa.pitch, b.pitch, sb.pitch, s, h),
	}
}

## The key at `i`, the last for any past it.
key : U64 -> Key
key = |i| keys.get(i) ?? (keys.last() ?? stop_key)

## The keys' segment that holds `t`: the last one past the final key.
segment : F32, U64 -> U64
segment = |t, i| if (i + 2 >= keys.len() or t < (key(i + 1)).at) i else segment(t, i + 1)

## How fast each of a key's numbers changes there, a second: none at the
## first and the last, and none at a key where the walker stands still
## (the next or the one before it is the same place, as at the bar).
slope : U64 -> Key
slope = |i| {
	if i == 0 or i + 1 >= keys.len() or same_place(key(i), key(i - 1)) or same_place(key(i), key(i + 1)) {
		{ at: 0.0, eye: { x: 0.0, y: 0.0, z: 0.0 }, yaw: 0.0, pitch: 0.0 }
	} else {
		before = key(i - 1)
		after = key(i + 1)
		span = after.at - before.at
		{ at: 0.0, eye: Vec3.scale(Vec3.sub(after.eye, before.eye), 1.0 / span), yaw: (after.yaw - before.yaw) / span, pitch: (after.pitch - before.pitch) / span }
	}
}

## Whether two keys hold the walker in one place, looking one way.
same_place : Key, Key -> Bool
same_place = |a, b| near(a.eye, b.eye, 0.001) and (a.yaw - b.yaw).abs() < 0.001

## The cubic from `a` (slope `da`) to `b` (slope `db`) over `h` seconds, at
## `s` from 0 to 1.
hermite : F32, F32, F32, F32, F32, F32 -> F32
hermite = |a, da, b, db, s, h| {
	s2 = s * s
	s3 = s2 * s
	(2.0 * s3 - 3.0 * s2 + 1.0) * a + (s3 - 2.0 * s2 + s) * h * da + (-2.0 * s3 + 3.0 * s2) * b + (s3 - s2) * h * db
}

smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

near : Vocabulary.Vec3, Vocabulary.Vec3, F32 -> Bool
near = |a, b, within| Vec3.length(Vec3.sub(a, b)) < within

expect Walk.walked_after(319.5, 0.5, Bool.False) < 3.0

# A step back undoes a step on, on the road, in the slow stretch by the
# camp and on its ramp, and back past the start to the ride's end.
expect {
	step = Walk.tempo / 60.0
	places = [10.0, 245.0, 270.0, 295.0, 318.0, 500.0]
	undone = places.all(|w| (Walk.walked_before(Walk.walked_after(w, step, Bool.True), step, Bool.True) - w).abs() < 0.0005)
	wrapped = Walk.walked_before(0.01, step, Bool.True) > Walk.ride_end(Bool.True) - 0.2
	undone and wrapped
}

# The clock at a place is the time the walk takes to get there: the
# nominal pace up to the camp, and the slow stretch's extra seconds past it.
expect {
	before_camp = (Walk.clock_at(200.0) - 200.0 / Walk.pace).abs() < 0.01
	steps = List.repeat({}, 6000).fold({ walked: 0.0, seconds: 0.0 }, |at, _| if (at.walked >= 300.0) at else { walked: Walk.walked_after(at.walked, 1.0 / 60.0, Bool.True), seconds: at.seconds + 1.0 / 60.0 })
	walking_there = (Walk.clock_at(steps.walked) - steps.seconds).abs() < 0.05
	before_camp and walking_there
}

expect Walk.walked_after(319.5, 0.5, Bool.True) > 320.0

expect Walk.camera(0.0, Bool.True).eye.y == 1.65

expect Walk.shown(0.0, Bool.False) == 0.0 and Walk.shown(100.0, Bool.False) == 1.0 and Walk.shown(Walk.road_length, Bool.False) == 0.0

# With the interior, the road's end is shown, and the visit's end is black.
expect Walk.shown(Walk.road_length, Bool.True) == 1.0 and Walk.shown(Walk.ride_end(Bool.True), Bool.True) == 0.0

# The eye moves down the road from the first step.
expect Walk.camera(Walk.walked_after(0.0, 1.0, Bool.False), Bool.False).eye.z < -3.9

# The visit joins the road without a jump: the eye just past the road's end
# is where the road's eye was, and where the jeep stops the walker's path
# begins.
expect near(Walk.camera(Walk.road_length + 0.01, Bool.True).eye, Walk.camera(Walk.road_length, Bool.True).eye, 0.02)

expect {
	stop = Walk.road_length + Walk.pace * stop_time
	near(Walk.camera(stop - 0.01, Bool.True).eye, Walk.camera(stop + 0.01, Bool.True).eye, 0.01) and near(Walk.camera(stop - 0.01, Bool.True).target, Walk.camera(stop + 0.01, Bool.True).target, 0.05)
}

# Through every key after the cut, the eye moves less than 3 cm in a
# sixtieth of a second.
expect {
	starts = keys.drop_first(1).map(|k| Walk.road_length + Walk.pace * (stop_time + k.at))
	starts.all(|w| near(Walk.camera(w - Walk.pace / 60.0, Bool.True).eye, Walk.camera(w, Bool.True).eye, 0.03))
}

# From the road into the lot the jeep never goes faster than its pace, and
# its speed changes smoothly, never by more than 1.5 m/s in a second of the
# walk's clock: no jump where the road ends or the turn begins.
expect {
	step = Walk.pace / 60.0
	travel = List.repeat({}, 700).map_with_index(
		|_, i| {
			w = Walk.road_length - 10.0 + step * i.to_f32()
			gone = Vec3.sub(Walk.camera(w + step, Bool.True).eye, Walk.camera(w, Bool.True).eye)
			Vec3.length({ ..gone, y: 0.0 })
		},
	)
	never_faster = travel.all(|d| d < step * 1.01)
	changes = travel.drop_first(1).map_with_index(|d, i| (d - (travel.get(i) ?? d)).abs())
	never_faster and changes.all(|c| c < 1.5 / 3600.0)
}

# The jeep stands still once stopped, and the road things with it.
expect (Walk.along(Walk.road_length + Walk.pace * (stop_time + 5.0)) - (Walk.road_length + stop_distance)).abs() < 0.001

# At the end of the visit the eye stands at the ring, where it came to rest.
expect near(Walk.camera(Walk.ride_end(Bool.True) - 1.0, Bool.True).eye, ringside, 0.01)

# The walker stands still at the bar from coming to rest until leaving.
expect {
	a = Walk.road_length + Walk.pace * (stop_time + cut_at + Walk.at_bar)
	b = Walk.road_length + Walk.pace * (stop_time + cut_at + Walk.leaves_bar)
	near(Walk.camera(a, Bool.True).eye, in_room(26.0, 4.4), 0.001) and near(Walk.camera((a + b) / 2.0, Bool.True).eye, in_room(26.0, 4.4), 0.001)
}

# The walker crosses the booths' wall through the curtain's doorway, in
# the middle of its 1.6 m.
expect {
	steps = List.repeat({}, 600).map_with_index(|_, i| Walk.road_length + Walk.pace * (stop_time + cut_at + Walk.leaves_bar + 20.0 * i.to_f32() / 600.0))
	at_wall = steps.keep_if(|w| (Walk.camera(w, Bool.True).eye.z - (Tavern.front.z - 8.0)).abs() < 0.05)
	!at_wall.is_empty() and at_wall.all(|w| (Walk.camera(w, Bool.True).eye.x - (Tavern.front.x - Walk.curtain_dx)).abs() < 0.45)
}

# On the way to the curtain and the ring, the eye never turns faster than
# 0.3 radians (17 degrees) a second.
expect {
	rates = List.repeat({}, 400).map_with_index(
		|_, i| {
			t = cut_at + Walk.leaves_bar + i.to_f32() * 0.05
			(spline(t + 0.05).yaw - spline(t).yaw) / 0.05
		},
	)
	rates.all(|r| r.abs() < 0.3)
}

# From the doorway the walk goes straight to the bar, never back past it
# toward the pool table, whose near end stands 30.4 m in.
expect {
	steps = List.repeat({}, 400).map_with_index(|_, i| Walk.through_doors + Walk.pace * Walk.at_bar * i.to_f32() / 400.0)
	steps.all(|w| Walk.camera(w, Bool.True).eye.x > Tavern.front.x - 27.0)
}

# The eye is out on the porch a moment before `through_doors`, and inside a
# moment after.
expect Walk.camera(Walk.through_doors - Walk.pace * 0.5, Bool.True).eye.x > Tavern.front.x and Walk.camera(Walk.through_doors + Walk.pace * 0.5, Bool.True).eye.x < Tavern.front.x

expect Walk.doors_open(Walk.road_length) == 0.0 and Walk.doors_open(Walk.road_length + Walk.pace * (stop_time + cut_at + 2.0)) == 1.25

# The turn into the lot ends where the jeep parks, and the eye parked looks
# at the doors.
expect near((drive_at(stop_distance)).eye, { ..parked_at, y: (drive_at(stop_distance)).eye.y }, 0.01)

# The turn to the bar is slow: from the hall to the stop, the eye never
# turns faster than 0.15 radians (under 9 degrees) a second.
expect {
	rates = List.repeat({}, 400).map_with_index(
		|_, i| {
			t = cut_at + 13.0 + i.to_f32() * 0.05
			(spline(t + 0.05).yaw - spline(t).yaw) / 0.05
		},
	)
	rates.all(|r| r.abs() < 0.15)
}
