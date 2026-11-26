import Daylight
import Kangaroo
import Patron
import Room
import Tavern
import Walk
import linalg.Quat
import linalg.Vec3
import pf.Emitter
import pf.Light
import pf.Material
import pf.Vocabulary

## The Roo's Roost's back room, behind a red curtain in the booths' wall
## near the back of the hall: the right half of the building, whose front
## doubles the tavern's width. Its own door on the front stays shut, its
## windows shuttered; the walker comes in through the hall and the curtain,
## the beer left on the bar (Walk.roc's visit).
##
## A boxing ring stands in the middle, low on its platform, under one
## square lamp, with posts, padded corners and three ropes a side. Two
## kangaroo boxers spar in it, a red and an eastern grey, gloves up,
## bouncing on their toes, circling, jabbing, and now and then the red rocks
## back on its tail and kicks with both feet; a robot referee in a striped
## shirt keeps to the far side of them. The crowd stands round the ring,
## mostly humans in hats and dark coats, some smoking, some cheering, with
## one old robot among them, and a zebra keeping the book at a chalk slate
## of the odds, upright on two legs as the animals inside are (Patron.roc). Smoke hangs everywhere: the smokers' own,
## a haze over the ring and the crowd (Rocco's particles, `emitters`), and
## the room's fog, thicker than the hall's (Daylight.environment). A slow
## ceiling fan stirs it. The ring's lamp is the only bright light, a Spot
## that casts the boxers' shadows on the canvas; a dim spill reaches the
## crowd, a red bulb hangs by the curtain and a small one over the slate,
## and the corners stay dark.
##
## Everything is Rocco's primitives in plain materials, so the room makes
## no new pipeline.
BackRoom := [].{

	## How far into the back room the walker is: 0 in the hall, 1 a metre
	## past the curtain. The room's thicker smoke comes in with it.
	inside : Vocabulary.Vec3 -> F32
	inside = |eye| Room.smooth((wall_z - 0.2 - eye.z) / 1.0)

	## Whether the hall is left out: once the walker is 0.6 m past the
	## curtain, facing the ring, the hall behind is never seen again, so its
	## draws and lights go (main.roc).
	hall_hidden : Vocabulary.Vec3 -> Bool
	hall_hidden = |eye| eye.z < wall_z - 0.6

	## Whether the room behind the curtain is drawn, `since_cut` seconds after
	## the cut: from a moment before the curtain parts (Walk.curtain_open),
	## since until then it hides the room.
	shown : F32 -> Bool
	shown = |since_cut| since_cut > curtain_parts

	## The back room: the building's right half (always, since the walker
	## sees its front from the lot), the curtain drawn aside by `curtain`
	## (Walk.curtain_open), and once `shown`, the ring, the bout, the
	## referee, the crowd, the slate, the fan and the room's lights. The ring
	## lamp casts its shadows once the hall is hidden and its two Spot lamps
	## give up their shadow maps (Roost.nodes).
	nodes : { moment : Daylight.Moment, since_cut : F32, seconds : F32, curtain : F32, eye : Vocabulary.Vec3 } -> List(Vocabulary.Node)
	nodes = |{ moment, since_cut, seconds, curtain, eye }| {
		on = BackRoom.shown(since_cut)
		building = List.join([wing(Daylight.dusk_tint(moment)), drape(curtain)])
		room = if (on) List.join([ring, ring_lamp, bout(since_cut), referee(since_cut), crowd(since_cut, eye), slate((bookie_moves(since_cut)).stroke), fan(seconds)]) else []
		numbered = List.join([building, room]).map_with_index(|draw, i| Draw({ ..draw, id: first_id + i }))
		List.join([numbered, if (on) lights(BackRoom.hall_hidden(eye)) else []])
	}

	## The back room's smoke, on the walk's clock `clock` (0 holds it still):
	## three smokers in the crowd, each a trickle off the cigarette and the
	## puffs breathed out (Room.cigarette_smoke and Room.breath, timed by
	## the walk's clock `seconds`), and two layers of haze, large faint puffs
	## that spread slowly over the ring and over the crowd and drift round
	## with the fan. They run from the jeep's turn into the lot, as the
	## hall's smoke does, so the haze has gathered by the time the walker
	## comes in. The bookie's cigar smokes too, from its tip and its mouth as
	## its head turns (`since_cut` and the walker's `eye` place them).
	emitters : { smoke : U32, puff : U32, clock : F32, seconds : F32, since_cut : F32, eye : Vocabulary.Vec3 } -> List(Vocabulary.Emitter)
	emitters = |{ smoke, puff, clock, seconds, since_cut, eye }| {
		smokers = crowd_places.keep_if(|p| is_smoking(p.habit))
		trickles = smokers.map_with_index(|p, i| Room.cigarette_smoke({ id: trickle_first_id + i.to_u64(), tip: Vec3.add(p.at, Quat.rotate(cigarette_tip, Room.facing_turn(facing_ring(p.at)))), seed: 401 + i.to_u64(), smoke, clock }))
		breaths = smokers.map_with_index(
			|p, i| {
				mouth = Vec3.add(p.at, Quat.rotate(spectator_mouth, Room.facing_turn(facing_ring(p.at))))
				Room.breath({ id: breath_first_id + i.to_u64(), mouth, toward: facing_ring(p.at), seed: 451 + i.to_u64(), puff, clock, rate: Room.puff_rate(seconds + 1.3 * i.to_f32() + 0.7) })
			},
		)
		zebra = bookie(since_cut, eye)
		mouth = Patron.mouth(zebra)
		cigar = [
			Room.cigarette_smoke({ id: trickle_first_id + smokers.len(), tip: Patron.cigar_tip(zebra), seed: 419, smoke, clock }),
			Room.breath({ id: breath_first_id + smokers.len(), mouth: mouth.at, toward: mouth.toward, seed: 467, puff, clock, rate: Room.puff_rate(seconds + 2.9) }),
		]
		List.join([
			trickles,
			breaths,
			cigar,
			[
				haze({ id: haze_first_id, centre: Vec3.add(ring_middle, { x: 0.0, y: 2.0, z: 0.0 }), radius: 3.0, image: puff, rate: 1.6, seed: 503, clock }),
				haze({ id: haze_first_id + 1, centre: Vec3.add(ring_middle, { x: 0.0, y: 1.4, z: 0.0 }), radius: 5.5, image: smoke, rate: 2.2, seed: 509, clock }),
			],
		])
	}

	## The bout at `since_cut`: where each boxer stands and what it throws.
	## They sway round the ring's middle, closing in and backing off,
	## bouncing on their toes, gloves up; each jabs now and then, out of step
	## with the other; and every `kick_every` seconds the red rocks back on
	## its tail and kicks with both feet (`tail_kick`), and the grey hops
	## back out of reach.
	corners : F32 -> { red : Corner, grey : Corner }
	corners = |t| {
		kick = tail_kick(t)
		calm = 1.0 - Room.smooth(kick / 0.3)
		# They sway round each other, a little each way, but stay side on to
		# the walker at the ring's near side, so neither hides the other.
		angle = 0.15 + 0.55 * (0.12 * t).sin() + 0.2 * (0.31 * t).sin()
		apart = 1.06 + 0.14 * (0.8 * t + 1.0).sin()
		middle = Vec3.add(ring_middle, { x: 0.35 * (0.17 * t).sin(), y: 0.0, z: 0.25 * (0.23 * t).cos() })
		axis = { x: angle.cos(), y: 0.0, z: angle.sin() }
		{
			red: { at: Vec3.add(middle, Vec3.scale(axis, 0.0 - apart)), rise: calm * bounce(t, 0.0), jab_left: calm * jab(t, 2.3, 0.0), jab_right: calm * jab(t, 3.1, 1.2), kick },
			grey: { at: Vec3.add(middle, Vec3.scale(axis, apart + 0.5 * Room.smooth(kick / 0.6))), rise: bounce(t, 0.31), jab_left: calm * jab(t, 2.7, 0.6), jab_right: calm * jab(t, 3.7, 2.0), kick: 0.0 },
		}
	}

	## How often the red kicks, and when, in seconds after the cut: the
	## first the walker sees comes 3 s after it stops at the ring.
	kick_every : F32
	kick_every = 11.0

	kick_first : F32
	kick_first = 60.0
}

## One boxer at a moment of the bout: its feet, how high it has bounced,
## its jabs and its tail kick.
Corner : { at : Vocabulary.Vec3, rise : F32, jab_left : F32, jab_right : F32, kick : F32 }

## The booths' wall, between the hall and the back room, on z.
wall_z : F32
wall_z = Tavern.front.z - 8.0

## When the room behind the curtain starts to be drawn: just before the
## curtain parts (Walk.curtain_open), in seconds after the cut.
curtain_parts : F32
curtain_parts = 47.0

## The room's draws are numbered from here, clear of the hall's (from
## 20000) and the road's grass (from 100000).
first_id : U64
first_id = 40000

## The smoke's particle sources: past the hall's (11 to 29).
trickle_first_id : U64
trickle_first_id = 31

breath_first_id : U64
breath_first_id = 41

haze_first_id : U64
haze_first_id = 50

## The ring: its middle on the canvas, its posts' half spacing, and the
## canvas's height over the floor.
ring_middle : Vocabulary.Vec3
ring_middle = Room.at(24.0, canvas_top, -17.2)

canvas_top : F32
canvas_top = Room.floor + 0.64

post_half : F32
post_half = 2.6

white : Vocabulary.Rgb
white = { r: 1.0, g: 1.0, b: 1.0 }

wood : Vocabulary.Rgb
wood = { r: 0.42, g: 0.28, b: 0.17 }

dark_wood : Vocabulary.Rgb
dark_wood = { r: 0.16, g: 0.1, b: 0.06 }

warm : Vocabulary.Rgb
warm = { r: 3.2, g: 1.7, b: 0.55 }

skin : Vocabulary.Rgb
skin = { r: 0.55, g: 0.38, b: 0.28 }

red_corner : Vocabulary.Rgb
red_corner = { r: 0.55, g: 0.04, b: 0.04 }

blue_corner : Vocabulary.Rgb
blue_corner = { r: 0.05, g: 0.1, b: 0.5 }

matte : Material.Override
matte = { ..Material.default, properties: [Roughness(0.8)] }

satin : Material.Override
satin = { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] }

## The building's right half, the back room's shell, as the hall's is
## built (Roost.roc): its floor and ceiling, the outer and back walls, a
## wall across it 12 m in that closes off a dark front room the walker
## never enters, the front wall with its own door, shut, a little light at
## its edges, and two shuttered windows, and a second pitched roof beside
## the hall's. The outside takes the dusk's `light`.
wing : Vocabulary.Rgb -> List(Vocabulary.Draw)
wing = |light| {
	walls = tinted(wood, light)
	trim = tinted(dark_wood, light)
	roof = tinted({ r: 0.32, g: 0.12, b: 0.08 }, light)
	pitch = 0.32
	rise = 8.0 * pitch.sin() / pitch.cos()
	shutter = |dz| [
		Room.block(Room.at(-0.08, 1.6, dz), { x: 0.06, y: 0.95, z: 1.3 }, trim),
		Room.block(Room.at(-0.12, 1.6, dz), { x: 0.04, y: 0.06, z: 1.25 }, walls),
	]
	List.join([
		[
			Room.block(Room.at(18.0, 0.12, -16.0), { x: 36.0, y: 0.24, z: 16.0 }, { r: 0.13, g: 0.08, b: 0.05 }),
			Room.block(Room.at(18.0, 3.7, -16.0), { x: 36.0, y: 0.2, z: 16.0 }, { r: 0.1, g: 0.07, b: 0.05 }),
			Room.block(Room.at(18.0, 1.9, -24.0), { x: 36.2, y: 3.8, z: 0.2 }, walls),
			Room.block(Room.at(36.0, 1.9, -16.0), { x: 0.2, y: 3.8, z: 16.0 }, walls),
			Room.block(Room.at(12.0, 1.9, -16.0), { x: 0.2, y: 3.8, z: 16.0 }, walls),
			Room.block(Room.at(0.0, 1.9, -16.0), { x: 0.2, y: 3.8, z: 16.0 }, walls),
			# The roof's two slopes and the back gable.
			Room.piece(Cube, Room.at(18.0, 3.8 + rise / 2.0, -12.0), { x: 36.6, y: 0.16, z: 8.0 / pitch.cos() + 0.4 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, pitch), roof),
			Room.piece(Cube, Room.at(18.0, 3.8 + rise / 2.0, -20.0), { x: 36.6, y: 0.16, z: 8.0 / pitch.cos() + 0.4 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.0 - pitch), roof),
			Room.block(Room.at(36.0, 3.8 + rise / 2.0, -16.0), { x: 0.2, y: rise, z: 8.0 }, walls),
		].map(Room.no_shadow),
		[
			# The door, shut, and its step.
			Room.block(Room.at(-0.07, 1.27, -16.0), { x: 0.08, y: 2.1, z: 1.0 }, trim),
			Room.lamp_glow(Cube, Room.at(-0.06, 1.27, -16.0), { x: 0.05, y: 2.18, z: 1.08 }, Quat.identity, Room.scale(warm, 0.08)),
			Room.block(Room.at(-0.5, 0.11, -16.0), { x: 0.8, y: 0.22, z: 1.6 }, trim),
		],
		shutter(-11.0),
		shutter(-21.0),
	])
}

## The red velvet curtain over the doorway in the booths' wall, hung on the
## hall's side: two panels, each with two darker folds, drawn aside toward
## the doorway's sides by `open` (0 shut, 1 bunched at the sides), and the
## rod they hang from.
drape : F32 -> List(Vocabulary.Draw)
drape = |open| {
	velvet = { r: 0.3, g: 0.025, b: 0.035 }
	fold = { r: 0.17, g: 0.012, b: 0.02 }
	width = 0.82 * (1.0 - 0.72 * open)
	panel = |middle| [
		{ ..Room.block(Room.at(middle, 1.45, -7.86), { x: width, y: 2.38, z: 0.05 }, velvet), material: matte },
		{ ..Room.block(Room.at(middle - width / 4.0, 1.45, -7.86), { x: 0.12 * width, y: 2.38, z: 0.07 }, fold), material: matte },
		{ ..Room.block(Room.at(middle + width / 4.0, 1.45, -7.86), { x: 0.12 * width, y: 2.38, z: 0.07 }, fold), material: matte },
	]
	near_side = Walk.curtain_dx - 0.82
	far_side = Walk.curtain_dx + 0.82
	List.join([
		panel(near_side + width / 2.0),
		panel(far_side - width / 2.0),
		[{ ..Room.rod(Cylinder, Room.at(near_side - 0.1, 2.68, -7.84), Room.at(far_side + 0.1, 2.68, -7.84), 0.04, { r: 0.4, g: 0.3, b: 0.15 }), material: satin }],
	])
}

## The ring: its low platform with a dark skirt, the canvas, four posts with
## padded corners (the red's and the blue's, and two white), and three
## ropes a side, red over white over blue.
ring : List(Vocabulary.Draw)
ring = {
	skirt = { r: 0.08, g: 0.03, b: 0.03 }
	canvas = { r: 0.5, g: 0.47, b: 0.4 }
	base = { ..ring_middle, y: Room.floor }
	corner = |sx, sz| Vec3.add(ring_middle, { x: sx * post_half, y: 0.0, z: sz * post_half })
	corners_round = [(1.0, 1.0), (-1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)]
	pad_colours = [red_corner, white, blue_corner, white]
	posts = List.join(
		corners_round.map_with_index(
			|(sx, sz), i| [
				{ ..Room.rod(Cylinder, corner(sx, sz), Vec3.add(corner(sx, sz), { x: 0.0, y: 1.35, z: 0.0 }), 0.11, { r: 0.6, g: 0.6, b: 0.58 }), material: satin },
				{ ..Room.piece(Cylinder, Vec3.add(corner(sx, sz), { x: 0.0, y: 0.85, z: 0.0 }), { x: 0.2, y: 0.9, z: 0.2 }, Quat.identity, pad_colours.get(i) ?? white), material: matte },
			],
		),
	)
	rope_colours = [{ r: 0.6, g: 0.05, b: 0.05 }, { r: 0.75, g: 0.73, b: 0.68 }, { r: 0.06, g: 0.1, b: 0.5 }]
	ropes = List.join(
		rope_colours.map_with_index(
			|colour, level| {
				up = { x: 0.0, y: 1.25 - 0.4 * level.to_f32(), z: 0.0 }
				List.repeat({}, 4).map_with_index(
					|_, side| {
						(ax, az) = corners_round.get(side) ?? (1.0, 1.0)
						(bx, bz) = corners_round.get((side + 1) % 4) ?? (1.0, 1.0)
						{ ..Room.rod(Cylinder, Vec3.add(corner(ax, az), up), Vec3.add(corner(bx, bz), up), 0.04, colour), material: matte }
					},
				)
			},
		),
	)
	List.join([
		[
			Room.block(Vec3.add(base, { x: 0.0, y: 0.31, z: 0.0 }), { x: 5.8, y: 0.62, z: 5.8 }, skirt),
			{ ..Room.block({ ..ring_middle, y: canvas_top - 0.02 }, { x: 5.6, y: 0.04, z: 5.6 }, canvas), material: { ..Material.default, properties: [Roughness(0.95)] } },
		],
		posts,
		ropes,
	])
}

## The ring's lamp: a big square shade hung low over the ring on four
## chains, its underside a glowing panel, the room's one bright light.
ring_lamp : List(Vocabulary.Draw)
ring_lamp = {
	over = { ..ring_middle, y: 0.0 }
	chain = |sx, sz| Room.no_shadow(Room.rod(Cube, { x: over.x + 0.85 * sx, y: 3.22, z: over.z + 0.85 * sz }, { x: over.x + 0.3 * sx, y: 3.6, z: over.z + 0.3 * sz }, 0.02, { r: 0.05, g: 0.05, b: 0.05 }))
	[
		Room.no_shadow({ ..Room.block({ ..over, y: 3.2 }, { x: 1.9, y: 0.22, z: 1.9 }, { r: 0.05, g: 0.07, b: 0.05 }), material: matte }),
		Room.lamp_glow(Cube, { ..over, y: 3.04 }, { x: 1.7, y: 0.1, z: 1.7 }, Quat.identity, { r: 1.35, g: 1.22, b: 0.95 }),
		chain(1.0, 1.0),
		chain(-1.0, 1.0),
		chain(-1.0, -1.0),
		chain(1.0, -1.0),
	]
}

## The two boxers at `since_cut`: the red kangaroo in the red corner's
## gloves and trunks, the eastern grey in the blue's, each facing the other.
bout : F32 -> List(Vocabulary.Draw)
bout = |since_cut| {
	{ red, grey } = BackRoom.corners(since_cut)
	List.join([
		Kangaroo.boxer({ at: red.at, facing: Vec3.sub(grey.at, red.at), rise: red.rise, guard: 1.0, jab_left: red.jab_left, jab_right: red.jab_right, tail_kick: red.kick, coat: white, gloves: red_corner, trunks: red_corner }),
		Kangaroo.boxer({ at: grey.at, facing: Vec3.sub(red.at, grey.at), rise: grey.rise, guard: 1.0, jab_left: grey.jab_left, jab_right: grey.jab_right, tail_kick: grey.kick, coat: Kangaroo.grey_coat, gloves: blue_corner, trunks: blue_corner }),
	])
}

## A boxer's bounce on its toes, a few centimetres, `phase` apart.
bounce : F32, F32 -> F32
bounce = |t, phase| 0.05 * (3.1415927 * (1.5 * t + phase)).sin().abs()

## A jab every `every` seconds, `offset` into the cycle: the glove thrown out
## and back over 0.3 s.
jab : F32, F32, F32 -> F32
jab = |t, every, offset| {
	into = cycle(t + offset, every)
	if (into < 0.3) (3.1415927 * into / 0.3).sin() else 0.0
}

## Seconds into a cycle of `every` seconds at `t`, from 0.
cycle : F32, F32 -> F32
cycle = |t, every| t - every * (t / every).div_floor_by(1.0)

## How far into its tail kick the red is at `t`: it rocks back onto its
## tail (0.5 s), thrusts both feet out (0.35 s), holds a moment, and comes
## back down onto its feet (0.8 s).
tail_kick : F32 -> F32
tail_kick = |t| {
	into = cycle(t - BackRoom.kick_first, BackRoom.kick_every)
	if (into < 0.5) 0.55 * Room.ease(into / 0.5)
	else if (into < 0.85) 0.55 + 0.45 * Room.ease((into - 0.5) / 0.35)
	else if (into < 1.2) 1.0
	else if (into < 2.0) 1.0 - Room.ease((into - 1.2) / 0.8)
	else 0.0
}

## Where the walker watches from, on the floor (Walk.roc's last key).
ringside : Vocabulary.Vec3
ringside = Room.at(24.6, 0.0, -10.0)

## The referee at `since_cut`: off to the side of the boxers, the side away
## from the walker (the part of the walker's line to the ring that crosses
## theirs, plus a little more beyond), so it never stands between the walker
## and the fight, facing their middle; it raises a hand as the red kicks.
referee : F32 -> List(Vocabulary.Draw)
referee = |since_cut| {
	{ red, grey } = BackRoom.corners(since_cut)
	middle = Vec3.scale(Vec3.add(red.at, grey.at), 0.5)
	axis = Vec3.normalize(Vec3.sub(grey.at, red.at))
	across = { x: 0.0 - axis.z, y: 0.0, z: axis.x }
	away = Vec3.normalize({ ..Vec3.sub(ring_middle, ringside), y: 0.0 })
	side = Vec3.normalize(Vec3.add(Vec3.scale(across, 1.5 * Vec3.dot(across, away)), Vec3.scale(away, 0.5)))
	stands = Vec3.add(middle, Vec3.scale(side, 1.6))
	from_middle = Vec3.sub(stands, ring_middle)
	reach = Vec3.length(from_middle)
	kept = if (reach > 2.1) Vec3.add(ring_middle, Vec3.scale(from_middle, 2.1 / reach)) else stands
	referee_robot(kept, Vec3.sub(middle, kept), tail_kick(since_cut))
}

## The referee, a slim robot in a referee's shirt of black and white
## stripes and a black bow tie, on dark legs, its head a rounded steel box
## with one pale green visor; its right hand comes up by `warning`.
referee_robot : Vocabulary.Vec3, Vocabulary.Vec3, F32 -> List(Vocabulary.Draw)
referee_robot = |at, facing, warning| {
	steel = { r: 0.5, g: 0.52, b: 0.55 }
	trousers = { r: 0.08, g: 0.08, b: 0.09 }
	shirt = { r: 0.78, g: 0.77, b: 0.74 }
	black = { r: 0.02, g: 0.02, b: 0.02 }
	hand = Vec3.lerp({ x: 0.3, y: 0.82, z: 0.1 }, { x: 0.36, y: 1.72, z: 0.3 }, Room.ease(warning / 0.6))
	elbow = Vec3.lerp({ x: 0.3, y: 1.12, z: 0.04 }, { x: 0.36, y: 1.38, z: 0.22 }, Room.ease(warning / 0.6))
	stripes = [-0.15, -0.05, 0.05, 0.15].map(|x| Room.block({ x, y: 1.17, z: 0.0 }, { x: 0.045, y: 0.6, z: 0.27 }, black))
	Room.figure(
		at,
		facing,
		List.join([
			[
				Room.rod(Cylinder, { x: 0.1, y: 0.86, z: 0.0 }, { x: 0.11, y: 0.06, z: 0.02 }, 0.11, trousers),
				Room.rod(Cylinder, { x: -0.1, y: 0.86, z: 0.0 }, { x: -0.11, y: 0.06, z: 0.02 }, 0.11, trousers),
				Room.block({ x: 0.0, y: 1.17, z: 0.0 }, { x: 0.42, y: 0.62, z: 0.25 }, shirt),
			],
			stripes,
			[
				Room.block({ x: 0.04, y: 1.45, z: 0.13 }, { x: 0.06, y: 0.04, z: 0.02 }, black),
				Room.block({ x: -0.04, y: 1.45, z: 0.13 }, { x: 0.06, y: 0.04, z: 0.02 }, black),
				{ ..Room.piece(Cylinder, { x: 0.0, y: 1.52, z: 0.0 }, { x: 0.07, y: 0.12, z: 0.07 }, Quat.identity, steel), material: satin },
				{ ..Room.piece(Sphere, { x: 0.0, y: 1.68, z: 0.0 }, { x: 0.24, y: 0.22, z: 0.22 }, Quat.identity, steel), material: satin },
				Room.lamp_glow(Cube, { x: 0.0, y: 1.7, z: 0.105 }, { x: 0.15, y: 0.03, z: 0.02 }, Quat.identity, { r: 0.6, g: 1.7, b: 1.1 }),
				{ ..Room.rod(Cylinder, { x: -0.25, y: 1.4, z: 0.0 }, { x: -0.3, y: 0.85, z: 0.05 }, 0.07, steel), material: satin },
				{ ..Room.rod(Cylinder, { x: 0.25, y: 1.4, z: 0.0 }, elbow, 0.07, steel), material: satin },
				{ ..Room.rod(Cylinder, elbow, hand, 0.06, steel), material: satin },
			],
		]),
	)
}

## What a spectator is doing: smoking, cheering the fight with a fist, or
## just watching, arms folded.
Habit : [Smoking, Cheering, Watching]

## Where the crowd stands round the ring, mostly humans: two at the near
## corners with their backs to the walker, leaving the walker a gap to see
## through; four along the far side, facing the walker across the ring;
## two either side. The robot stands among the far side; the zebra is on
## the left, at its slate.
crowd_places : List({ at : Vocabulary.Vec3, habit : Habit, coat : Vocabulary.Rgb, hat : Bool })
crowd_places = [
	{ at: Room.at(21.2, 0.0, -14.2), habit: Watching, coat: { r: 0.14, g: 0.14, b: 0.16 }, hat: Bool.True },
	{ at: Room.at(27.1, 0.0, -13.6), habit: Smoking, coat: { r: 0.25, g: 0.18, b: 0.11 }, hat: Bool.False },
	{ at: Room.at(21.4, 0.0, -21.4), habit: Watching, coat: { r: 0.2, g: 0.2, b: 0.24 }, hat: Bool.True },
	{ at: Room.at(23.0, 0.0, -21.7), habit: Cheering, coat: { r: 0.3, g: 0.12, b: 0.08 }, hat: Bool.False },
	{ at: Room.at(25.0, 0.0, -21.3), habit: Smoking, coat: { r: 0.12, g: 0.13, b: 0.12 }, hat: Bool.True },
	{ at: Room.at(29.6, 0.0, -15.4), habit: Cheering, coat: { r: 0.18, g: 0.16, b: 0.2 }, hat: Bool.True },
	{ at: Room.at(19.8, 0.0, -15.9), habit: Smoking, coat: { r: 0.22, g: 0.2, b: 0.16 }, hat: Bool.True },
	{ at: Room.at(19.6, 0.0, -18.8), habit: Cheering, coat: { r: 0.1, g: 0.1, b: 0.11 }, hat: Bool.False },
]

is_smoking : Habit -> Bool
is_smoking = |habit| match habit {
	Smoking => Bool.True
	_ => Bool.False
}

## Which way a spectator at `at` faces: toward the ring's middle.
facing_ring : Vocabulary.Vec3 -> Vocabulary.Vec3
facing_ring = |at| { ..Vec3.sub(ring_middle, at), y: 0.0 }

## The crowd at `since_cut`: the humans, the old robot and the zebra at its
## slate, watching the walker's `eye`. The cheering raise a fist, now and
## then, and all of them as the red kicks.
crowd : F32, Vocabulary.Vec3 -> List(Vocabulary.Draw)
crowd = |since_cut, eye| {
	roar = Room.smooth(tail_kick(since_cut) / 0.5)
	people = List.join(
		crowd_places.map_with_index(
			|p, i| {
				pump = 0.5 + 0.5 * (1.4 * since_cut + 1.7 * i.to_f32()).sin()
				fist = match p.habit {
					Cheering => F32.max(roar, pump * pump)
					_ => 0.6 * roar
				}
				spectator({ at: p.at, habit: p.habit, coat: p.coat, hat: p.hat, fist })
			},
		),
	)
	List.join([people, old_robot(Room.at(26.9, 0.0, -21.8)), Patron.zebra(bookie(since_cut, eye))])
}

## A spectator's cigarette tip and mouth in its own frame, its feet at
## the room's ground (the floor's foot, 0.24 m under its top).
cigarette_tip : Vocabulary.Vec3
cigarette_tip = { x: 0.09, y: Room.floor + 1.6, z: 0.27 }

spectator_mouth : Vocabulary.Vec3
spectator_mouth = { x: 0.0, y: Room.floor + 1.62, z: 0.14 }

## A standing spectator at `at`, facing the ring: trousers, a dark coat, a
## head and, for some, a hat; the left arm hangs, the right holds a
## cigarette to the mouth, punches the air by `fist`, or folds over the
## left across the chest.
spectator : { at : Vocabulary.Vec3, habit : Habit, coat : Vocabulary.Rgb, hat : Bool, fist : F32 } -> List(Vocabulary.Draw)
spectator = |{ at, habit, coat, hat, fist }| {
	trousers = { r: 0.09, g: 0.085, b: 0.09 }
	felt = { r: 0.12, g: 0.1, b: 0.08 }
	up = |y| y + Room.floor
	shoulder = { x: 0.23, y: up(1.46), z: 0.0 }
	right_arm = match habit {
		Smoking => [
			Room.rod(Cylinder, shoulder, { x: 0.3, y: up(1.12), z: 0.17 }, 0.09, coat),
			Room.rod(Cylinder, { x: 0.3, y: up(1.12), z: 0.17 }, { x: 0.1, y: up(1.56), z: 0.22 }, 0.08, coat),
			Room.lamp_glow(Sphere, cigarette_tip, { x: 0.025, y: 0.025, z: 0.025 }, Quat.identity, { r: 6.0, g: 1.4, b: 0.25 }),
		]
		Cheering => {
			hand = Vec3.lerp({ x: 0.3, y: up(1.0), z: 0.12 }, { x: 0.3, y: up(2.0), z: 0.1 }, fist)
			elbow = Vec3.lerp({ x: 0.3, y: up(1.2), z: 0.05 }, { x: 0.38, y: up(1.72), z: 0.12 }, fist)
			[Room.rod(Cylinder, shoulder, elbow, 0.09, coat), Room.rod(Cylinder, elbow, hand, 0.08, coat), Room.piece(Sphere, hand, { x: 0.09, y: 0.09, z: 0.09 }, Quat.identity, skin)]
		}
		Watching => [
			Room.rod(Cylinder, shoulder, { x: 0.22, y: up(1.16), z: 0.14 }, 0.09, coat),
			Room.rod(Cylinder, { x: 0.22, y: up(1.16), z: 0.14 }, { x: -0.16, y: up(1.24), z: 0.16 }, 0.08, coat),
		]
	}
	raised = match habit {
		Watching => 0.0
		_ => 0.6 * fist
	}
	left_hand = Vec3.lerp({ x: -0.27, y: up(0.98), z: 0.05 }, { x: -0.3, y: up(1.95), z: 0.1 }, raised)
	Room.figure(
		at,
		facing_ring(at),
		List.join([
			[
				Room.rod(Cylinder, { x: 0.1, y: up(0.9), z: 0.0 }, { x: 0.12, y: up(0.04), z: 0.02 }, 0.13, trousers),
				Room.rod(Cylinder, { x: -0.1, y: up(0.9), z: 0.0 }, { x: -0.12, y: up(0.04), z: 0.0 }, 0.13, trousers),
				Room.block({ x: 0.0, y: up(1.2), z: 0.0 }, { x: 0.44, y: 0.64, z: 0.26 }, coat),
				Room.piece(Sphere, { x: 0.0, y: up(1.66), z: 0.02 }, { x: 0.21, y: 0.25, z: 0.22 }, Quat.identity, skin),
				Room.rod(Cylinder, { x: -0.23, y: up(1.46), z: 0.0 }, left_hand, 0.09, coat),
			],
			right_arm,
			if (hat) [
				Room.piece(Cylinder, { x: 0.0, y: up(1.79), z: 0.02 }, { x: 0.42, y: 0.03, z: 0.42 }, Quat.identity, felt),
				Room.piece(Cylinder, { x: 0.0, y: up(1.87), z: 0.02 }, { x: 0.23, y: 0.15, z: 0.23 }, Quat.identity, felt),
			] else [],
		]),
	)
}

## The old robot in the crowd, on the far side: a boxy, rivet-grey thing in
## olive paint on two stubby legs, two round yellow eyes in a wide head, one
## hand on the ring's skirt.
old_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
old_robot = |at| {
	olive = { r: 0.24, g: 0.25, b: 0.14 }
	painted = { ..Material.default, properties: [Metallic(0.5), Roughness(0.55)] }
	parts = [
		Room.rod(Cube, { x: 0.13, y: Room.floor + 0.62, z: 0.0 }, { x: 0.14, y: Room.floor, z: 0.0 }, 0.14, olive),
		Room.rod(Cube, { x: -0.13, y: Room.floor + 0.62, z: 0.0 }, { x: -0.14, y: Room.floor, z: 0.0 }, 0.14, olive),
		Room.block({ x: 0.0, y: Room.floor + 1.0, z: 0.0 }, { x: 0.56, y: 0.62, z: 0.4 }, olive),
		Room.block({ x: 0.0, y: Room.floor + 1.5, z: 0.0 }, { x: 0.46, y: 0.3, z: 0.34 }, olive),
		Room.rod(Cylinder, { x: 0.33, y: Room.floor + 1.22, z: 0.0 }, { x: 0.3, y: Room.floor + 0.68, z: 0.3 }, 0.1, olive),
		Room.rod(Cylinder, { x: -0.33, y: Room.floor + 1.22, z: 0.0 }, { x: -0.36, y: Room.floor + 0.7, z: 0.06 }, 0.1, olive),
	].map(|draw| { ..draw, material: painted })
	eyes = [0.1, -0.1].map(|x| Room.lamp_glow(Sphere, { x, y: Room.floor + 1.53, z: 0.17 }, { x: 0.07, y: 0.07, z: 0.03 }, Quat.identity, { r: 2.6, g: 1.9, b: 0.3 }))
	Room.figure(at, facing_ring(at), List.join([parts, eyes]))
}

## The zebra keeps the book, on the left of the ring near its corner, an
## upright patron like the rest of the crowd (Patron.zebra): in a green
## waistcoat and a bowler, a cigar in its mouth, the ledger held to its chest
## in its right hoof and a stick of chalk in its left, beside its slate. It
## stands half turned to the walker, so its face shows from ringside, and
## watches the walker: every `glance_every` seconds it glances at the fight,
## and after the red's first kick it turns to the slate and chalks the red
## another stroke (`bookie_moves`).
bookie : F32, Vocabulary.Vec3 -> Patron.Zebra
bookie = |since_cut, eye| {
	moves = bookie_moves(since_cut)
	at_ring = Vec3.add(ring_middle, { x: 0.0, y: 1.0, z: 0.0 })
	at_slate = slate_place(slate_mark, 0.0)
	# It looks a little to the ring's side of the walker's eye, so its long
	# face shows three quarters on.
	watching = Vec3.add(eye, Vec3.scale(Vec3.normalize({ ..Vec3.sub(ring_middle, ringside), y: 0.0 }), 2.6))
	gaze = Vec3.lerp(Vec3.lerp(watching, at_ring, moves.glance), at_slate, moves.at_slate)
	{
		at: bookie_stands,
		facing: bookie_facing,
		size: 0.93,
		gaze,
		reach: { side: 1.0, to: slate_place(slate_mark, moves.stroke), share: moves.reach, chalk: Bool.True },
		other_arm: Ledger,
		waistcoat: { r: 0.05, g: 0.22, b: 0.1 },
		hat: Bool.True,
		cigar: Bool.True,
	}
}

## Where the bookie stands, on the floor, and the way it faces: toward the
## walker at ringside, turned a third of the way toward the ring.
bookie_stands : Vocabulary.Vec3
bookie_stands = Room.at(28.25, Room.floor, -15.9)

bookie_facing : Vocabulary.Vec3
bookie_facing = Vec3.lerp(Vec3.normalize({ ..Vec3.sub(ringside, bookie_stands), y: 0.0 }), Vec3.normalize(facing_ring(bookie_stands)), 0.35)

## What the bookie is doing at `since_cut`: `glance` how far it has looked
## from the walker to the fight; `at_slate` how far it has turned its head to
## the slate; `reach` how far its chalk hoof is up at the slate, and `stroke`
## how far down the board it has drawn the new stroke. Each move is eased
## and slow; the chalking comes 2.5 s after the red's first kick and takes
## about three seconds, and no glance comes during it.
bookie_moves : F32 -> { glance : F32, at_slate : F32, reach : F32, stroke : F32 }
bookie_moves = |since_cut| {
	mark = since_cut - (BackRoom.kick_first + 2.5)
	at_slate = Room.ease((mark + 0.9) / 0.6) * (1.0 - Room.ease((mark - 1.6) / 0.7))
	reach = Room.ease((mark + 0.6) / 0.8) * (1.0 - Room.ease((mark - 1.0) / 0.8))
	stroke = Room.ease((mark - 0.2) / 0.6)
	into = cycle(since_cut, glance_every)
	glance = Room.ease((into - 4.0) / 0.7) * (1.0 - Room.ease((into - 6.2) / 0.7)) * (1.0 - at_slate)
	{ glance, at_slate, reach, stroke }
}

glance_every : F32
glance_every = 8.0

## The slate's own frame: beside the bookie on its left (+x), a little
## behind, facing the walker at ringside.
slate_stands : Vocabulary.Vec3
slate_stands = Vec3.add(bookie_stands, Quat.rotate({ x: 0.66, y: 0.0, z: -0.15 }, Room.facing_turn(bookie_facing)))

slate_facing : Vocabulary.Vec3
slate_facing = { ..Vec3.sub(ringside, slate_stands), y: 0.0 }

## Where the bookie's new stroke for the red goes on the board, at its top,
## in the slate's frame, and how long it is.
slate_mark : Vocabulary.Vec3
slate_mark = { x: -0.07, y: 1.385, z: 0.035 }

stroke_length : F32
stroke_length = 0.13

## A place in the slate's frame, `down` of the way down the new stroke, in
## the room.
slate_place : Vocabulary.Vec3, F32 -> Vocabulary.Vec3
slate_place = |p, down| Vec3.add(slate_stands, Quat.rotate({ ..p, y: p.y - stroke_length * down }, Room.facing_turn(slate_facing)))

## The slate on its easel beside the bookie, facing the walker: a dark board
## with the two corners' colours chalked at the top and a tally under each,
## three for the red and five for the grey, and the red's fourth stroke as
## the bookie draws it, `stroke` of the way down.
slate : F32 -> List(Vocabulary.Draw)
slate = |drawn| {
	stands = slate_stands
	chalk = { r: 0.72, g: 0.72, b: 0.68 }
	stroke = |x, y, tilt| Room.piece(Cube, { x, y, z: 0.03 }, { x: 0.03, y: stroke_length, z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, tilt), chalk)
	fresh = F32.max(0.01, drawn)
	tallies = List.join([
		[-0.25, -0.19, -0.13].map(|x| stroke(x, 1.32, 0.0)),
		[{ ..stroke(slate_mark.x, slate_mark.y - stroke_length * fresh / 2.0, 0.0), scale: { x: 0.03, y: stroke_length * fresh, z: 0.01 } }],
		[0.09, 0.15, 0.21, 0.27].map(|x| stroke(x, 1.32, 0.0)),
		[stroke(0.18, 1.32, 1.15)],
	])
	Room.figure(
		stands,
		slate_facing,
		List.join([
			[
				Room.rod(Cube, { x: -0.3, y: 0.0, z: -0.1 }, { x: -0.25, y: 1.7, z: 0.0 }, 0.04, dark_wood),
				Room.rod(Cube, { x: 0.3, y: 0.0, z: -0.1 }, { x: 0.25, y: 1.7, z: 0.0 }, 0.04, dark_wood),
				Room.rod(Cube, { x: 0.0, y: 0.0, z: -0.5 }, { x: 0.0, y: 1.65, z: -0.03 }, 0.04, dark_wood),
				{ ..Room.block({ x: 0.0, y: 1.36, z: 0.0 }, { x: 0.82, y: 0.6, z: 0.04 }, { r: 0.07, g: 0.08, b: 0.08 }), material: matte },
				Room.block({ x: -0.19, y: 1.55, z: 0.03 }, { x: 0.1, y: 0.07, z: 0.01 }, red_corner),
				Room.block({ x: 0.18, y: 1.55, z: 0.03 }, { x: 0.1, y: 0.07, z: 0.01 }, blue_corner),
			],
			tallies,
			[Room.lamp_glow(Sphere, { x: 0.0, y: 2.55, z: 0.25 }, { x: 0.09, y: 0.09, z: 0.09 }, Quat.identity, Room.scale(warm, 0.8))],
		]),
	)
}

## A ceiling fan over the far side of the crowd, turning slowly on the
## walk's clock `seconds`, so a pause stills it: a hub on a short rod and
## four tilted wooden blades.
fan : F32 -> List(Vocabulary.Draw)
fan = |seconds| {
	hub = Room.at(21.2, 3.38, -20.5)
	turn = 0.8 * seconds
	blades = List.repeat({}, 4).map_with_index(
		|_, i| {
			angle = turn + 1.5707964 * i.to_f32()
			out = { x: angle.cos(), y: 0.0, z: angle.sin() }
			rot = Quat.mul(Quat.from_yaw(0.0 - angle), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.3))
			{ ..Room.piece(Cube, Vec3.add(hub, Vec3.scale(out, 0.42)), { x: 0.62, y: 0.04, z: 0.14 }, rot, dark_wood), material: matte }
		},
	)
	List.join([
		[
			Room.no_shadow(Room.rod(Cylinder, { ..hub, y: 3.62 }, { ..hub, y: 3.4 }, 0.04, { r: 0.1, g: 0.1, b: 0.1 })),
			{ ..Room.piece(Cylinder, hub, { x: 0.2, y: 0.12, z: 0.2 }, Quat.identity, { r: 0.3, g: 0.25, b: 0.15 }), material: satin },
		],
		blades.map(Room.no_shadow),
	])
}

## The room's lights, few and low: the ring lamp's Spot shining down on
## the canvas (casting the boxers' shadows once `casting`, when the hall's
## Spot lamps have given up their maps), a dim spill under it that just
## reaches the crowd, a red bulb inside the curtain, and a small warm one
## over the slate.
lights : Bool -> List(Vocabulary.Node)
lights = |casting| {
	from = { ..ring_middle, y: 3.0 }
	down = { x: 0.0, y: -1.0, z: 0.0 }
	colour = { r: 7.5, g: 6.4, b: 4.8 }
	[
		Light(if (casting) Light.shadowed_spot(from, down, colour, 5.5, 0.95) else Light.spot(from, down, colour, 5.5, 0.95)),
		Light(Light.point({ ..ring_middle, y: 2.6 }, { r: 1.8, g: 1.45, b: 1.05 }, 8.0)),
		Light(Light.point(Room.at(Walk.curtain_dx, 2.8, -8.5), { r: 1.2, g: 0.1, b: 0.06 }, 3.0)),
		Light(Light.point(Vec3.add(slate_stands, { x: 0.0, y: 2.3, z: 0.0 }), Room.scale(warm, 0.28), 2.4)),
	]
}

## A layer of haze: large, faint puffs born across a disc `radius` wide
## round `centre`, swelling slowly as they drift and fade over 16 s, with
## a slow swirl, as the fan stirs them.
haze : { id : U64, centre : Vocabulary.Vec3, radius : F32, image : U32, rate : F32, seed : U64, clock : F32 } -> Vocabulary.Emitter
haze = |{ id, centre, radius, image, rate, seed, clock }| {
	..Emitter.default,
	id,
	seed,
	image,
	position: centre,
	rate,
	lifetime: 16.0,
	start_size: 0.4,
	end_size: 3.2,
	start_colour: { r: 0.42, g: 0.4, b: 0.37, a: 0.06 },
	end_colour: { r: 0.36, g: 0.35, b: 0.33, a: 0.0 },
	velocity: { x: 0.0, y: 0.015, z: 0.0 },
	velocity_spread: { x: 0.05, y: 0.01, z: 0.05 },
	drag: 0.1,
	spawn_radius: radius,
	swirl: 0.06,
	time_scale: clock,
}

tinted : Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Rgb
tinted = |colour, light| { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b }

# The walker is in the back room past the curtain, and in the hall before it.
expect BackRoom.inside(Room.at(29.2, 1.96, -10.0)) == 1.0 and BackRoom.inside(Room.at(29.2, 1.96, -6.0)) == 0.0

# The boxers stay inside the ropes, and never closer than a metre apart.
expect {
	moments = List.repeat({}, 600).map_with_index(|_, i| 30.0 + 0.1 * i.to_f32())
	moments.all(
		|t| {
			{ red, grey } = BackRoom.corners(t)
			inside_ropes = |p| (p.x - ring_middle.x).abs() < post_half - 0.6 and (p.z - ring_middle.z).abs() < post_half - 0.6
			inside_ropes(red.at) and inside_ropes(grey.at) and Vec3.length(Vec3.sub(red.at, grey.at)) > 1.4
		},
	)
}

# The red's first kick the walker sees comes after the walker stops at the
# ring, and it is over in two seconds.
expect tail_kick(BackRoom.kick_first - 0.1) == 0.0 and tail_kick(BackRoom.kick_first + 1.0) == 1.0 and tail_kick(BackRoom.kick_first + 2.1) == 0.0

# The referee keeps inside the ropes and off the walker's side of the
# boxers, wherever they have circled to.
expect {
	moments = List.repeat({}, 300).map_with_index(|_, i| 30.0 + 0.2 * i.to_f32())
	moments.all(
		|t| {
			{ red, grey } = BackRoom.corners(t)
			ref_at = match referee(t).first() {
				Ok(draw) => draw.pos
				Err(_) => ringside
			}
			middle = Vec3.scale(Vec3.add(red.at, grey.at), 0.5)
			toward_walker = Vec3.sub(ringside, middle)
			Vec3.length({ ..Vec3.sub(ref_at, ring_middle), y: 0.0 }) < post_half and Vec3.dot({ ..Vec3.sub(ref_at, middle), y: 0.0 }, { ..toward_walker, y: 0.0 }) < 0.0
		},
	)
}

# Two smoke sources for each of the three smokers, the bookie's cigar, and
# two layers of haze, each id its own and none the hall's or the dust
# devil's.
expect {
	smoke = BackRoom.emitters({ smoke: 0, puff: 0, clock: 1.2, seconds: 0.0, since_cut: 60.0, eye: ringside })
	ids = smoke.map(|e| e.id)
	smoke.len() == 10 and ids.all(|id| id > 30 and id < 60 and ids.count_if(|other| other == id) == 1)
}

# The bookie watches the walker, glances at the fight now and then, and
# chalks the red's new stroke once, after the red's first kick, not
# glancing while it does; the stroke is whole once drawn.
expect {
	before = bookie_moves(BackRoom.kick_first)
	chalking = bookie_moves(BackRoom.kick_first + 3.0)
	after = bookie_moves(BackRoom.kick_first + 6.0)
	before.stroke == 0.0 and before.reach == 0.0 and chalking.reach > 0.9 and chalking.at_slate > 0.9 and chalking.glance == 0.0 and after.stroke == 1.0 and after.reach == 0.0
}

# Watching the walker at ringside, the bookie's face is turned to within 25
# degrees of the walker (three quarters on), and the slate's mark is within
# the reach of its chalk hoof.
expect {
	zebra = bookie(BackRoom.kick_first - 3.0, Vec3.add(ringside, { x: 0.0, y: 1.96, z: 0.0 }))
	to_eye = Vec3.normalize({ ..Vec3.sub(ringside, bookie_stands), y: 0.0 })
	facing = Patron.mouth(zebra).toward
	Vec3.dot(Vec3.normalize(facing), to_eye) > 0.9 and Vec3.length(Vec3.sub(slate_place(slate_mark, 0.0), Vec3.add(bookie_stands, { x: 0.0, y: 1.3, z: 0.0 }))) < 0.75
}

# The room's draws fit between its first id and the road's grass.
expect {
	nodes = BackRoom.nodes({ moment: Daylight.moment_at(1.0), since_cut: 60.0, seconds: 0.0, curtain: 1.0, eye: ringside })
	draws = nodes.keep_if(
		|node| match node {
			Draw(_) => Bool.True
			_ => Bool.False
		},
	)
	draws.len() < 1000 and draws.len() > 100
}
