import Camp
import CampCrewArt
import Room
import WorkRobot
import WorkRobotArt
import linalg.Quat
import linalg.Vec3
import pf.Vocabulary

## The crew round the fire: three robots of the radio company, done for the
## day on the towers, blowing off steam before the drive home. Each has its
## own seat and its own habit, and they keep one round of the evening
## together, every `round_length` seconds of the walk's clock (so a pause
## holds them):
##
## - **the drinker** stands on the fire's road side, one fist on its hip and
##   a bottle of beer in the other. At the round's start it tips the bottle
##   up and drinks, head back; then it tells the others something, the
##   bottle wagging as it talks. As the walker comes by, it lowers the
##   bottle, turns its head to the walker with a small nod, and goes back to
##   the others;
## - **the laugher** sits on an empty cable reel, its knees wide, and at the
##   punch line chuckles: it leans back a little, a hand to its belly, its
##   shoulders shaking and its grille glowing;
## - **the stoker** kneels by the fire and tends it with a long stick:
##   every `stoke_every` seconds it draws the stick back and up, drives it
##   down into the coals, levers the logs up on it and lets them drop, then
##   draws it back. The fire answers each blow with a flare of flame and
##   light and a shower of sparks, and the logs shift (Campfire.roc). Between
##   stokes it glances up at the laugher when it chuckles.
##
## The robots are tall machines, 1.4 times the size of a man, so the crew
## reads from the road. How they and their things look is WorkRobotArt's
## and CampCrewArt's.
CampCrew := [].{

	## The three robots, the reel, the cooler and the empty bottle, at
	## `seconds` on the walk's clock, for the walker's `eye`.
	figures : F32, Vocabulary.Vec3 -> List(Vocabulary.Draw)
	figures = |seconds, eye| {
		round = Room.cycle(seconds, { every: round_length })
		List.join([
			drinker_draws({ round, eye }),
			laugher_draws({ round, seconds }),
			stoker_draws({ round, seconds }),
			CampCrewArt.reel(laugher_place.root, laugher_place.size),
			CampCrewArt.cooler(around({ x: 1.95, z: -0.55 }), 0.4),
			CampCrewArt.empty_bottle(around({ x: -0.75, z: -2.0 })),
		])
	}

	## One stoke of the fire at one moment, each part from 0 to 1: how far
	## the stoker has drawn the stick back and up (`wind`), driven it down
	## into the coals (`thrust`), levered the logs up on it (`lever`) and,
	## once the logs drop, drawn it back to rest (`back`); and how the fire
	## answers: the `flare` of its flames and light, the `burst` of sparks
	## at the blow and at the logs' drop, and how far the logs are `shifted`
	## up off their bed (bouncing a little as they settle).
	Stoke : {
		wind : F32,
		thrust : F32,
		lever : F32,
		back : F32,
		flare : F32,
		burst : F32,
		shifted : F32,
	}

	## The stoke at `seconds` on the walk's clock. Every `stoke_every`
	## seconds: a second to draw the stick back and up, a beat at the top,
	## half a second's blow down into the coals, which lands 1.75 s in, then
	## the logs levered up over 0.8 s and dropped at 2.9 s, and a second to
	## draw the stick back out. Slow and big, so it reads from the road.
	stoke : F32 -> Stoke
	stoke = |seconds| {
		t = Room.cycle(seconds + 1.0, { every: stoke_every })
		blow = (t - 1.25) / 0.5
		dropped = t - drop_at
		{
			wind: Room.ease(t / 1.0),
			thrust: if (t < 1.25) 0.0 else if (t < 1.75) blow * blow else 1.0,
			lever: if (t < drop_at) Room.ease((t - 1.9) / 0.8) else 1.0 - Room.smooth(dropped / 0.25),
			back: Room.ease((t - 3.2) / 1.0),
			flare: F32.max(pulse(t - blow_at, 1.6), 0.6 * pulse(dropped, 1.0)) + 0.25 * Room.smooth((t - 1.9) / 0.8) * (1.0 - Room.smooth(dropped / 0.4)),
			burst: F32.max(window(t, { from: blow_at, to: blow_at + 0.3, fade_in: 0.04, fade_out: 0.12 }), 0.6 * window(t, { from: drop_at + 0.1, to: drop_at + 0.35, fade_in: 0.04, fade_out: 0.1 })),
			shifted: (if (t < drop_at) Room.ease((t - 1.9) / 0.8) else 1.0 - Room.smooth(dropped / 0.2)) + settle(dropped - 0.2),
		}
	}

	## How far the drinker has turned to the walker, from 0 to 1, for an eye
	## at `eye`: it turns as the walker comes within 24 m of the fire, holds
	## while the walker comes on 7 m, and turns back to the others by 12 m.
	## At the slow pace by the camp (Camp.pace_share) that is a look of about
	## four seconds.
	acknowledge : Vocabulary.Vec3 -> F32
	acknowledge = |eye| {
		ahead = eye.z - Camp.hearth.z
		F32.min(Room.smooth((24.0 - ahead) / 2.5), Room.smooth((ahead - 12.0) / 2.5))
	}

	## When in a round the drinker has the bottle up to its mouth and the
	## laugher chuckles, for the probe's captures and the tests.
	drinking_at : F32
	drinking_at = 1.6

	laughing_at : F32
	laughing_at = 6.4

	round_length : F32
	round_length = 9.5
}

## How often the stoker stokes the fire, out of step with the round, and
## when in a stoke the stick's blow lands and the levered logs drop.
stoke_every : F32
stoke_every = 7.2

blow_at : F32
blow_at = 1.75

drop_at : F32
drop_at = 2.9

## A flare that rises over a tenth of a second from `since` = 0 and dies
## away over `fade` seconds; 0 before.
pulse : F32, F32 -> F32
pulse = |since, fade| if (since < 0.0) 0.0 else F32.min(1.0, since / 0.1) * (1.0 - Room.smooth((since - 0.1) / fade))

## The logs settling `since` seconds after they drop back on the bed: a
## few small bounces dying away over 0.8 s.
settle : F32 -> F32
settle = |since| if (since < 0.0 or since > 0.8) 0.0 else 0.25 * (22.0 * since).sin().abs() * (1.0 - since / 0.8)

## How big the robots are, against a man: big machines.
robot_size : F32
robot_size = 1.4

# ── Where each sits or stands, and which way it faces ──

## A robot of the crew: where its feet stand, which way it faces and how
## big it is.
Place : { root : Vocabulary.Vec3, facing : Vocabulary.Vec3, size : F32 }

around : { x : F32, z : F32 } -> Vocabulary.Vec3
around = |{ x, z }| { x: Camp.hearth.x + x, y: 0.0, z: Camp.hearth.z + z }

## The three keep to the fire's far side from the walker coming down the
## road, spread across it so none hides another or the fire: the drinker
## on the road's side, half turned toward the walker; the laugher on its
## reel on the side away from the road, facing the fire and the walker; and
## the stoker kneeling between them, just behind the fire.
drinker_place : Place
drinker_place = { root: around({ x: 1.45, z: -1.55 }), facing: { x: -0.5, y: 0.0, z: 0.85 }, size: robot_size }

laugher_place : Place
laugher_place = { root: around({ x: -1.6, z: -1.1 }), facing: { x: 1.6, y: 0.0, z: 1.1 }, size: 1.08 * robot_size }

stoker_place : Place
stoker_place = { root: around({ x: -0.25, z: -1.8 }), facing: { x: 0.25, y: 0.0, z: 1.8 }, size: 0.96 * robot_size }

## A robot's parts and what it holds, built in its own frame, grown to its
## size and set down in its place.
set_down : Place, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
set_down = |place, draws| Room.figure(place.root, place.facing, Room.grown(place.size, draws))

## Where `target` in the world lies in the own frame of the robot at
## `place`, before the robot is grown.
target_in_frame : Place, Vocabulary.Vec3 -> Vocabulary.Vec3
target_in_frame = |place, target| {
	unturn = Quat.conjugate(Room.facing_turn(place.facing))
	Vec3.scale(Quat.rotate(Vec3.sub(target, place.root), unturn), 1.0 / place.size)
}

## The yaw that turns the head of the robot at `place` toward `target`,
## within its neck's reach.
yaw_toward : Place, Vocabulary.Vec3 -> F32
yaw_toward = |place, target| {
	local = target_in_frame(place, target)
	F32.max(-1.1, F32.min(1.1, F32.atan2({ x: local.z, y: local.x })))
}

## A share that rises from 0 to 1 over `fade_in` seconds from `from`, and
## falls back over `fade_out` seconds to 0 at `to`, `into` seconds into a
## round.
window : F32, { from : F32, to : F32, fade_in : F32, fade_out : F32 } -> F32
window = |into, { from, to, fade_in, fade_out }| F32.min(Room.smooth((into - from) / fade_in), Room.smooth((to - into) / fade_out))

talking : { from : F32, to : F32, fade_in : F32, fade_out : F32 }
talking = { from: 3.5, to: 5.8, fade_in: 0.3, fade_out: 0.4 }

## The laugher's chuckle, which the drinker watches and the stoker glances
## up at.
chuckling : { from : F32, to : F32, fade_in : F32, fade_out : F32 }
chuckling = { from: 5.6, to: 8.8, fade_in: 0.35, fade_out: 0.9 }

# ── The drinker ──

## How far the bottle is up at its mouth, from 0 to 1, `round` seconds into
## the round: raised over 0.9 s, held while it drinks, lowered by 3.2 s.
bottle_up : F32 -> F32
bottle_up = |round| if (round < 2.4) Room.ease(round / 0.9) else 1.0 - Room.ease((round - 2.4) / 0.8)

## The drinker `round` seconds into the round, with the walker's `eye` up
## the road: it drinks, then talks, turning to the laugher, then watches it
## chuckle. As the walker comes by it lowers the bottle and turns its head
## to the walker, gives a small nod, and turns back.
drinker_draws : { round : F32, eye : Vocabulary.Vec3 } -> List(Vocabulary.Draw)
drinker_draws = |{ round, eye }| {
	seen = CampCrew.acknowledge(eye)
	up = bottle_up(round) * (1.0 - seen)
	tip = up * Room.smooth((round - 0.6) / 1.6)
	talk = window(round, talking) * (1.0 - seen)
	wag = (11.0 * round).sin()
	nod = 0.12 * Room.smooth((seen - 0.7) / 0.3) * F32.max(0.0, 1.0 - (eye.z - Camp.hearth.z - 17.5).abs() / 3.5)
	to_crew = yaw_toward(drinker_place, laugher_place.root) * F32.max(talk, window(round, chuckling))
	resting = { x: 0.3 + 0.03 * wag * talk, y: 1.02 + 0.08 * talk + 0.05 * wag * talk, z: 0.3 + 0.06 * talk }
	body = {
		pelvis: { x: 0.025 * (0.6 * round).sin(), y: 0.95, z: 0.0 },
		stoop: 0.0 - 0.06 * tip,
		head: {
			yaw: to_crew + seen * (yaw_toward(drinker_place, eye) - to_crew),
			pitch: (0.1 - 0.2 * up - 0.45 * tip) * (1.0 - seen) + seen * 0.04 + nod,
		},
		hands: { left: resting, right: { x: -0.26, y: 0.95, z: -0.03 } },
		feet: { left: { x: 0.14, y: 0.09, z: 0.04 }, right: { x: -0.13, y: 0.09, z: -0.03 } },
		face_glow: 1.0 + 0.4 * talk,
	}
	# The bottle's neck goes to its mouth as it drinks: the bottle's axis
	# from its foot to its neck steepens as it tips back.
	drinking_axis = Vec3.normalize({ x: 0.0, y: 0.0 - (0.15 + 0.85 * tip), z: -1.0 })
	resting_axis = Vec3.normalize({ x: 0.05, y: 1.0, z: 0.2 })
	at_mouth = Vec3.sub(WorkRobot.mouth(body), Vec3.scale(drinking_axis, 0.17))
	hand = Vec3.lerp(resting, at_mouth, up)
	axis = Vec3.normalize(Vec3.lerp(resting_axis, drinking_axis, up))
	pose = { ..body, hands: { ..body.hands, left: hand } }
	set_down(drinker_place, List.join([WorkRobotArt.parts(CampCrewArt.drinker, pose), CampCrewArt.beer({ grip: hand, axis, size: 1.0 })]))
}

# ── The laugher ──

## The laugher `round` seconds into the round (and `seconds` on the walk's
## clock, which shakes it): at rest it leans back on its reel, hands on its
## knees, looking at the drinker; at the punch line it chuckles, leaning
## back a little with a hand to its belly, its shoulders shaking and the
## other hand patting its knee, its grille glowing.
laugher_draws : { round : F32, seconds : F32 } -> List(Vocabulary.Draw)
laugher_draws = |{ round, seconds }| {
	laugh = window(round, chuckling)
	shake = (2.0 * 3.1415927 * 3.0 * seconds).sin()
	pat = laugh * (0.5 + 0.5 * (2.0 * 3.1415927 * 1.4 * seconds).sin())
	pose = {
		pelvis: { x: 0.0, y: 0.63 + 0.008 * laugh * shake.abs(), z: -0.05 },
		stoop: -0.14 - 0.14 * laugh + 0.03 * laugh * shake,
		head: {
			yaw: yaw_toward(laugher_place, drinker_place.root) * 0.8 * (1.0 - 0.4 * laugh),
			pitch: -0.05 - 0.22 * laugh + 0.04 * laugh * shake,
		},
		hands: {
			left: Vec3.lerp({ x: 0.2, y: 0.67, z: 0.2 }, { x: 0.07, y: 0.84, z: 0.2 }, laugh),
			right: { x: -0.24, y: 0.67 + 0.08 * pat, z: 0.24 },
		},
		feet: { left: { x: 0.24, y: 0.09, z: 0.5 }, right: { x: -0.25, y: 0.09, z: 0.46 } },
		face_glow: 1.0 + 0.8 * laugh * (0.7 + 0.3 * shake),
	}
	set_down(laugher_place, WorkRobotArt.parts(CampCrewArt.laugher, pose))
}

# ── The stoker ──

## The stoker `round` seconds into the round (and `seconds` on the walk's
## clock, for its stokes): kneeling on its left knee, bent over the fire,
## its left hand on its thigh. At rest the stick in its right hand lies
## with its tip at the coals' edge, stirring them a little. Each stoke
## (CampCrew.stoke) it sits up and draws the stick back and up, lunges
## forward to drive it down into the middle of the fire, presses the
## stick's end down to lever the logs up on its tip, lets them drop, and
## draws it back. Between stokes it looks up at the laugher while it
## chuckles.
stoker_draws : { round : F32, seconds : F32 } -> List(Vocabulary.Draw)
stoker_draws = |{ round, seconds }| {
	now = CampCrew.stoke(seconds)
	busy = F32.min(1.0, now.wind + now.thrust) * (1.0 - now.back)
	glance = window(round, { from: 6.0, to: 8.6, fade_in: 0.5, fade_out: 0.6 }) * (1.0 - busy)
	stir = 0.03 * (1.0 - busy) * (3.0 * seconds).sin()
	fire = target_in_frame(stoker_place, Camp.hearth)
	# Each of the stoke's holds, its right hand and the stick's tip: at
	# rest, drawn back and up, driven into the coals, and levering the
	# logs up; the stick stays about 0.9 long in the robot's own frame, held
	# out to the robot's right so it crosses the walker's view of the fire
	# rather than pointing at the walker.
	resting = { body: { stoop: 0.32, rise: 0.55, lean: -0.05, pitch: 0.5 }, hand: { x: -0.3, y: 0.74, z: 0.38 }, tip: { x: fire.x - 0.1 + stir, y: 0.13, z: fire.z - 0.32 } }
	wound = { body: { stoop: 0.16, rise: 0.61, lean: -0.08, pitch: 0.38 }, hand: { x: -0.36, y: 1.0, z: 0.2 }, tip: { x: fire.x - 0.3, y: 0.78, z: fire.z - 0.3 } }
	driven = { body: { stoop: 0.56, rise: 0.57, lean: 0.06, pitch: 0.62 }, hand: { x: -0.26, y: 0.6, z: 0.6 }, tip: { x: fire.x, y: 0.03, z: fire.z - 0.02 } }
	levered = { body: { stoop: 0.5, rise: 0.56, lean: 0.05, pitch: 0.58 }, hand: { x: -0.26, y: 0.5, z: 0.58 }, tip: { x: fire.x + 0.05, y: 0.28, z: fire.z + 0.15 } }
	held = hold_between(hold_between(hold_between(hold_between(resting, wound, now.wind), driven, now.thrust), levered, now.lever), resting, now.back)
	pose = {
		pelvis: { x: 0.0, y: held.body.rise, z: held.body.lean },
		stoop: held.body.stoop - 0.15 * glance,
		head: { yaw: yaw_toward(stoker_place, laugher_place.root) * glance, pitch: held.body.pitch - 0.5 * glance },
		hands: { left: { x: 0.13, y: 0.6, z: 0.2 + 0.08 * now.thrust * (1.0 - now.back) }, right: held.hand },
		feet: { left: { x: 0.15, y: 0.09, z: -0.42 }, right: { x: -0.16, y: 0.09, z: 0.32 } },
		face_glow: 1.0,
	}
	# The tip glows hotter once it has been in the coals, cooling as it
	# rests.
	hot = 1.0 + 1.5 * now.thrust * (1.0 - 0.6 * now.back)
	set_down(stoker_place, List.join([WorkRobotArt.parts(CampCrewArt.stoker, pose), CampCrewArt.stick({ grip: pose.hands.right, tip: held.tip, hot })]))
}

## One of the stoker's holds through a stoke: how its body bends (its
## `stoop`, how high its pelvis `rise`s, how far it `lean`s forward and its
## head's `pitch`), its right hand, and the stick's tip.
Hold : {
	body : { stoop : F32, rise : F32, lean : F32, pitch : F32 },
	hand : Vocabulary.Vec3,
	tip : Vocabulary.Vec3,
}

## The hold `share` of the way from `a` to `b`.
hold_between : Hold, Hold, F32 -> Hold
hold_between = |a, b, share| {
	mix = |x, y| x + (y - x) * share
	{
		body: { stoop: mix(a.body.stoop, b.body.stoop), rise: mix(a.body.rise, b.body.rise), lean: mix(a.body.lean, b.body.lean), pitch: mix(a.body.pitch, b.body.pitch) },
		hand: Vec3.lerp(a.hand, b.hand, share),
		tip: Vec3.lerp(a.tip, b.tip, share),
	}
}

# The drinker has the bottle up to its mouth at `drinking_at`, and down by
# the chuckle.
expect bottle_up(CampCrew.drinking_at) > 0.99 and bottle_up(CampCrew.laughing_at) == 0.0 and bottle_up(0.0) == 0.0

# The laugher chuckles after the drinker has drunk and talked, and is still
# while it drinks.
expect window(CampCrew.laughing_at, chuckling) > 0.99 and window(CampCrew.drinking_at, chuckling) == 0.0

# Each stoke winds up, drives the stick in, levers the logs up and draws
# back, and the fire answers its blow and the logs' drop; between stokes
# the stick rests.
expect {
	stokes = List.repeat({}, 720).map_with_index(|_, i| CampCrew.stoke(i.to_f32() * 0.01))
	parts = stokes.all(|s| s.wind >= 0.0 and s.wind <= 1.0 and s.thrust >= 0.0 and s.thrust <= 1.0 and s.lever >= 0.0 and s.lever <= 1.0 and s.back >= 0.0 and s.back <= 1.0)
	answered = stokes.any(|s| s.flare > 0.99) and stokes.any(|s| s.burst > 0.99) and stokes.any(|s| s.shifted > 0.99)
	resting = stokes.any(|s| s.flare == 0.0 and s.burst == 0.0 and s.shifted == 0.0 and s.back == 1.0)
	parts and answered and resting
}

# The stoke moves smoothly: the wind-up, as the draw back undoes it, and
# the lever never jump between two frames (only the blow lands fast),
# through the end of one stoke into the next.
expect {
	frames = List.repeat({}, 432).map_with_index(|_, i| i.to_f32() / 60.0)
	wound = |t| CampCrew.stoke(t).wind * (1.0 - CampCrew.stoke(t).back)
	frames.all(|t| (wound(t + 1.0 / 60.0) - wound(t)).abs() < 0.05 and (CampCrew.stoke(t + 1.0 / 60.0).lever - CampCrew.stoke(t).lever).abs() < 0.15)
}

# The drinker looks at the walker only while the walker comes by: not from
# far up the road, fully at 18 m, and back to the crew by 12 m.
expect {
	at = |ahead| CampCrew.acknowledge({ x: 0.0, y: 1.65, z: Camp.hearth.z + ahead })
	at(40.0) == 0.0 and at(18.0) == 1.0 and at(11.0) == 0.0
}

# The walker coming by is within the drinker's neck's reach, so it looks
# straight at the walker, not just toward.
expect yaw_toward(drinker_place, { x: 0.0, y: 1.65, z: Camp.hearth.z + 18.0 }).abs() < 1.05

# The crew draws the same number of parts at any moment, so each part
# keeps its draw id from frame to frame.
expect {
	far = { x: 0.0, y: 1.65, z: Camp.hearth.z + 40.0 }
	near = { x: 0.0, y: 1.65, z: Camp.hearth.z + 18.0 }
	resting = CampCrew.figures(0.0, far).len()
	resting == CampCrew.figures(CampCrew.drinking_at, near).len() and resting == CampCrew.figures(CampCrew.laughing_at + 0.3, far).len()
}

# Each robot looks toward the other across the fire within its neck's reach.
expect yaw_toward(drinker_place, laugher_place.root).abs() < 1.1 and yaw_toward(laugher_place, drinker_place.root).abs() < 1.1
