import Daylight
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Light
import pf.Material
import pf.Vocabulary

## A roadside tavern on the left verge past the road's end, its neon sign,
## ROO'S ROOST, on a tall frame by the road, facing the walker. The sign
## glows from about 185 m off, late in the sunset. With the interior on, the
## jeep pulls up there and the walker goes in (Roost.roc draws the building
## then, hollow); with `?interior=0` the walk fades out and starts again
## with the tavern still ahead, and this module draws the closed building.
##
## It is built from Rocco's primitives (no CC0 building could be fetched):
## boxes for the walls, the two pitched roof slopes, the porch's floor, roof,
## posts and rail, the door, the chimney and the lamp post; warm windows and
## the lamp that glow; and the sign's letters, each stroke a thin box that
## glows hot enough to bloom. The sign buzzes on the walk's clock (so a
## pause holds it): its seventh letter misfires now and then (the E of the
## old name, ROO'S REST; now the first O of ROOST). Three point lights spill
## its colour and the windows' warmth onto the road and verge.
Tavern := [].{

	## Whether a tree or a tuft at (x, z) stands clear of the tavern (its long
	## hall, Roost.roc's, runs 36 m back from the front wall, and the back
	## room's half, BackRoom.roc's, beside it), its sign and its forecourt.
	clear : F32, F32 -> Bool
	clear = |x, z| !(x > front_x - 40.0 and x < 1.0 and z > front_z - 32.0 and z < front_z + 14.0)

	## The building's front wall (facing the road, +x), its middle along z,
	## and the middle of its door, which the Roost's swinging doors fill.
	front : { x : F32, z : F32, door_z : F32 }
	front = { x: front_x, z: front_z, door_z: front_z + 0.4 }

	## The sign, the light it spills, and, unless `hollow` (the Roost draws
	## the building then), the closed building.
	nodes : { seconds : F32, moment : Daylight.Moment, hollow : Bool } -> List(Vocabulary.Node)
	nodes = |{ seconds, moment, hollow }| {
		light = Daylight.dusk_tint(moment)
		lit = sign_on(seconds)
		List.join([if (hollow) [] else building(light), signage(seconds, lit), lights(lit)])
	}

	## The sign's letters again, `height` high, each tube `tube_width` thick:
	## the line starts at `origin` (its left end, at the letters' foot) and
	## runs along `frame`'s x, the letters standing up its y. Ids from
	## `first_id`, eight to a letter.
	neon_line : { first_id : U64, origin : Vocabulary.Vec3, frame : Quat.Quat, height : F32, tube_width : F32, seconds : F32 } -> List(Vocabulary.Node)
	neon_line = |{ first_id, origin, frame, height, tube_width, seconds }| line_strokes({ first_id, origin, frame, height, tube_width, seconds, lit: sign_on(seconds) })

	## The line's width in letter heights.
	text_width : F32
	text_width = 8.15
}

## The building's front wall (facing the road, +x) and its middle along z.
front_x : F32
front_x = -13.0

front_z : F32
front_z = -359.0

## The neon's colour: an electric blue, which stands out against the dusk's
## orange and violet where a red or pink would melt into it.
neon : Vocabulary.Rgb
neon = { r: 0.25, g: 1.6, b: 6.0 }

warm : Vocabulary.Rgb
warm = { r: 3.2, g: 1.7, b: 0.55 }

## A plain box: centre, size, colour (dimmed by the dusk like the trees).
box : U64, Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Node
box = |id, pos, scale, colour, light| Draw({
	..Draw.default,
	id,
	mesh: Mesh.primitive(Cube),
	pos,
	scale,
	tint: { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b },
})

## A box that glows `glow` and takes no light.
glowing : U64, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Node
glowing = |id, pos, scale, rot, glow| Draw({
	..Draw.default,
	id,
	mesh: Mesh.primitive(Cube),
	pos,
	scale,
	rot,
	tint: { r: 0.0, g: 0.0, b: 0.0 },
	glow,
	casts_shadow: Bool.False,
	material: { ..Material.default, properties: [Unlit(Bool.True)] },
})

## A roof slope: a slab tilted about the ridge, which runs along z, over
## the building's half whose middle is `z`.
slope : U64, F32, F32, Vocabulary.Rgb -> Vocabulary.Node
slope = |id, z, side, light| {
	colour = { r: 0.32, g: 0.12, b: 0.08 }
	Draw({
		..Draw.default,
		id,
		mesh: Mesh.primitive(Cube),
		pos: { x: front_x - 3.0 + side * 1.55, y: 3.9, z },
		scale: { x: 3.7, y: 0.16, z: 9.0 },
		rot: Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 0.0 - side * 0.52),
		tint: { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b },
	})
}

building : Vocabulary.Rgb -> List(Vocabulary.Node)
building = |light| {
	wood = { r: 0.42, g: 0.28, b: 0.17 }
	dark = { r: 0.16, g: 0.1, b: 0.06 }
	stone = { r: 0.38, g: 0.36, b: 0.33 }
	back = front_x - 3.0
	[
		box(300, { x: back, y: 1.6, z: front_z }, { x: 6.0, y: 3.2, z: 8.0 }, wood, light),
		slope(301, front_z, 1.0, light),
		slope(302, front_z, -1.0, light),
		# The gable ends' triangles, as a box under the roof's ridge.
		box(303, { x: back, y: 3.6, z: front_z }, { x: 2.6, y: 0.9, z: 7.9 }, wood, light),
		box(304, { x: back - 1.6, y: 4.6, z: front_z - 2.6 }, { x: 0.6, y: 2.0, z: 0.6 }, stone, light),
		# The porch: floor, roof, three posts and a rail.
		box(305, { x: front_x + 1.1, y: 0.12, z: front_z }, { x: 2.2, y: 0.24, z: 6.4 }, dark, light),
		box(306, { x: front_x + 1.2, y: 2.65, z: front_z }, { x: 2.6, y: 0.12, z: 6.8 }, dark, light),
		box(307, { x: front_x + 2.1, y: 1.35, z: front_z - 3.0 }, { x: 0.16, y: 2.5, z: 0.16 }, dark, light),
		box(308, { x: front_x + 2.1, y: 1.35, z: front_z }, { x: 0.16, y: 2.5, z: 0.16 }, dark, light),
		box(309, { x: front_x + 2.1, y: 1.35, z: front_z + 3.0 }, { x: 0.16, y: 2.5, z: 0.16 }, dark, light),
		box(310, { x: front_x + 2.1, y: 0.8, z: front_z - 1.75 }, { x: 0.08, y: 0.08, z: 2.4 }, dark, light),
		# The door, shut, a little light at its edges.
		box(311, { x: front_x + 0.03, y: 1.05, z: front_z + 0.9 }, { x: 0.08, y: 2.1, z: 1.0 }, dark, light),
		glowing(312, { x: front_x + 0.02, y: 1.05, z: front_z + 0.9 }, { x: 0.06, y: 2.2, z: 1.1 }, Quat.identity, scale(warm, 0.25)),
		# Warm windows: two on the front, two on the end the walker sees.
		glowing(313, { x: front_x + 0.04, y: 1.5, z: front_z - 1.4 }, { x: 0.06, y: 0.9, z: 1.3 }, Quat.identity, warm),
		glowing(314, { x: front_x + 0.04, y: 1.5, z: front_z + 2.8 }, { x: 0.06, y: 0.9, z: 1.0 }, Quat.identity, warm),
		glowing(315, { x: back - 1.3, y: 1.6, z: front_z + 4.03 }, { x: 1.1, y: 0.9, z: 0.06 }, Quat.identity, warm),
		glowing(316, { x: back + 1.3, y: 1.6, z: front_z + 4.03 }, { x: 1.1, y: 0.9, z: 0.06 }, Quat.identity, warm),
		# The lamp post at the road, its lamp glowing.
		box(317, { x: -3.0, y: 1.7, z: front_z + 9.0 }, { x: 0.12, y: 3.4, z: 0.12 }, dark, light),
		glowing(318, { x: -3.0, y: 3.5, z: front_z + 9.0 }, { x: 0.3, y: 0.3, z: 0.3 }, Quat.identity, scale(warm, 2.0)),
		# The second half, beside the first down the road, the back room's
		# (BackRoom.roc), as wide again: its walls and gable, its own roof,
		# its door, shut, and two dark, shuttered windows.
		box(319, { x: back, y: 1.6, z: wing_z }, { x: 6.0, y: 3.2, z: 8.0 }, wood, light),
		box(320, { x: back, y: 3.6, z: wing_z }, { x: 2.6, y: 0.9, z: 7.9 }, wood, light),
		slope(321, wing_z, 1.0, light),
		slope(322, wing_z, -1.0, light),
		box(323, { x: front_x + 0.03, y: 1.05, z: wing_z }, { x: 0.08, y: 2.1, z: 1.0 }, dark, light),
		box(324, { x: front_x + 0.04, y: 1.5, z: wing_z + 2.5 }, { x: 0.06, y: 0.9, z: 1.2 }, dark, light),
		box(325, { x: front_x + 0.04, y: 1.5, z: wing_z - 2.5 }, { x: 0.06, y: 0.9, z: 1.2 }, dark, light),
	]
}

## The middle of the building's second half, the back room's, along z.
wing_z : F32
wing_z = front_z - 8.0

## The sign: a dark board on two posts by the road, facing the walker, and
## the letters on it.
sign_x : F32
sign_x = -7.8

sign_z : F32
sign_z = front_z + 11.0

## The letters' height and the board's bottom.
letter_height : F32
letter_height = 1.1

board_bottom : F32
board_bottom = 4.4

signage : F32, F32 -> List(Vocabulary.Node)
signage = |seconds, lit| {
	width = Tavern.text_width * letter_height
	left = sign_x - width / 2.0
	board = { r: 0.04, g: 0.04, b: 0.05 }
	frame = [
		box(330, { x: sign_x, y: board_bottom + 0.75, z: sign_z - 0.12 }, { x: width + 0.8, y: 1.7, z: 0.12 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
		box(331, { x: sign_x - width / 2.0, y: board_bottom / 2.0, z: sign_z - 0.12 }, { x: 0.2, y: board_bottom, z: 0.2 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
		box(332, { x: sign_x + width / 2.0, y: board_bottom / 2.0, z: sign_z - 0.12 }, { x: 0.2, y: board_bottom, z: 0.2 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
	]
	strokes = line_strokes({ first_id: 400, origin: { x: left, y: board_bottom + 0.25, z: sign_z }, frame: Quat.identity, height: letter_height, tube_width: tube, seconds, lit })
	List.join([frame, strokes])
}

## Each letter's tubes, placed along the line as `Tavern.neon_line` says,
## the misfiring letter flickering at `seconds`.
line_strokes : { first_id : U64, origin : Vocabulary.Vec3, frame : Quat.Quat, height : F32, tube_width : F32, seconds : F32, lit : F32 } -> List(Vocabulary.Node)
line_strokes = |{ first_id, origin, frame, height, tube_width, seconds, lit }| List.join(
	letters.map_with_index(
		|letter, n| {
			on = if (n == misfiring) lit * letter_on(seconds) else lit
			letter.strokes.map_with_index(
				|stroke, k| {
					a = { x: (letter.pen + stroke.x1) * height, y: stroke.y1 * height, z: 0.0 }
					b = { x: (letter.pen + stroke.x2) * height, y: stroke.y2 * height, z: 0.0 }
					span = Vec3.sub(b, a)
					length = Vec3.length(span)
					glowing(
						first_id + n * 8 + k,
						Vec3.add(origin, Quat.rotate(Vec3.scale(Vec3.add(a, b), 0.5), frame)),
						{ x: length + tube_width, y: tube_width, z: tube_width },
						Quat.mul(frame, Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, Vec3.normalize(span))),
						scale(neon, F32.max(0.03, on)),
					)
				},
			)
		},
	),
)

## The neon tube's thickness, in metres.
tube : F32
tube = 0.09

## How bright the sign is at `seconds`: steadily on. (A whole-sign stutter
## was too much; only the E misfires.)
sign_on : F32 -> F32
sign_on = |_seconds| 1.0

## The E misfires: every 6.5 seconds it flickers for 1.6 s, lit only now
## and then.
letter_on : F32 -> F32
letter_on = |seconds| {
	into = seconds + 2.1 - 6.5 * ((seconds + 2.1) / 6.5).div_floor_by(1.0)
	if (into < 1.6 and hash((seconds * 12.0).div_floor_by(1.0) + 7.0) < 0.75) 0.05 else 1.0
}

## The lights the sign, the windows and the lamp throw on the ground,
## brighter while the sign is lit.
lights : F32 -> List(Vocabulary.Node)
lights = |lit| [
	Light(Light.point({ x: sign_x, y: board_bottom + 0.8, z: sign_z + 1.5 }, scale(neon, 1.4 * lit), 16.0)),
	Light(Light.point({ x: front_x + 2.5, y: 1.8, z: front_z + 1.0 }, scale(warm, 1.6), 11.0)),
	Light(Light.point({ x: -3.0, y: 3.3, z: front_z + 9.0 }, scale(warm, 1.2), 10.0)),
]

scale : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
scale = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

## A fixed pseudo-random number from 0 to 1 for `n`.
hash : F32 -> F32
hash = |n| {
	v = (n * 12.9898).sin() * 43758.5453
	v - v.div_floor_by(1.0)
}

## The letters of ROO'S ROOST, each a few straight tubes on a grid one unit
## high and a little over half a unit wide, and where each starts along the
## line (`pen`, in letter heights).
Stroke : { x1 : F32, y1 : F32, x2 : F32, y2 : F32 }

Letter : { pen : F32, strokes : List(Stroke) }

r_strokes : List(Stroke)
r_strokes = [
	{ x1: 0.0, y1: 0.0, x2: 0.0, y2: 1.0 },
	{ x1: 0.0, y1: 1.0, x2: 0.5, y2: 1.0 },
	{ x1: 0.5, y1: 1.0, x2: 0.5, y2: 0.52 },
	{ x1: 0.0, y1: 0.52, x2: 0.5, y2: 0.52 },
	{ x1: 0.12, y1: 0.52, x2: 0.55, y2: 0.0 },
]

o_strokes : List(Stroke)
o_strokes = [
	{ x1: 0.0, y1: 0.0, x2: 0.0, y2: 1.0 },
	{ x1: 0.0, y1: 1.0, x2: 0.55, y2: 1.0 },
	{ x1: 0.55, y1: 1.0, x2: 0.55, y2: 0.0 },
	{ x1: 0.55, y1: 0.0, x2: 0.0, y2: 0.0 },
]

s_strokes : List(Stroke)
s_strokes = [
	{ x1: 0.55, y1: 1.0, x2: 0.0, y2: 1.0 },
	{ x1: 0.0, y1: 1.0, x2: 0.0, y2: 0.5 },
	{ x1: 0.0, y1: 0.5, x2: 0.55, y2: 0.5 },
	{ x1: 0.55, y1: 0.5, x2: 0.55, y2: 0.0 },
	{ x1: 0.55, y1: 0.0, x2: 0.0, y2: 0.0 },
]

t_strokes : List(Stroke)
t_strokes = [
	{ x1: 0.0, y1: 1.0, x2: 0.6, y2: 1.0 },
	{ x1: 0.3, y1: 1.0, x2: 0.3, y2: 0.0 },
]

apostrophe : List(Stroke)
apostrophe = [{ x1: 0.08, y1: 0.72, x2: 0.08, y2: 1.0 }]

## R O O ' S, a space, R O O S T: a letter's step is 0.85 of its height,
## the apostrophe's 0.3 and the space's 0.45.
letters : List(Letter)
letters = [
	{ pen: 0.0, strokes: r_strokes },
	{ pen: 0.85, strokes: o_strokes },
	{ pen: 1.7, strokes: o_strokes },
	{ pen: 2.55, strokes: apostrophe },
	{ pen: 2.85, strokes: s_strokes },
	{ pen: 4.15, strokes: r_strokes },
	{ pen: 5.0, strokes: o_strokes },
	{ pen: 5.85, strokes: o_strokes },
	{ pen: 6.7, strokes: s_strokes },
	{ pen: 7.55, strokes: t_strokes },
]

## Which letter misfires: the seventh, where the E of the old name stood.
misfiring : U64
misfiring = 6

expect sign_on(1.0) == 1.0 and letter_on(13.0) == 1.0

expect Tavern.nodes({ seconds: 0.0, moment: Daylight.moment_at(0.0), hollow: Bool.False }).len() == 26 + 3 + 39 + 3

expect Tavern.nodes({ seconds: 0.0, moment: Daylight.moment_at(0.0), hollow: Bool.True }).len() == 3 + 39 + 3

expect !Tavern.clear(front_x, front_z) and !Tavern.clear(front_x - 5.0, wing_z) and Tavern.clear(0.0, -200.0)
