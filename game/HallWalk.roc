import Barkoo
import Room

## The walk down the hall to the bar, from where the walker stood for the
## late model's stare (MenacingRobot) to the bar in front of the barkoo,
## timed from the moment he sets off. Places are metres in from the front
## wall (`dx`) and across from the hall's middle (`dz`, + toward the bar),
## as Room.at takes them; `yaw` and `pitch` as Walk.roc's keys.
##
## The path runs straight down the hall between the tables, then bears left
## in one long bend that tightens as it goes: its heading grows with the
## square of the way round, so the turn eases in from nothing, and it comes
## in to the bar on a slant. His eyes go to the barkoo, who has watched him
## all the way: they set off a little to the booths' side of her, where the
## stare left them, and close on her slowly (a smoothstep over the walk to
## eye contact), so they reach hers just as their eyes meet; then they
## square to the bar as he comes up to it, where she stands in front of him.
## His pace: he moves off, walks the hall briskly, slows a little as he
## bears left looking for her, and the moment their eyes meet he quickens
## to an eager stride, half again his brisk pace, and pulls up at the bar
## as she sets his beer down.
HallWalk := [].{

	Place : { dx : F32, dz : F32, yaw : F32, pitch : F32 }

	## Where he stands for the stare, his eyes turning from the late model
	## toward the bar; and where he stands at the bar, square to it.
	from : HallWalk.Place
	from = { dx: 1.3, dz: 0.4, yaw: -1.85, pitch: 0.05 }

	## Where his eyes are as he stops for the stare: over the room, the late
	## model's head about half a radian to their right, in the picture but
	## never in the middle of it. From here they turn slowly left, toward the
	## bar, to `from`'s yaw as he sets off.
	glance_yaw : F32
	glance_yaw = -1.95

	to : HallWalk.Place
	to = { dx: 26.0, dz: 4.4, yaw: 0.0, pitch: -0.08 }

	## Where the barkoo stands behind the bar (Roost's barkeep_at).
	barkoo : { dx : F32, dz : F32 }
	barkoo = { dx: 26.0, dz: 7.1 }

	## The walker `t` seconds after setting off.
	at : F32 -> HallWalk.Place
	at = |t| {
		here = path(HallWalk.distance(t))
		reaching = Room.smooth(t / HallWalk.contact_after)
		closing = lerp(HallWalk.from.yaw - yaw_toward(path(0.0), HallWalk.barkoo), contact_lead, reaching)
		before = yaw_toward(here, HallWalk.barkoo) + closing
		after = lerp(contact_yaw, HallWalk.to.yaw, Room.smooth((t - HallWalk.contact_after) / Barkoo.sets_down))
		yaw = if (t < HallWalk.contact_after) before else after
		{ dx: here.dx, dz: here.dz, yaw, pitch: lerp(HallWalk.from.pitch, HallWalk.to.pitch, Room.ease(t / 3.5)) }
	}

	## Metres walked `t` seconds after setting off.
	distance : F32 -> F32
	distance = |t| (pace_at(t)).gone

	## His speed `t` seconds after setting off, in metres a second of the
	## walk's clock.
	speed : F32 -> F32
	speed = |t| (pace_at(t)).speed

	## Seconds from setting off until his eyes meet the barkoo's.
	contact_after : F32
	contact_after = set_off_for + cruise_for + wary_for

	## Seconds from setting off until he stands at the bar.
	lasts : F32
	lasts = HallWalk.contact_after + Barkoo.sets_down
}

## The pace, in metres a second of the walk's clock: brisk down the hall,
## a little slower as he looks for her, eager once their eyes meet.
brisk : F32
brisk = 1.25

wary : F32
wary = 0.9

eager : F32
eager = 1.9

## Each change of pace eases along a smoothstep over these seconds. After
## their eyes meet he quickens over `quicken_for`, keeps his eager stride
## `eager_for`, and pulls up over the rest of the barkoo's serve.
set_off_for : F32
set_off_for = 2.4

wary_for : F32
wary_for = 1.6

quicken_for : F32
quicken_for = 0.6

eager_for : F32
eager_for = 0.8

pull_up_for : F32
pull_up_for = Barkoo.sets_down - quicken_for - eager_for

## How long he walks the hall at his brisk pace: what the path leaves once
## the changes of pace have had their metres.
cruise_for : F32
cruise_for = (path_length - changes_metres) / brisk

changes_metres : F32
changes_metres = set_off_for * brisk / 2.0 + wary_for * (brisk + wary) / 2.0 + quicken_for * (wary + eager) / 2.0 + eager_for * eager + pull_up_for * eager / 2.0

## The pace's stretches, in order from setting off: how long each lasts
## and the speed it eases to.
stretches : List({ lasts : F32, to : F32 })
stretches = [
	{ lasts: set_off_for, to: brisk },
	{ lasts: cruise_for, to: brisk },
	{ lasts: wary_for, to: wary },
	{ lasts: quicken_for, to: eager },
	{ lasts: eager_for, to: eager },
	{ lasts: pull_up_for, to: 0.0 },
]

## His speed and the metres he has walked `t` seconds after setting off:
## within a stretch the speed eases from the last one's along a smoothstep,
## whose metres are its integral.
pace_at : F32 -> { speed : F32, gone : F32 }
pace_at = |t| {
	start = { left: F32.max(0.0, t), speed: 0.0, gone: 0.0, done: Bool.False }
	ended = stretches.fold(
		start,
		|s, stretch|
			if s.done {
				s
			} else if s.left >= stretch.lasts {
				{ left: s.left - stretch.lasts, speed: stretch.to, gone: s.gone + stretch.lasts * (s.speed + stretch.to) / 2.0, done: Bool.False }
			} else {
				x = s.left / stretch.lasts
				eased = x * x * x - 0.5 * x * x * x * x
				{ left: 0.0, speed: s.speed + (stretch.to - s.speed) * Room.smooth(x), gone: s.gone + s.speed * s.left + (stretch.to - s.speed) * stretch.lasts * eased, done: Bool.True }
			},
	)
	{ speed: ended.speed, gone: F32.min(path_length, ended.gone) }
}

## The bend: how far round it turns, and its length, worked out so the path
## ends at the bar. Its heading at `u` of the way round is `bend_turn` times
## `u` squared; `bend_shape` is that curve's place along a bend of length 1,
## so its length is what makes the 4 m across from the hall's middle to the
## bar.
bend_turn : F32
bend_turn = 1.45

bend_steps : U64
bend_steps = 512

bend_shape : List({ dx : F32, dz : F32 })
bend_shape = List.repeat({}, bend_steps).map_with_index(|_, i| i).fold(
	[{ dx: 0.0, dz: 0.0 }],
	|shape, i| {
		last = shape.last() ?? { dx: 0.0, dz: 0.0 }
		u = (i.to_f32() + 0.5) / bend_steps.to_f32()
		heading = bend_turn * u * u
		step = 1.0 / bend_steps.to_f32()
		shape.append({ dx: last.dx + step * heading.cos(), dz: last.dz + step * heading.sin() })
	},
)

bend_end : { dx : F32, dz : F32 }
bend_end = bend_shape.last() ?? { dx: 1.0, dz: 0.0 }

bend_length : F32
bend_length = (HallWalk.to.dz - HallWalk.from.dz) / bend_end.dz

## The straight down the hall before the bend.
straight : F32
straight = HallWalk.to.dx - HallWalk.from.dx - bend_length * bend_end.dx

path_length : F32
path_length = straight + bend_length

## The place `gone` metres along the path.
path : F32 -> { dx : F32, dz : F32 }
path = |gone|
	if gone <= straight {
		{ dx: HallWalk.from.dx + gone, dz: HallWalk.from.dz }
	} else {
		at_steps = F32.min(1.0, (gone - straight) / bend_length) * bend_steps.to_f32()
		i = step_below(at_steps, 0, bend_steps)
		a = bend_shape.get(i) ?? bend_end
		b = bend_shape.get(i + 1) ?? bend_end
		k = at_steps - i.to_f32()
		{ dx: HallWalk.from.dx + straight + bend_length * (a.dx + (b.dx - a.dx) * k), dz: HallWalk.from.dz + bend_length * (a.dz + (b.dz - a.dz) * k) }
	}

## The bend's step at or below `at_steps`, found from `low` to `high` by
## halves.
step_below : F32, U64, U64 -> U64
step_below = |at_steps, low, high|
	if high - low <= 1 {
		low
	} else {
		middle = (low + high) // 2
		if (at_steps < middle.to_f32()) step_below(at_steps, low, middle) else step_below(at_steps, middle, high)
	}

## As their eyes meet, his are on her, 0.12 radians (7 degrees) to the
## bar's side of her, so they have only a little way left to square to the
## bar as he comes up to it, where she stands in front of him.
contact_lead : F32
contact_lead = 0.12

contact_yaw : F32
contact_yaw = yaw_toward(path(HallWalk.distance(HallWalk.contact_after)), HallWalk.barkoo) + contact_lead

## The yaw (Walk.roc's: 0 faces the bar's wall, -1.57 down the hall) from
## `a` toward `b`.
yaw_toward : { dx : F32, dz : F32 }, { dx : F32, dz : F32 } -> F32
yaw_toward = |a, b| F32.atan2({ x: b.dz - a.dz, y: a.dx - b.dx })

lerp : F32, F32, F32 -> F32
lerp = |a, b, k| a + (b - a) * k

# The path starts where he stood for the stare and ends at the bar.
expect {
	start = HallWalk.at(0.0)
	end = HallWalk.at(HallWalk.lasts + 1.0)
	near = |a, b| (a - b).abs() < 0.01
	near(start.dx, HallWalk.from.dx) and near(start.dz, HallWalk.from.dz) and near(start.yaw, HallWalk.from.yaw) and near(end.dx, HallWalk.to.dx) and near(end.dz, HallWalk.to.dz) and near(end.yaw, HallWalk.to.yaw)
}

# He starts and ends at rest, never goes faster than his eager stride, and
# covers the path exactly.
expect HallWalk.speed(0.0) == 0.0 and HallWalk.speed(HallWalk.lasts) < 0.001 and (HallWalk.distance(HallWalk.lasts) - path_length).abs() < 0.01 and List.repeat({}, 200).map_with_index(|_, i| HallWalk.speed(HallWalk.lasts * i.to_f32() / 200.0)).all(|v| v <= eager + 0.001)

# Once their eyes meet, his pace quickens: within a second he goes at
# least half again as fast as he did as they met, and faster than he ever
# walked the hall.
expect {
	met = HallWalk.speed(HallWalk.contact_after)
	quick = HallWalk.speed(HallWalk.contact_after + 0.9)
	quick > 1.5 * met and quick > brisk * 1.4
}

# The bend eases in: the path's heading turns from nothing, never jumps,
# and turns at most 0.31 radians a metre (a radius of 3.2 m), at its very
# end, where he pulls up at the bar.
expect {
	heading = |g| {
		a = path(g)
		b = path(g + 0.2)
		F32.atan2({ x: b.dx - a.dx, y: b.dz - a.dz })
	}
	steps = List.repeat({}, 500).map_with_index(|_, i| (path_length - 0.4) * i.to_f32() / 500.0)
	steps.all(|g| (heading(g + 0.2) - heading(g)).abs() / 0.2 < 0.31) and (heading(straight + 0.5) - heading(straight)).abs() < 0.01
}
