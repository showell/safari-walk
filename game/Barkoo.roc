import Room
import linalg.Vec3
import pf.Vocabulary

## The barkoo heard the walker come in. She watches him down the hall, and
## the moment their eyes meet she turns to the back bar for his beer, turns
## back with it, and sets it down just as he reaches the bar.
Barkoo := [].{

	Serving : { serve : { turn : F32, reach : F32, hold : F32 }, holding : Bool, landed : Bool }

	serving : F32 -> Barkoo.Serving
	serving = |since_contact| {
		t = since_contact
		turn = Room.ease(t / 0.7) * (1.0 - Room.ease((t - 1.1) / 0.7))
		reach = Room.ease((t - 1.8) / 0.8) * (1.0 - Room.ease((t - 2.9) / 0.7))
		hold = Room.smooth((t - 0.7) / 0.15) * (1.0 - Room.smooth((t - Barkoo.sets_down) / 0.2))
		{ serve: { turn, reach, hold }, holding: t >= 0.85 and t < Barkoo.sets_down, landed: t >= Barkoo.sets_down }
	}

	## Watching the walker's `eye` until she turns to pour, then square to
	## the `counter` where he will stand.
	facing : { since_contact : F32, eye : Vocabulary.Vec3, at : Vocabulary.Vec3, counter : Vocabulary.Vec3 } -> Vocabulary.Vec3
	facing = |{ since_contact, eye, at, counter }| {
		level = |v| Vec3.normalize({ ..v, y: 0.0 })
		Vec3.lerp(level(Vec3.sub(eye, at)), level(Vec3.sub(counter, at)), Room.ease(since_contact / 0.7))
	}

	## Seconds from eye contact until the glass stands on the counter.
	sets_down : F32
	sets_down = 2.6
}

expect {
	before = Barkoo.serving(-0.5)
	turned = Barkoo.serving(1.0)
	set = Barkoo.serving(Barkoo.sets_down + 0.01)
	later = Barkoo.serving(6.0)
	before.serve.turn == 0.0 and !before.holding and !before.landed and turned.serve.turn > 0.999 and turned.holding and set.landed and set.serve.reach > 0.999 and later.landed and later.serve.reach == 0.0 and later.serve.turn == 0.0
}

expect {
	at = { x: 0.0, y: 0.0, z: 0.0 }
	watching = Barkoo.facing({ since_contact: -3.0, eye: { x: -9.0, y: 2.0, z: 0.0 }, at, counter: { x: 0.0, y: 0.0, z: -1.0 } })
	pouring = Barkoo.facing({ since_contact: 1.0, eye: { x: -9.0, y: 2.0, z: 0.0 }, at, counter: { x: 0.0, y: 0.0, z: -1.0 } })
	watching.x < -0.99 and pouring.z < -0.99
}
