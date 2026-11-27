import Camp
import Room
import WorkRobot
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## The crew round the fire: three robots of the radio company, done for the
## day on the towers, blowing off steam before the drive home. Each has its
## own build, its own seat and its own habit, and they keep one round of
## the evening together, every `round_length` seconds of the walk's clock
## (so a pause holds them):
##
## - **the drinker**, in olive paint and an orange vest, stands on the
##   fire's road side, one fist on its hip and a brown bottle of beer in the
##   other. At the round's start it tips the bottle up and drinks, head
##   back; then it tells the others something, the bottle wagging as it
##   talks;
## - **the laugher**, the big one in worn safety yellow, sits on an empty
##   cable reel with its knees wide. At the punch line it rocks back and
##   laughs, head thrown back, shaking, slapping its knee, its grille of a
##   mouth flickering bright;
## - **the stoker**, in steel blue and a lime vest, kneels by the fire and
##   tends it with a long stick, pushing it into the coals every
##   `poke_every` seconds, which throws up sparks (Campfire.roc), and
##   glances up at the laugher when it laughs.
##
## A cooler stands by the drinker, and an empty bottle lies in the grass
## by the reel. Every robot is drawn by WorkRobot from a pose worked out
## here each frame; the bottle and the stick go with its hand.
CampCrew := [].{

	## The three robots, the reel, the cooler and the empty bottle, at
	## `seconds` on the walk's clock.
	figures : F32 -> List(Vocabulary.Draw)
	figures = |seconds| {
		round = Room.cycle(seconds, { every: round_length })
		List.join([
			drinker_draws(round),
			laugher_draws({ round, seconds }),
			stoker_draws({ round, seconds }),
			reel_draws,
			cooler_draws,
			empty_bottle_draws,
		])
	}

	## How far the stoker has pushed its stick into the fire at `seconds`,
	## from 0 to 1: the fire flares and throws sparks as it does
	## (Campfire.roc).
	poke : F32 -> F32
	poke = |seconds| {
		into = Room.cycle(seconds + 1.7, { every: poke_every })
		if into < 0.45 {
			Room.ease(into / 0.45)
		} else if into < 1.3 {
			1.0 - Room.ease((into - 0.45) / 0.85)
		} else {
			0.0
		}
	}

	## When in a round the drinker has the bottle up to its mouth and the
	## laugher laughs, for the probe's captures and the tests.
	drinking_at : F32
	drinking_at = 1.6

	laughing_at : F32
	laughing_at = 6.4

	round_length : F32
	round_length = 9.5
}

## How often the stoker pokes the fire, out of step with the round.
poke_every : F32
poke_every = 6.3

# ── Where each sits or stands, and which way it faces ──

## A robot of the crew: where its feet stand, which way it faces and how
## big it is.
Place : {
	root : Vocabulary.Vec3,
	facing : Vocabulary.Vec3,
	size : F32,
}

around : { x : F32, z : F32 } -> Vocabulary.Vec3
around = |{ x, z }| {
	x: Camp.hearth.x + x,
	y: 0.0,
	z: Camp.hearth.z + z,
}

## The three keep to the fire's far side from the walker coming down the
## road, spread across it so none hides another or the fire: the drinker
## on the road's side, half turned toward the walker;
drinker_place : Place
drinker_place = {
	root: around({ x: 1.1, z: -1.2 }),
	facing: {
		x: -0.9,
		y: 0.0,
		z: 0.75,
	},
	size: 1.0,
}

## the laugher on its reel on the side away from the road, facing the
## fire and the walker;
laugher_place : Place
laugher_place = {
	root: around({ x: -1.25, z: -0.85 }),
	facing: {
		x: 1.25,
		y: 0.0,
		z: 0.85,
	},
	size: 1.08,
}

## and the stoker kneeling between them, just behind the fire, facing it
## and the walker beyond it.
stoker_place : Place
stoker_place = {
	root: around({ x: -0.2, z: -1.45 }),
	facing: {
		x: 0.2,
		y: 0.0,
		z: 1.45,
	},
	size: 0.96,
}

## A robot's parts and what it holds, built in its own frame, grown to its
## size and set down in its place.
set_draws_down : Place, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
set_draws_down = |place, draws| Room.figure(place.root, place.facing, Room.grown(place.size, draws))

## Where `target` in the world lies in the own frame of the robot at
## `place`, before the robot is grown.
target_in_frame : Place, Vocabulary.Vec3 -> Vocabulary.Vec3
target_in_frame = |place, target| {
	unturn = Quat.conjugate(Room.facing_turn(place.facing))
	offset = Vec3.sub(target, place.root)
	Quat.rotate(offset, unturn)
}

## The yaw that turns the head of the robot at `place` toward `target`,
## within its neck's reach.
yaw_toward : Place, Vocabulary.Vec3 -> F32
yaw_toward = |place, target| {
	local = target_in_frame(place, target)
	yaw = F32.atan2({ x: local.z, y: local.x })
	F32.max(-1.1, F32.min(1.1, yaw))
}

## The robot at `place`'s own point for `target` in the world, as its parts
## are built, before they are grown.
toward_in_frame : Place, Vocabulary.Vec3 -> Vocabulary.Vec3
toward_in_frame = |place, target| Vec3.scale(target_in_frame(place, target), 1.0 / place.size)

## A share that rises from 0 to 1 over `fade_in` seconds from `from`, and
## falls back over `fade_out` seconds to 0 at `to`, `into` seconds into a
## round.
window : F32,
{
	from : F32,
	to : F32,
	fade_in : F32,
	fade_out : F32,
} -> F32
window = |into, { from, to, fade_in, fade_out }| F32.min(
	Room.smooth((into - from) / fade_in),
	Room.smooth((to - into) / fade_out),
)

# ── The drinker ──

drinker_build : WorkRobot.Build
drinker_build = {
	paint: {
		r: 0.3,
		g: 0.33,
		b: 0.2,
	},
	trim: {
		r: 0.1,
		g: 0.1,
		b: 0.09,
	},
	vest: {
		r: 0.95,
		g: 0.36,
		b: 0.04,
	},
	face: Visor,
	glow: {
		r: 0.9,
		g: 1.8,
		b: 1.2,
	},
}

## How far the bottle is up at its mouth, from 0 to 1, `round` seconds into
## the round: raised over 0.9 s, held while it drinks, lowered by 3.2 s.
bottle_up : F32 -> F32
bottle_up = |round|
	if round < 2.4 {
		Room.ease(round / 0.9)
	} else {
		1.0 - Room.ease((round - 2.4) / 0.8)
	}

## The drinker `round` seconds into the round: it drinks, then talks,
## turning to the laugher, then watches it laugh.
drinker_draws : F32 -> List(Vocabulary.Draw)
drinker_draws = |round| {
	up = bottle_up(round)
	tip = up * Room.smooth((round - 0.6) / 1.6)
	talk = window(
		round,
		{
			from: 3.5,
			to: 5.8,
			fade_in: 0.3,
			fade_out: 0.4,
		},
	)
	wag = (11.0 * round).sin()
	sway = 0.025 * (0.6 * round).sin()
	look = yaw_toward(drinker_place, laugher_place.root)
	resting = {
		x: 0.3 + 0.03 * wag * talk,
		y: 1.02 + 0.08 * talk + 0.05 * wag * talk,
		z: 0.3 + 0.06 * talk,
	}
	body = {
		pelvis: {
			x: sway,
			y: 0.95,
			z: 0.0,
		},
		stoop: 0.0 - 0.06 * tip,
		head: {
			yaw: look * F32.max(
				talk,
				window(
					round,
					{
						from: 5.6,
						to: 8.8,
						fade_in: 0.4,
						fade_out: 0.6,
					},
				),
			),
			pitch: 0.1 - 0.2 * up - 0.45 * tip,
		},
		hands: {
			left: resting,
			right: {
				x: -0.29,
				y: 0.95,
				z: -0.03,
			},
		},
		feet: {
			left: {
				x: 0.16,
				y: 0.09,
				z: 0.04,
			},
			right: {
				x: -0.15,
				y: 0.09,
				z: -0.03,
			},
		},
		face_glow: 1.0 + 0.6 * talk,
	}
	# The bottle's neck goes to its mouth as it drinks: the bottle's axis
	# from its foot to its neck steepens as it tips back.
	drinking_axis = Vec3.normalize({
		x: 0.0,
		y: 0.0 - (0.15 + 0.85 * tip),
		z: -1.0,
	})
	resting_axis = Vec3.normalize({
		x: 0.05,
		y: 1.0,
		z: 0.2,
	})
	at_mouth = Vec3.sub(WorkRobot.mouth(body), Vec3.scale(drinking_axis, 0.2))
	hand = Vec3.lerp(resting, at_mouth, up)
	axis = Vec3.normalize(Vec3.lerp(resting_axis, drinking_axis, up))
	pose = { ..body, hands: { ..body.hands, left: hand } }
	set_draws_down(
		drinker_place,
		List.join([WorkRobot.parts(drinker_build, pose), beer_draws({ grip: hand, axis })]),
	)
}

## A brown bottle of beer, its middle at `grip` and its neck along `axis`:
## the brown glass, a cream label, the shoulder, the neck and a gold cap.
beer_draws : { grip : Vocabulary.Vec3, axis : Vocabulary.Vec3 } -> List(Vocabulary.Draw)
beer_draws = |{ grip, axis }| Room.placed(
	grip,
	Quat.between(
		{
			x: 0.0,
			y: 1.0,
			z: 0.0,
		},
		axis,
	),
	bottle_parts,
)

## The bottle is drawn a third bigger than a real one, to the robots'
## scale, so it reads from the road; its glass glints faintly amber, as the
## firelight through it would.
bottle_parts : List(Vocabulary.Draw)
bottle_parts = {
	glass = {
		r: 0.3,
		g: 0.13,
		b: 0.03,
	}
	shine = { ..Material.default, properties: [Roughness(0.12)] }
	parts = [
		Room.piece(
			Cylinder,
			{
				x: 0.0,
				y: 0.0,
				z: 0.0,
			},
			{
				x: 0.065,
				y: 0.15,
				z: 0.065,
			},
			Quat.identity,
			glass,
		),
		Room.piece(
			Cylinder,
			{
				x: 0.0,
				y: -0.005,
				z: 0.0,
			},
			{
				x: 0.068,
				y: 0.075,
				z: 0.068,
			},
			Quat.identity,
			{
				r: 0.9,
				g: 0.85,
				b: 0.68,
			},
		),
		Room.piece(
			Sphere,
			{
				x: 0.0,
				y: 0.075,
				z: 0.0,
			},
			{
				x: 0.065,
				y: 0.05,
				z: 0.065,
			},
			Quat.identity,
			glass,
		),
		Room.piece(
			Cylinder,
			{
				x: 0.0,
				y: 0.125,
				z: 0.0,
			},
			{
				x: 0.026,
				y: 0.07,
				z: 0.026,
			},
			Quat.identity,
			glass,
		),
		Room.piece(
			Cylinder,
			{
				x: 0.0,
				y: 0.163,
				z: 0.0,
			},
			{
				x: 0.03,
				y: 0.012,
				z: 0.03,
			},
			Quat.identity,
			{
				r: 0.6,
				g: 0.48,
				b: 0.15,
			},
		),
	]
	Room.grown(1.3, parts).map(
		|draw| {
			..draw,
			material: shine,
			glow: if draw.tint == glass {
				amber_glint
			} else {
				draw.glow
			},
		},
	)
}

amber_glint : Vocabulary.Rgb
amber_glint = {
	r: 0.4,
	g: 0.15,
	b: 0.02,
}

# ── The laugher ──

laugher_build : WorkRobot.Build
laugher_build = {
	paint: {
		r: 0.62,
		g: 0.47,
		b: 0.1,
	},
	trim: {
		r: 0.12,
		g: 0.12,
		b: 0.13,
	},
	vest: {
		r: 0.95,
		g: 0.4,
		b: 0.05,
	},
	face: Grille,
	glow: {
		r: 2.6,
		g: 1.4,
		b: 0.35,
	},
}

## The laugher `round` seconds into the round (and `seconds` on the walk's
## clock, which shakes it): at rest it leans back on its reel, hands on its
## knees, looking at the drinker; at the punch line it rocks back and
## laughs, shaking, slapping its knee with one hand, the other on its belly.
laugher_draws : { round : F32, seconds : F32 } -> List(Vocabulary.Draw)
laugher_draws = |{ round, seconds }| {
	laugh = window(
		round,
		{
			from: 5.6,
			to: 8.8,
			fade_in: 0.35,
			fade_out: 0.9,
		},
	)
	shake = (2.0 * 3.1415927 * 5.5 * seconds).sin()
	slap = laugh * (0.5 + 0.5 * (2.0 * 3.1415927 * 2.2 * seconds).sin())
	look = yaw_toward(laugher_place, drinker_place.root)
	pose = {
		pelvis: {
			x: 0.0,
			y: 0.63 + 0.012 * laugh * shake.abs(),
			z: -0.05,
		},
		stoop: -0.14 - 0.36 * laugh + 0.04 * laugh * shake,
		head: {
			yaw: look * 0.8 * (1.0 - laugh),
			pitch: -0.05 - 0.6 * laugh + 0.08 * laugh * shake,
		},
		hands: {
			left: Vec3.lerp(
				{
					x: 0.2,
					y: 0.67,
					z: 0.2,
				},
				{
					x: 0.1,
					y: 0.9,
					z: 0.2,
				},
				laugh,
			),
			right: {
				x: -0.26,
				y: 0.67 + 0.22 * slap,
				z: 0.24,
			},
		},
		feet: {
			left: {
				x: 0.24,
				y: 0.09,
				z: 0.5,
			},
			right: {
				x: -0.25,
				y: 0.09,
				z: 0.46,
			},
		},
		face_glow: 1.0 + 2.4 * laugh * (0.6 + 0.4 * shake),
	}
	set_draws_down(laugher_place, WorkRobot.parts(laugher_build, pose))
}

## The empty cable reel the laugher sits on: two round wooden flanges on a
## drum with a few turns of black cable left on it.
reel_draws : List(Vocabulary.Draw)
reel_draws = {
	wood = {
		r: 0.36,
		g: 0.25,
		b: 0.14,
	}
	at = laugher_place.root
	[
		Room.piece(
			Cylinder,
			Vec3.add(
				at,
				{
					x: 0.0,
					y: 0.03,
					z: 0.0,
				},
			),
			{
				x: 0.85,
				y: 0.05,
				z: 0.85,
			},
			Quat.identity,
			wood,
		),
		Room.piece(
			Cylinder,
			Vec3.add(
				at,
				{
					x: 0.0,
					y: 0.31,
					z: 0.0,
				},
			),
			{
				x: 0.36,
				y: 0.52,
				z: 0.36,
			},
			Quat.identity,
			wood,
		),
		Room.piece(
			Cylinder,
			Vec3.add(
				at,
				{
					x: 0.0,
					y: 0.31,
					z: 0.0,
				},
			),
			{
				x: 0.48,
				y: 0.3,
				z: 0.48,
			},
			Quat.identity,
			{
				r: 0.04,
				g: 0.04,
				b: 0.04,
			},
		),
		Room.piece(
			Cylinder,
			Vec3.add(
				at,
				{
					x: 0.0,
					y: 0.59,
					z: 0.0,
				},
			),
			{
				x: 0.85,
				y: 0.05,
				z: 0.85,
			},
			Quat.identity,
			wood,
		),
	]
}

# ── The stoker ──

stoker_build : WorkRobot.Build
stoker_build = {
	paint: {
		r: 0.18,
		g: 0.27,
		b: 0.42,
	},
	trim: {
		r: 0.08,
		g: 0.09,
		b: 0.11,
	},
	vest: {
		r: 0.55,
		g: 0.85,
		b: 0.08,
	},
	face: Eyes,
	glow: {
		r: 0.5,
		g: 1.9,
		b: 2.4,
	},
}

## The stoker `round` seconds into the round (and `seconds` on the walk's
## clock, for its pokes): kneeling on its left knee, bent over the fire,
## the stick in its right hand pushed into the coals and drawn back, its
## left hand on its thigh; it looks up at the laugher while it laughs.
stoker_draws : { round : F32, seconds : F32 } -> List(Vocabulary.Draw)
stoker_draws = |{ round, seconds }| {
	push = CampCrew.poke(seconds)
	glance = window(
		round,
		{
			from: 6.0,
			to: 8.6,
			fade_in: 0.5,
			fade_out: 0.6,
		},
	)
	stir = (3.0 * seconds).sin()
	pose = {
		pelvis: {
			x: 0.0,
			y: 0.55,
			z: -0.05,
		},
		stoop: 0.32 + 0.06 * push - 0.15 * glance,
		head: {
			yaw: yaw_toward(stoker_place, laugher_place.root) * glance,
			pitch: 0.5 - 0.5 * glance,
		},
		hands: {
			left: {
				x: 0.13,
				y: 0.6,
				z: 0.2,
			},
			right: {
				x: -0.1,
				y: 0.74 - 0.06 * push,
				z: 0.4 + 0.2 * push,
			},
		},
		feet: {
			left: {
				x: 0.17,
				y: 0.09,
				z: -0.42,
			},
			right: {
				x: -0.18,
				y: 0.09,
				z: 0.32,
			},
		},
		face_glow: 1.0,
	}
	fire = toward_in_frame(stoker_place, Camp.hearth)
	tip = {
		x: fire.x + 0.05 * stir * push,
		y: 0.18 - 0.08 * push,
		z: fire.z - 0.45 + 0.3 * push,
	}
	set_draws_down(
		stoker_place,
		List.join([
			WorkRobot.parts(stoker_build, pose),
			stick_draws({ grip: pose.hands.right, tip }),
		]),
	)
}

## The stoker's stick: a long dry branch from a little behind its `grip`
## to its charred `tip` in the fire.
stick_draws : { grip : Vocabulary.Vec3, tip : Vocabulary.Vec3 } -> List(Vocabulary.Draw)
stick_draws = |{ grip, tip }| {
	along = Vec3.normalize(Vec3.sub(tip, grip))
	back = Vec3.sub(grip, Vec3.scale(along, 0.3))
	charred = Vec3.lerp(grip, tip, 0.85)
	[
		Room.rod(
			Cylinder,
			back,
			charred,
			0.03,
			{
				r: 0.33,
				g: 0.22,
				b: 0.12,
			},
		),
		Room.rod(
			Cylinder,
			charred,
			tip,
			0.025,
			{
				r: 0.04,
				g: 0.03,
				b: 0.03,
			},
		),
		Room.lamp_glow(
			Sphere,
			tip,
			{
				x: 0.035,
				y: 0.035,
				z: 0.035,
			},
			Quat.identity,
			{
				r: 3.0,
				g: 0.8,
				b: 0.1,
			},
		),
	]
}

# ── What lies about ──

## A red cooler with a white lid by the drinker's feet, a full bottle
## standing on it.
cooler_draws : List(Vocabulary.Draw)
cooler_draws = {
	at = around({ x: 1.5, z: -0.5 })
	turn = Quat.from_yaw(0.4)
	List.join([
		Room.placed(
			at,
			turn,
			[
				Room.block(
					{
						x: 0.0,
						y: 0.19,
						z: 0.0,
					},
					{
						x: 0.56,
						y: 0.36,
						z: 0.36,
					},
					{
						r: 0.55,
						g: 0.06,
						b: 0.05,
					},
				),
				Room.block(
					{
						x: 0.0,
						y: 0.39,
						z: 0.0,
					},
					{
						x: 0.58,
						y: 0.06,
						z: 0.38,
					},
					Camp.company_white,
				),
				Room.block(
					{
						x: 0.0,
						y: 0.44,
						z: 0.0,
					},
					{
						x: 0.3,
						y: 0.03,
						z: 0.05,
					},
					{
						r: 0.1,
						g: 0.1,
						b: 0.1,
					},
				),
			],
		),
		beer_draws({
			grip: Vec3.add(
				at,
				{
					x: 0.15,
					y: 0.5,
					z: 0.05,
				},
			),
			axis: {
				x: 0.0,
				y: 1.0,
				z: 0.0,
			},
		}),
	])
}

## An empty bottle on its side in the grass by the reel.
empty_bottle_draws : List(Vocabulary.Draw)
empty_bottle_draws = beer_draws({
	grip: around({ x: -0.6, z: -1.55 }),
	axis: Vec3.normalize({
		x: 1.0,
		y: 0.0,
		z: 0.35,
	}),
}).map(|draw| { ..draw, pos: { ..draw.pos, y: draw.pos.y + 0.033 } })

# The drinker has the bottle up to its mouth at `drinking_at`, and down by
# the laugh.
expect {
	up = bottle_up(CampCrew.drinking_at)
	up > 0.99 and bottle_up(CampCrew.laughing_at) == 0.0 and bottle_up(0.0) == 0.0
}

# The laugher laughs after the drinker has drunk and talked, and is still
# while it drinks.
expect window(
	CampCrew.laughing_at,
	{
		from: 5.6,
		to: 8.8,
		fade_in: 0.35,
		fade_out: 0.9,
	},
) > 0.99 and window(
	CampCrew.drinking_at,
	{
		from: 5.6,
		to: 8.8,
		fade_in: 0.35,
		fade_out: 0.9,
	},
) == 0.0

# A poke pushes the stick in and draws it back, then rests until the next.
expect {
	pokes = List.repeat({}, 630).map_with_index(|_, i| CampCrew.poke(i.to_f32() * 0.01))
	pokes.any(|p| p > 0.99) and pokes.any(|p| p == 0.0) and pokes.all(|p| p > -0.001 and p < 1.001)
}

# The crew draws the same number of parts at any moment, so each part
# keeps its draw id from frame to frame.
expect {
	resting = CampCrew.figures(0.0).len()
	drinking = CampCrew.figures(CampCrew.drinking_at).len()
	laughing = CampCrew.figures(CampCrew.laughing_at + 0.3).len()
	resting == drinking and resting == laughing
}

# Each robot looks toward the other across the fire within its neck's reach.
expect yaw_toward(
	drinker_place,
	laugher_place.root,
).abs() < 1.1 and yaw_toward(laugher_place, drinker_place.root).abs() < 1.1
