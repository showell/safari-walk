import Daylight
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Light
import pf.Material
import pf.Vocabulary

## A roadside tavern on the left verge past the road's end, its neon sign,
## ROO'S REST, on a tall frame by the road, facing the walker. The sign
## glows from about 185 m off, late in the sunset; the walk fades out and
## starts again with the tavern still ahead, glowing (the door is left
## clear for a later round's interior).
##
## It is built from Rocco's primitives (no CC0 building could be fetched):
## boxes for the walls, the two pitched roof slopes, the porch's floor, roof,
## posts and rail, the door, the chimney and the lamp post; warm windows and
## the lamp that glow; and the sign's letters, each stroke a thin box that
## glows hot enough to bloom. The sign buzzes on the walk's clock (so a
## pause holds it): now and then it stutters, and its E misfires more often.
## Three point lights spill its colour and the windows' warmth onto the
## road and verge.
Tavern := [].{

	## Whether a tree or a tuft at (x, z) stands clear of the tavern, its
	## sign and its forecourt.
	clear : F32, F32 -> Bool
	clear = |x, z| !(x > front_x - 12.0 and x < 1.0 and z > front_z - 16.0 and z < front_z + 14.0)

	nodes : { seconds : F32, moment : Daylight.Moment } -> List(Vocabulary.Node)
	nodes = |{ seconds, moment }| {
		light = Daylight.dusk_tint(moment)
		lit = sign_on(seconds)
		List.join([building(light), signage(seconds, lit), lights(lit)])
	}
}

## The building's front wall (facing the road, +x) and its middle along z.
front_x : F32
front_x = -13.0

front_z : F32
front_z = -428.0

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

## A roof slope: a slab tilted about the ridge, which runs along z.
slope : U64, F32, Vocabulary.Rgb -> Vocabulary.Node
slope = |id, side, light| {
	colour = { r: 0.32, g: 0.12, b: 0.08 }
	Draw({
		..Draw.default,
		id,
		mesh: Mesh.primitive(Cube),
		pos: { x: front_x - 3.0 + side * 1.55, y: 3.9, z: front_z },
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
		slope(301, 1.0, light),
		slope(302, -1.0, light),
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
	]
}

## The sign: a dark board on two posts by the road, facing the walker, and
## the letters on it.
sign_x : F32
sign_x = -7.5

sign_z : F32
sign_z = front_z + 11.0

## The letters' height and the board's bottom.
letter_height : F32
letter_height = 1.1

board_bottom : F32
board_bottom = 4.4

signage : F32, F32 -> List(Vocabulary.Node)
signage = |seconds, lit| {
	width = text_width * letter_height
	left = sign_x - width / 2.0
	board = { r: 0.04, g: 0.04, b: 0.05 }
	frame = [
		box(330, { x: sign_x, y: board_bottom + 0.75, z: sign_z - 0.12 }, { x: width + 0.8, y: 1.7, z: 0.12 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
		box(331, { x: sign_x - width / 2.0, y: board_bottom / 2.0, z: sign_z - 0.12 }, { x: 0.2, y: board_bottom, z: 0.2 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
		box(332, { x: sign_x + width / 2.0, y: board_bottom / 2.0, z: sign_z - 0.12 }, { x: 0.2, y: board_bottom, z: 0.2 }, board, { r: 1.0, g: 1.0, b: 1.0 }),
	]
	strokes = List.join(
		letters.map_with_index(
			|letter, n| {
				on = if (n == misfiring) lit * letter_on(seconds) else lit
				letter.strokes.map_with_index(
					|stroke, k| {
						a = { x: left + (letter.pen + stroke.x1) * letter_height, y: board_bottom + 0.25 + stroke.y1 * letter_height, z: sign_z }
						b = { x: left + (letter.pen + stroke.x2) * letter_height, y: board_bottom + 0.25 + stroke.y2 * letter_height, z: sign_z }
						span = Vec3.sub(b, a)
						length = Vec3.length(span)
						glowing(
							400 + n * 8 + k,
							Vec3.scale(Vec3.add(a, b), 0.5),
							{ x: length + tube, y: tube, z: tube },
							Quat.between({ x: 1.0, y: 0.0, z: 0.0 }, Vec3.normalize(span)),
							scale(neon, F32.max(0.03, on)),
						)
					},
				)
			},
		),
	)
	List.join([frame, strokes])
}

## The neon tube's thickness, in metres.
tube : F32
tube = 0.09

## How bright the sign is at `seconds`: on, but every 9.7 seconds it
## stutters for 0.45 s, on and off at random every twentieth of a second.
sign_on : F32 -> F32
sign_on = |seconds| {
	into = seconds - 9.7 * (seconds / 9.7).div_floor_by(1.0)
	if (into < 0.45 and hash((seconds * 20.0).div_floor_by(1.0)) < 0.55) 0.08 else 1.0
}

## The E misfires more: every 5.3 seconds it flickers for 1.6 s, lit only
## now and then.
letter_on : F32 -> F32
letter_on = |seconds| {
	into = seconds + 2.1 - 5.3 * ((seconds + 2.1) / 5.3).div_floor_by(1.0)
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

## The letters of ROO'S REST, each a few straight tubes on a grid one unit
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

e_strokes : List(Stroke)
e_strokes = [
	{ x1: 0.0, y1: 0.0, x2: 0.0, y2: 1.0 },
	{ x1: 0.0, y1: 1.0, x2: 0.55, y2: 1.0 },
	{ x1: 0.0, y1: 0.5, x2: 0.42, y2: 0.5 },
	{ x1: 0.0, y1: 0.0, x2: 0.55, y2: 0.0 },
]

t_strokes : List(Stroke)
t_strokes = [
	{ x1: 0.0, y1: 1.0, x2: 0.6, y2: 1.0 },
	{ x1: 0.3, y1: 1.0, x2: 0.3, y2: 0.0 },
]

apostrophe : List(Stroke)
apostrophe = [{ x1: 0.08, y1: 0.72, x2: 0.08, y2: 1.0 }]

## R O O ' S, a space, R E S T: a letter's step is 0.85 of its height, the
## apostrophe's 0.3 and the space's 0.45.
letters : List(Letter)
letters = [
	{ pen: 0.0, strokes: r_strokes },
	{ pen: 0.85, strokes: o_strokes },
	{ pen: 1.7, strokes: o_strokes },
	{ pen: 2.55, strokes: apostrophe },
	{ pen: 2.85, strokes: s_strokes },
	{ pen: 4.15, strokes: r_strokes },
	{ pen: 5.0, strokes: e_strokes },
	{ pen: 5.85, strokes: s_strokes },
	{ pen: 6.7, strokes: t_strokes },
]

## The line's width in letter heights, and which letter misfires (the E).
text_width : F32
text_width = 7.3

misfiring : U64
misfiring = 6

expect sign_on(1.0) == 1.0 and letter_on(13.0) == 1.0

expect Tavern.nodes({ seconds: 0.0, moment: Daylight.moment_at(0.0) }).len() == 19 + 3 + 35 + 3

expect !Tavern.clear(front_x, front_z) and Tavern.clear(0.0, -200.0)
