import BeerGlassArt
import WalkerHandArt
import linalg.Quat
import linalg.Vec3
import pf.Draw
import pf.Vocabulary

## The walker drinks his beer, seen from his own eyes. Once the barkeep has
## set the glass down in front of him, he steps up to the bar, and his right
## hand comes up from below and takes the glass. He raises it, tips his head
## back and drains it in one long gulp, the beer sinking away down the
## glass; then he sets the empty glass back on the bar, lets go, and stands
## a satisfied moment before he turns to leave for the back room.
##
## The drink's clock is the walk's seconds since the cut (Walk.since_cut),
## counted from when the beer lands on the counter (`Landing`), so a pause
## holds the gulp mid-swallow. The eye's step and tilt are `Drink.view`'s;
## the hand and the glass close in front of it are `Drink.nodes`', drawn by
## WalkerHandArt.roc and BeerGlassArt.roc, and always farther from the eye
## than Rocco's near plane (10 cm), so nothing near the eye is cut open.
Drink := [].{

	## The eye as the walker drinks: stepped up to the bar, looking down at
	## the glass, tipped back as he drains it, and back as it was once he
	## has stepped away again. Outside the drink it is `camera` itself.
	view : Vocabulary.Camera, { since_cut : F32, landing : Landing } -> Vocabulary.Camera
	view = |camera, { since_cut, landing }| {
		t = since_cut - landing.at
		if (t <= 0.0 or t >= steps_back_until) camera else drinking(camera, Drink.moment(t), landing)
	}

	## The glass and, while it holds it, the walker's hand, for the eye
	## `camera` (as `Drink.view` gives it): from the moment the beer lands
	## on the counter, and to the visit's end the empty glass there.
	nodes : { camera : Vocabulary.Camera, since_cut : F32, landing : Landing } -> List(Vocabulary.Node)
	nodes = |{ camera, since_cut, landing }| {
		t = since_cut - landing.at
		if (t < 0.0) [] else {
			{ glass, hand } = held(camera, Drink.moment(t), landing)
			List.join([glass, hand]).map(|draw| Draw(draw))
		}
	}

	## How long the drink keeps the walker at the bar, from the beer landing
	## to his turn away from it (Walk.leaves_bar).
	lasts : F32
	lasts = 8.4

	## Where the drink is `t` seconds after the beer lands. Each part eases
	## in and out, so nothing snaps:
	## - `step` how far he has stepped up to the bar (1.4 s), and back from
	##   it as he turns to leave;
	## - `reach` how far his hand has come up from below to the glass (1.1
	##   s), and away again once he lets go;
	## - `close` how far his fingers have closed round it (0.5 s);
	## - `lift` how far he has raised it from the counter to his mouth (1.2
	##   s), and lowered it back (1.2 s);
	## - `level` the beer left: one long gulp of 2.4 s, three swallows
	##   rippling through it;
	## - `pitch` where his eye looks, up from level, and `look` how far that
	##   holds over where the walk itself looks;
	## - `sigh` the eye's small rise as he breathes out, satisfied.
	moment : F32 -> Moment
	moment = |t| {
		step: if (t < 7.6) smooth((t - 0.2) / 1.4) else 1.0 - smooth((t - 7.6) / 1.8),
		reach: if (t < 7.45) ease((t - 0.8) / 1.1) else 1.0 - ease((t - 7.45) / 0.85),
		close: if (t < 7.2) 0.15 + 0.85 * ease((t - 1.7) / 0.5) else 1.0 - 0.85 * ease((t - 7.2) / 0.25),
		lift: if (t < 6.0) ease((t - 2.2) / 1.2) else 1.0 - ease((t - 6.0) / 1.2),
		level: 1.0 - gulped(t),
		pitch: tip(t),
		look: if (t < 7.5) ease((t - 0.2) / 1.4) else 1.0 - ease((t - 7.5) / 0.9),
		sigh: (pi * F32.max(0.0, F32.min(1.0, (t - 7.4) / 1.0))).sin(),
	}
}

## Where the beer stands on the counter, and when it lands there, in
## seconds after the cut (Roost.landing).
Landing : { spot : Vocabulary.Vec3, at : F32 }

Moment : { step : F32, reach : F32, close : F32, lift : F32, level : F32, pitch : F32, look : F32, sigh : F32 }

## When the walker has stepped back from the bar, a second after he turns to
## leave.
steps_back_until : F32
steps_back_until = 9.4

## How much of the beer is gone `t` seconds after it lands: one long gulp
## from 3.5 s, a ripple of three swallows in it, never going back.
gulped : F32 -> F32
gulped = |t| {
	u = F32.max(0.0, F32.min(1.0, (t - 3.5) / 2.4))
	ease(u + 0.025 * (6.0 * pi * u).sin())
}

## Where the eye looks, up from level, `t` seconds after the beer lands:
## down at the glass as he takes it; tipped back as he raises it and drains
## it, nodding a little at each swallow; and down again as he sets it on
## the bar.
tip : F32 -> F32
tip = |t|
	if (t < 2.2) at_glass
	else if (t < 4.3) mix(at_glass, drinking_back, ease((t - 2.2) / 2.1))
	else if (t < 5.8) drinking_back + 0.014 * (2.0 * pi * (t - 4.3) / 0.75).sin() * (pi * (t - 4.3) / 1.5).sin()
	else if (t < 6.8) mix(drinking_back, at_counter, ease((t - 5.8) / 1.0))
	else at_counter

## Looking down at the glass on the counter, back with his head tipped to
## drain it, and down at where he sets it.
at_glass : F32
at_glass = -0.6

drinking_back : F32
drinking_back = 0.32

at_counter : F32
at_counter = -0.5

## The eye at `moment`: stepped toward the glass until it stands `arm_room`
## off, looking where the moment says, the head tipping back a little as it
## looks up, and rising a centimetre with the sigh.
drinking : Vocabulary.Camera, Moment, Landing -> Vocabulary.Camera
drinking = |camera, moment, landing| {
	{ yaw, pitch } = heading(camera)
	to_glass = Vec3.sub(landing.spot, camera.eye)
	room = (to_glass.x * to_glass.x + to_glass.z * to_glass.z).sqrt()
	toward = Vec3.normalize({ x: to_glass.x, y: 0.0, z: to_glass.z })
	looking = mix(pitch, moment.pitch, moment.look)
	back = F32.max(0.0, looking) / drinking_back
	stepped = Vec3.add(camera.eye, Vec3.scale(toward, F32.max(0.0, room - arm_room) * moment.step))
	eye = Vec3.add(stepped, Vec3.add(Vec3.scale(level_ahead(yaw), -0.05 * back), { x: 0.0, y: 0.012 * moment.sigh - 0.015 * back, z: 0.0 }))
	look = { x: yaw.sin() * looking.cos(), y: looking.sin(), z: yaw.cos() * looking.cos() }
	{ ..camera, eye, target: Vec3.add(eye, Vec3.scale(look, 12.0)) }
}

## How far from the glass, along the floor, the walker's eye stands once he
## has stepped up to the bar: within an easy reach.
arm_room : F32
arm_room = 0.62

## The glass and the hand at `moment`, for the eye `camera`. The glass goes
## from the counter up to the mouth, its rim just under the eye, 13.5 cm
## out and below the picture's bottom edge, tipping toward the mouth as it
## rises and further as it drains; the hand comes up from below
## the picture to it, closes on it, and goes back down once it lets go.
held : Vocabulary.Camera, Moment, Landing -> { glass : List(Vocabulary.Draw), hand : List(Vocabulary.Draw) }
held = |camera, moment, landing| {
	{ yaw, pitch } = heading(camera)
	ahead = Vec3.normalize(Vec3.sub(camera.target, camera.eye))
	right = Vec3.normalize(Vec3.cross(ahead, { x: 0.0, y: 1.0, z: 0.0 }))
	up = Vec3.cross(right, ahead)
	side = { x: 0.0 - yaw.cos(), y: 0.0, z: yaw.sin() }
	forward = level_ahead(yaw)
	tilt = moment.lift * (pitch + mix(raised_tilt, drained_tilt, 1.0 - moment.level))
	turn = Quat.mul(Quat.from_yaw(yaw), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.0 - tilt))
	axis = Quat.rotate({ x: 0.0, y: 1.0, z: 0.0 }, turn)
	at_mouth = Vec3.sub(Vec3.add(camera.eye, Vec3.add(Vec3.scale(ahead, 0.135), Vec3.scale(up, -0.085))), Vec3.scale(axis, BeerGlassArt.height))
	base = Vec3.add(Vec3.lerp(landing.spot, at_mouth, moment.lift), { x: 0.0, y: 0.06 * (pi * moment.lift).sin(), z: 0.0 })
	on_glass = Vec3.add(base, Vec3.scale(axis, BeerGlassArt.grip))
	below = Vec3.add(camera.eye, Vec3.add(Vec3.scale(side, 0.3), Vec3.add(Vec3.scale(forward, 0.05), { x: 0.0, y: -0.6, z: 0.0 })))
	hold = Vec3.add(Vec3.lerp(below, on_glass, moment.reach), { x: 0.0, y: 0.15 * (pi * moment.reach).sin(), z: 0.0 })
	elbow = Vec3.add(camera.eye, Vec3.add(Vec3.scale(side, mix(0.26, 0.3, moment.lift)), Vec3.add(Vec3.scale(forward, mix(0.1, 0.04, moment.lift)), { x: 0.0, y: mix(-0.62, -0.34, moment.lift), z: 0.0 })))
	{
		glass: BeerGlassArt.draws({ base, turn, level: moment.level, first_id: glass_first_id }),
		hand: if (moment.reach <= 0.0) [] else WalkerHandArt.draws({ hold, turn, close: moment.close, elbow, first_id: hand_first_id }),
	}
}

## How far the glass tips toward the mouth against the eye's own tilt,
## once raised, and once drained, in radians from upright: past level as
## the gulp begins, its bottom coming up into view as the beer goes.
raised_tilt : F32
raised_tilt = 1.25

drained_tilt : F32
drained_tilt = 1.95

## The glass's and the hand's draw ids, past the barkeep's glass (19600).
glass_first_id : U64
glass_first_id = 19700

hand_first_id : U64
hand_first_id = 19750

## Which way the `camera` looks: its heading (as Quat.from_yaw turns +z)
## and its tilt up from level.
heading : Vocabulary.Camera -> { yaw : F32, pitch : F32 }
heading = |camera| {
	look = Vec3.sub(camera.target, camera.eye)
	{ yaw: F32.atan2({ x: look.z, y: look.x }), pitch: F32.atan2({ x: (look.x * look.x + look.z * look.z).sqrt(), y: look.y }) }
}

level_ahead : F32 -> Vocabulary.Vec3
level_ahead = |yaw| { x: yaw.sin(), y: 0.0, z: yaw.cos() }

ease : F32 -> F32
ease = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * c * (c * (c * 6.0 - 15.0) + 10.0)
}

## A walker's ease, for the step: it gets going sooner than `ease`, so the
## stride never hurries.
smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

mix : F32, F32, F32 -> F32
mix = |a, b, t| a + (b - a) * t

pi : F32
pi = 3.1415927

## The walker at the bar, as Walk.roc stands him, and the beer 2 m ahead
## on the counter, as Roost.roc sets it: for the checks below.
at_bar : Vocabulary.Camera
at_bar = {
	eye = { x: 0.0, y: 1.96, z: 0.0 }
	{ eye, target: Vec3.add(eye, { x: 0.0, y: -0.96, z: 12.0 }), up: { x: 0.0, y: 1.0, z: 0.0 }, fov_y: 1.0 }
}

landed : Landing
landed = { spot: { x: 0.0, y: 1.4, z: 2.02 }, at: 30.0 }

## The drink's frames, a sixtieth of a second apart, and what each shows.
frames : List({ t : F32, camera : Vocabulary.Camera, glass : List(Vocabulary.Draw), hand : List(Vocabulary.Draw) })
frames = List.repeat({}, 600).map_with_index(
	|_, i| {
		t = i.to_f32() / 60.0
		camera = Drink.view(at_bar, { since_cut: landed.at + t, landing: landed })
		{ glass, hand } = held(camera, Drink.moment(t), landed)
		{ t, camera, glass, hand }
	},
)

## Whether a draw could be cut open by Rocco's near plane, 10 cm in front
## of the eye: some of its box (its size, turned as it is) comes nearer
## than that, and it is not wholly below or right of the picture, the way
## the hand comes and goes.
cut_by_near : Vocabulary.Camera, Vocabulary.Draw -> Bool
cut_by_near = |camera, draw| {
	ahead = Vec3.normalize(Vec3.sub(camera.target, camera.eye))
	right = Vec3.normalize(Vec3.cross(ahead, { x: 0.0, y: 1.0, z: 0.0 }))
	up = Vec3.cross(right, ahead)
	from_eye = Vec3.sub(draw.pos, camera.eye)
	# The picture's bottom and right edges, as planes through the eye: half
	# the 1-radian field down, and the 1.6-wide picture's half field across.
	bottom_edge = Vec3.add(Vec3.scale(up, half_down.cos()), Vec3.scale(ahead, half_down.sin()))
	right_edge = Vec3.sub(Vec3.scale(right, half_across.cos()), Vec3.scale(ahead, half_across.sin()))
	below = Vec3.dot(from_eye, bottom_edge) < 0.0 - extent(draw, bottom_edge)
	beside = Vec3.dot(from_eye, right_edge) > extent(draw, right_edge)
	Vec3.dot(from_eye, ahead) - extent(draw, ahead) < 0.1 and !below and !beside
}

## How far a draw's box reaches from its middle along `direction`.
extent : Vocabulary.Draw, Vocabulary.Vec3 -> F32
extent = |draw, direction| {
	along = |axis, size| Vec3.dot(Quat.rotate(axis, draw.rot), direction).abs() * size / 2.0
	along({ x: 1.0, y: 0.0, z: 0.0 }, draw.scale.x) + along({ x: 0.0, y: 1.0, z: 0.0 }, draw.scale.y) + along({ x: 0.0, y: 0.0, z: 1.0 }, draw.scale.z)
}

half_down : F32
half_down = 0.5

half_across : F32
half_across = F32.atan2({ x: 1.0, y: 1.6 * half_down.tan() })

# Before the beer lands and after the walker steps back, the eye is the
# walk's own, and it never jumps: under 3 cm a frame, the look turning
# under 0.06 radians.
expect Drink.view(at_bar, { since_cut: 29.0, landing: landed }) == at_bar and Drink.view(at_bar, { since_cut: 40.0, landing: landed }) == at_bar

expect {
	steps = frames.map_with_index(
		|f, i| {
			next = frames.get(i + 1) ?? f
			moved = Vec3.length(Vec3.sub(next.camera.eye, f.camera.eye))
			a = Vec3.normalize(Vec3.sub(f.camera.target, f.camera.eye))
			b = Vec3.normalize(Vec3.sub(next.camera.target, next.camera.eye))
			moved < 0.03 and Vec3.length(Vec3.sub(a, b)) < 0.06
		},
	)
	steps.all(|ok| ok)
}

# Nothing of the glass or of the hand (but the forearm, which runs out of
# the picture) comes within Rocco's near plane, 10 cm from the eye.
expect frames.all(|f| !List.join([f.glass, f.hand.drop_last(4)]).any(|d| cut_by_near(f.camera, d)))

# The glass never sinks into the counter, and the hand comes up over the
# counter's edge (33 cm short of the glass), never through it.
expect frames.all(|f| (f.glass.first() ?? Draw.default).pos.y >= landed.spot.y - 0.001)

expect frames.all(|f| f.hand.drop_last(4).all(|d| d.pos.z < landed.spot.z - 0.33 or d.pos.y > landed.spot.y))

# The beer is all there as he raises it, and all gone as he lowers it.
expect (Drink.moment(3.4)).level == 1.0 and (Drink.moment(6.0)).level == 0.0 and (Drink.moment(5.0)).level < (Drink.moment(4.5)).level

# He lets go of the glass on the counter, and his hand is out of the
# picture before he turns to leave.
expect (Drink.moment(7.2)).lift < 0.001 and (Drink.moment(Drink.lasts)).reach == 0.0
