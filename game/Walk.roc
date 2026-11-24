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

	## Where the walk starts again: the road's end, or with the interior the
	## visit's end.
	ride_end : Bool -> F32
	ride_end = |interior| if (interior) road_length + pace * visit_seconds else road_length

	## Where key 7 jumps to with the interior on: on foot, a few metres short
	## of the porch and the doors.
	doors_walked : F32
	doors_walked = road_length + pace * (stop_time + 10.0)

	## Where the walker passes through the doorway, on the walk's line: the
	## path crosses the front wall about 15 seconds after the jeep stops.
	through_doors : F32
	through_doors = road_length + pace * (stop_time + 15.0)

	## Seconds since the jeep stopped at `walked` (negative before), the
	## clock the Roost's cast moves by: a jump with a key or a pause moves or
	## holds it with the walk.
	on_foot : F32 -> F32
	on_foot = |walked| visit_time(walked) - stop_time

	## The walked distance after `seconds` more, back to the start past the end.
	walked_after : F32, F32, Bool -> F32
	walked_after = |walked, seconds, interior| {
		next = walked + pace * seconds
		end = ride_end(interior)
		if (next >= end) next - end else next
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

	## How far the swinging doors stand open, in radians: pushed open as the
	## walker reaches them, held while the walker goes through, then
	## swinging back and forth to rest.
	doors_open : F32 -> F32
	doors_open = |walked| {
		t = visit_time(walked) - stop_time
		if (t < 12.0) 0.0
		else if (t < 13.0) 1.25 * smooth((t - 12.0) / 1.0)
		else if (t < 16.0) 1.25
		else {
			since = t - 16.0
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

## The jeep slows evenly from its pace to a stop `stop_distance` metres past
## the road's end, across the road from the tavern's door; that takes
## `stop_time` seconds.
stop_distance : F32
stop_distance = 34.0

stop_time : F32
stop_time = 2.0 * stop_distance / Walk.pace

## Metres the jeep has gone past the road's end, `t` seconds into the visit.
driven : F32 -> F32
driven = |t| {
	s = F32.min(t, stop_time)
	Walk.pace * s - 0.5 * (Walk.pace / stop_time) * s * s
}

## The visit's length: the drive to the stop, then 72 seconds on foot, about
## 57 of them inside.
visit_seconds : F32
visit_seconds = stop_time + 72.0

## One place on the path on foot: when (seconds after the jeep stops), the
## eye, and where it looks, as a heading (`yaw`, as Quat.from_yaw turns +z)
## and a tilt (`pitch`, up from level).
Key : { at : F32, eye : Vocabulary.Vec3, yaw : F32, pitch : F32 }

## The eye and its heading where the jeep stops: still turned toward the
## tavern's doors, as the drive's last seconds turned it.
stop_key : Key
stop_key = {
	eye = (road_camera(Walk.road_length + stop_distance)).eye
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

## The path on foot. The eye stands at 1.72 m, 1.96 on the porch and the
## floor inside, which stand 0.24 m up. Looking -x (yaw -1.57) is down the
## hall, with the bar on the left and the booths on the right; yaw 0 faces
## the bar's wall.
keys : List(Key)
keys = [
	stop_key,
	# A beat in the seat, then climbing out on the tavern's side.
	{ ..stop_key, at: 1.2, eye: Vec3.add(stop_key.eye, { x: -0.06, y: 0.0, z: 0.0 }) },
	{ at: 3.4, eye: by_door(12.5, 1.72, 4.4), yaw: stop_key.yaw, pitch: -0.02 },
	# A look up at the tavern's front and the neon over its porch (chapter
	# A starts here).
	{ at: 5.6, eye: by_door(10.0, 1.72, 3.6), yaw: -1.78, pitch: 0.13 },
	# Across the forecourt to the porch, and up onto it.
	{ at: 8.0, eye: by_door(6.5, 1.72, 2.0), yaw: -1.82, pitch: -0.04 },
	{ at: 12.0, eye: by_door(2.4, 1.96, 0.3), yaw: -1.62, pitch: -0.03 },
	# Through the swinging doors, toward the card table on the right, where
	# the late model turns to stare (Roost.late_look).
	{ at: 14.0, eye: by_door(0.7, 1.96, 0.0), yaw: -1.6, pitch: -0.05 },
	{ at: 16.5, eye: in_room(1.3, 0.4), yaw: -2.25, pitch: -0.06 },
	{ at: 19.5, eye: in_room(2.3, 0.5), yaw: -2.1, pitch: -0.07 },
	# Down the long hall between the tables: the bar on the left, the
	# booths on the right, then the pool table at the back.
	{ at: 28.0, eye: in_room(9.0, 0.3), yaw: -1.85, pitch: -0.08 },
	{ at: 38.0, eye: in_room(17.0, 0.6), yaw: -1.45, pitch: -0.07 },
	{ at: 48.0, eye: in_room(24.5, 0.2), yaw: -1.7, pitch: -0.1 },
	# Turning left, round to the bar and the barkeep.
	{ at: 57.0, eye: in_room(26.8, 1.8), yaw: -0.7, pitch: -0.08 },
	{ at: 66.0, eye: in_room(26.0, 4.4), yaw: 0.0, pitch: -0.08 },
]

## The eye in the visit, `t` seconds after the road's end.
visit_camera : F32 -> Vocabulary.Camera
visit_camera = |t|
	if (t < stop_time) {
		# Slowing to the stop, the eye turns from the road to the doors over
		# the last five and a half seconds.
		road = road_camera(Walk.road_length + driven(t))
		turn = smooth((t - (stop_time - 5.5)) / 5.5)
		ahead = Vec3.sub(road.target, road.eye)
		toward = Vec3.scale(Vec3.normalize(Vec3.sub(door_mark, road.eye)), Vec3.length(ahead))
		{ ..road, target: Vec3.add(road.eye, Vec3.lerp(ahead, toward, turn)) }
	} else {
		on_foot = t - stop_time
		place = spline(on_foot)
		look = { x: place.yaw.sin() * place.pitch.cos(), y: place.pitch.sin(), z: place.yaw.cos() * place.pitch.cos() }
		# The jeep's roll at the stop eases off as the walker climbs out.
		settled = 1.0 - smooth(on_foot / 2.0)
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
## first and the last.
slope : U64 -> Key
slope = |i| {
	if (i == 0 or i + 1 >= keys.len()) {
		{ at: 0.0, eye: { x: 0.0, y: 0.0, z: 0.0 }, yaw: 0.0, pitch: 0.0 }
	} else {
		before = key(i - 1)
		after = key(i + 1)
		span = after.at - before.at
		{ at: 0.0, eye: Vec3.scale(Vec3.sub(after.eye, before.eye), 1.0 / span), yaw: (after.yaw - before.yaw) / span, pitch: (after.pitch - before.pitch) / span }
	}
}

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

# Through every key the eye moves less than 3 cm in a sixtieth of a second.
expect {
	starts = keys.map(|k| Walk.road_length + Walk.pace * (stop_time + k.at))
	starts.all(|w| near(Walk.camera(w - Walk.pace / 60.0, Bool.True).eye, Walk.camera(w, Bool.True).eye, 0.03))
}

# The jeep stands still once stopped, and the road things with it.
expect Walk.along(Walk.road_length + Walk.pace * (stop_time + 5.0)) == Walk.road_length + stop_distance

# At the end of the visit the eye stands inside, past the front wall.
expect Walk.camera(Walk.ride_end(Bool.True) - 1.0, Bool.True).eye.x < Tavern.front.x - 4.0

# The eye is out on the porch a moment before `through_doors`, and inside a
# moment after.
expect Walk.camera(Walk.through_doors - Walk.pace * 0.5, Bool.True).eye.x > Tavern.front.x and Walk.camera(Walk.through_doors + Walk.pace * 0.5, Bool.True).eye.x < Tavern.front.x

expect Walk.doors_open(Walk.road_length) == 0.0 and Walk.doors_open(Walk.road_length + Walk.pace * (stop_time + 15.0)) == 1.25
