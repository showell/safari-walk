import Assets
import Daylight
import Kangaroo
import Tavern
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Light
import pf.Material
import pf.Pose
import pf.Vocabulary

## The Roo's Roost from inside: the tavern's room, about 12 by 8 metres,
## that the walker enters at the end of the ride (Walk.roc's visit). The
## building is drawn hollow here, with its swinging doors and two front
## windows open to the dusk; Tavern.roc draws its sign.
##
## Coming in, the bar runs down the left wall, with bottles on shelves behind
## it and a small copy of the neon sign; three booths stand along the right
## wall, each under a hanging lamp; a pool table under a long green lamp and
## a glowing jukebox fill the back. The room is dim: warm pools of light at
## the bar, each booth and the pool table, blue spill from the neon, and a
## light smoky fog (Daylight.environment). The bar lamp is the one light
## that casts shadows: Rocco gives one shadow-casting light, a directional
## one, so it shines down from over the bar across the whole room, faintly.
##
## The cast stands still this round, as blockouts: the kangaroo from the
## road as the barkeep, in an apron; Rivet, a barrel-bodied robot on a bar
## stool; at a card table, three early-model robots of different builds and
## a later model, sleek and humanoid, the jaded, suspicious one; a prospector
## asleep in the first booth; a zebra in a waistcoat with a cue at the pool
## table; and a hooded stranger alone in the far booth.
##
## Everything is Rocco's primitives, in the materials the walk already
## draws with (plain, metallic, glowing), so the room makes no new pipeline.
Roost := [].{

	## How far inside the walker is: 0 out on the porch, 1 a pace past the
	## doors. The room's fog and the bar lamp's light come in with it.
	indoors : Vocabulary.Vec3 -> F32
	indoors = |eye| smooth((wall_x + 0.4 - eye.x) / 1.8)

	## The room, its cast and its lights, with the doors `doors` radians
	## open (Walk.doors_open), the sign's misfire on the walk's clock.
	nodes : Assets.Ids, { seconds : F32, moment : Daylight.Moment, doors : F32 } -> List(Vocabulary.Node)
	nodes = |ids, { seconds, moment, doors }| {
		draws = List.join([shell(Daylight.dusk_tint(moment), doors), bar, booths, back_of_room, cast(ids)])
		numbered = draws.map_with_index(|draw, i| Draw({ ..draw, id: first_id + i }))
		inside_sign = Tavern.neon_line({ first_id: 900, origin: sign_origin, frame: Quat.from_yaw(3.1415927), height: 0.3, tube_width: 0.035, seconds })
		List.join([numbered, Kangaroo.barkeep({ at: barkeep_at, facing: Vec3.sub(stand_at_bar, barkeep_at), light: white }), inside_sign, lights])
	}

	## The bar lamp's light from above, the one that casts shadows, brought in
	## by `share` (Roost.indoors) as the walker comes through the doors; it
	## goes first in the Scene, since the host gives a shadow only to the
	## first directional light. Outside, there is none, and the sun (set by
	## then) keeps the shadows.
	shadow_light : F32, Bool -> List(Vocabulary.Node)
	shadow_light = |share, shadows| {
		colour = scale(warm, 0.3 * share)
		if (share <= 0.0) []
		else if (shadows) [Light(Light.sun(lamp_down, colour))]
		else [Light(Light.directional(lamp_down, colour))]
	}

	## How many point lights the room adds, for the page's report.
	point_lights : U64
	point_lights = lights.len()
}

## The front wall's x, the room's middle along z and the floor's top: the
## porch and the floor inside stand 0.24 m up.
wall_x : F32
wall_x = Tavern.front.x

mid_z : F32
mid_z = Tavern.front.z

floor : F32
floor = 0.24

## A place in the room: `dx` metres in from the front wall, `y` up, and `dz`
## across from the room's middle, + toward the bar's wall (the walker's left
## coming in, +z), - toward the booths'.
at : F32, F32, F32 -> Vocabulary.Vec3
at = |dx, y, dz| { x: wall_x - dx, y, z: mid_z + dz }

## The room's draws are numbered from here, in the order `nodes` lists them.
first_id : U64
first_id = 600

## Where the walker stops at the bar (the last key of Walk.roc's path), and
## where the barkeep stands, behind the bar's near end, facing that place.
stand_at_bar : Vocabulary.Vec3
stand_at_bar = at(5.2, 0.0, 1.4)

barkeep_at : Vocabulary.Vec3
barkeep_at = at(2.6, floor + 0.15, 3.1)

## The small neon sign over the back bar: the line's left end as the walker
## reads it, facing into the room, so the line runs toward the front wall.
sign_origin : Vocabulary.Vec3
sign_origin = at(3.2 - 1.22, 2.35, 3.87)

white : Vocabulary.Rgb
white = { r: 1.0, g: 1.0, b: 1.0 }

warm : Vocabulary.Rgb
warm = { r: 3.2, g: 1.7, b: 0.55 }

neon : Vocabulary.Rgb
neon = { r: 0.25, g: 1.6, b: 6.0 }

## The direction the bar lamp's shadow light shines: down, a little toward
## the back of the room and the booths.
lamp_down : Vocabulary.Vec3
lamp_down = Vec3.normalize({ x: -0.22, y: -1.0, z: -0.12 })

wood : Vocabulary.Rgb
wood = { r: 0.42, g: 0.28, b: 0.17 }

dark_wood : Vocabulary.Rgb
dark_wood = { r: 0.2, g: 0.11, b: 0.06 }

leather : Vocabulary.Rgb
leather = { r: 0.32, g: 0.06, b: 0.04 }

brass : Vocabulary.Rgb
brass = { r: 0.62, g: 0.45, b: 0.2 }

stone : Vocabulary.Rgb
stone = { r: 0.38, g: 0.36, b: 0.33 }

metal : Material.Override
metal = { ..Material.default, properties: [Metallic(0.85), Roughness(0.38)] }

glossy : Material.Override
glossy = { ..Material.default, properties: [Roughness(0.15)] }

## A primitive: centre, size, turn and colour.
piece : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
piece = |shape, pos, size, rot, colour| { ..Draw.default, mesh: Mesh.primitive(shape), pos, scale: size, rot, tint: colour }

## A box, square to the room.
block : Vocabulary.Vec3, Vocabulary.Vec3, Vocabulary.Rgb -> Vocabulary.Draw
block = |pos, size, colour| piece(Cube, pos, size, Quat.identity, colour)

## A box or cylinder from `a` to `b`, `width` thick.
rod : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, F32, Vocabulary.Rgb -> Vocabulary.Draw
rod = |shape, a, b, width, colour| {
	span = Vec3.sub(b, a)
	piece(shape, Vec3.scale(Vec3.add(a, b), 0.5), { x: width, y: Vec3.length(span), z: width }, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, Vec3.normalize(span)), colour)
}

## A primitive that glows `glow`, takes no light and casts no shadow.
lamp_glow : Mesh.Primitive, Vocabulary.Vec3, Vocabulary.Vec3, Quat.Quat, Vocabulary.Rgb -> Vocabulary.Draw
lamp_glow = |shape, pos, size, rot, glow| {
	..piece(shape, pos, size, rot, { r: 0.0, g: 0.0, b: 0.0 }),
	glow,
	casts_shadow: Bool.False,
	material: { ..Material.default, properties: [Unlit(Bool.True)] },
}

no_shadow : Vocabulary.Draw -> Vocabulary.Draw
no_shadow = |draw| { ..draw, casts_shadow: Bool.False }

## The draws of a figure built in its own frame (y up, +z its front), set
## down at `root` and turned to face `facing`.
figure : Vocabulary.Vec3, Vocabulary.Vec3, List(Vocabulary.Draw) -> List(Vocabulary.Draw)
figure = |root, facing, draws| {
	turn = Quat.between({ x: 0.0, y: 0.0, z: 1.0 }, Vec3.normalize({ x: facing.x, y: 0.0, z: facing.z }))
	draws.map(|draw| { ..draw, pos: Vec3.add(root, Quat.rotate(draw.pos, turn)), rot: Quat.mul(turn, draw.rot) })
}

## The building, hollow: floor, ceiling and walls, the front wall round its
## doorway and two windows, the roof, a false front over the porch, the
## chimney, the porch, the lamp post by the road, two warm windows on the
## end the road faces, and the batwing doors `doors` radians open. The
## outside takes the dusk's `light`, as the closed building did. The
## ceiling, the roof and the walls cast no shadow, so the bar lamp's light
## from above reaches into the room.
shell : Vocabulary.Rgb, F32 -> List(Vocabulary.Draw)
shell = |light, doors| {
	walls = tinted(wood, light)
	trim = tinted({ r: 0.16, g: 0.1, b: 0.06 }, light)
	roof = tinted({ r: 0.32, g: 0.12, b: 0.08 }, light)
	pitch = 0.45
	door_dz = Tavern.front.door_z - mid_z
	hinge_a = at(0.0, 1.265, door_dz - 0.65)
	hinge_b = at(0.0, 1.265, door_dz + 0.65)
	open_a = { x: 0.0 - doors.sin(), y: 0.0, z: doors.cos() }
	open_b = { x: 0.0 - doors.sin(), y: 0.0, z: 0.0 - doors.cos() }
	List.join([
		[
			block(at(6.0, 0.12, 0.0), { x: 12.0, y: 0.24, z: 8.0 }, { r: 0.2, g: 0.12, b: 0.07 }),
			block(at(6.0, 3.7, 0.0), { x: 12.0, y: 0.2, z: 8.0 }, { r: 0.12, g: 0.08, b: 0.05 }),
			block(at(12.0, 1.9, 0.0), { x: 0.2, y: 3.8, z: 8.2 }, walls),
			block(at(6.0, 1.9, 4.0), { x: 12.2, y: 3.8, z: 0.2 }, walls),
			block(at(6.0, 1.9, -4.0), { x: 12.2, y: 3.8, z: 0.2 }, walls),
			# The front wall: above the door and the windows, then the pieces
			# between them, and under each window.
			block(at(0.0, 3.05, 0.0), { x: 0.2, y: 1.5, z: 8.0 }, walls),
			block(at(0.0, 1.15, -3.5), { x: 0.2, y: 2.3, z: 1.0 }, walls),
			block(at(0.0, 1.15, -0.825), { x: 0.2, y: 2.3, z: 1.15 }, walls),
			block(at(0.0, 1.15, 1.425), { x: 0.2, y: 2.3, z: 0.75 }, walls),
			block(at(0.0, 1.15, 3.7), { x: 0.2, y: 2.3, z: 0.6 }, walls),
			block(at(0.0, 0.5, -2.2), { x: 0.2, y: 1.0, z: 1.6 }, walls),
			block(at(0.0, 0.5, 2.6), { x: 0.2, y: 1.0, z: 1.6 }, walls),
			# The roof's two slopes, its ridge down the room, the back gable,
			# the false front and the chimney.
			piece(Cube, at(6.0, 3.8 + 2.0 * pitch.sin() / pitch.cos(), 2.0), { x: 12.6, y: 0.16, z: 4.75 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, pitch), roof),
			piece(Cube, at(6.0, 3.8 + 2.0 * pitch.sin() / pitch.cos(), -2.0), { x: 12.6, y: 0.16, z: 4.75 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.0 - pitch), roof),
			block(at(12.0, 4.6, 0.0), { x: 0.2, y: 1.4, z: 4.4 }, walls),
			block(at(-0.02, 4.9, 0.0), { x: 0.2, y: 2.2, z: 8.4 }, walls),
			block(at(9.0, 5.4, -2.5), { x: 0.6, y: 2.2, z: 0.6 }, tinted(stone, light)),
		].map(no_shadow),
		[
			# The porch: floor, roof, two posts and the rails.
			block(at(-1.1, 0.12, 0.0), { x: 2.2, y: 0.24, z: 8.0 }, trim),
			block(at(-1.2, 2.65, 0.0), { x: 2.6, y: 0.12, z: 8.4 }, trim),
			block(at(-2.1, 1.35, -3.8), { x: 0.16, y: 2.5, z: 0.16 }, trim),
			block(at(-2.1, 1.35, 3.8), { x: 0.16, y: 2.5, z: 0.16 }, trim),
			block(at(-2.1, 1.04, -2.2), { x: 0.08, y: 0.08, z: 3.2 }, trim),
			block(at(-2.1, 1.04, 2.6), { x: 0.08, y: 0.08, z: 2.4 }, trim),
			# The lamp post at the road, as the closed building has it.
			block({ x: -3.0, y: 1.7, z: mid_z + 9.0 }, { x: 0.12, y: 3.4, z: 0.12 }, trim),
			lamp_glow(Cube, { x: -3.0, y: 3.5, z: mid_z + 9.0 }, { x: 0.3, y: 0.3, z: 0.3 }, Quat.identity, scale(warm, 2.0)),
			# Warm windows on the end the road faces.
			lamp_glow(Cube, at(4.3, 1.6, 4.13), { x: 1.1, y: 0.9, z: 0.06 }, Quat.identity, warm),
			lamp_glow(Cube, at(8.6, 1.6, 4.13), { x: 1.1, y: 0.9, z: 0.06 }, Quat.identity, warm),
			# The batwing doors, each hung at its side of the doorway.
			piece(Cube, Vec3.add(hinge_a, Vec3.scale(open_a, 0.325)), { x: 0.05, y: 1.15, z: 0.63 }, Quat.from_yaw(0.0 - doors), trim),
			piece(Cube, Vec3.add(hinge_b, Vec3.scale(open_b, 0.325)), { x: 0.05, y: 1.15, z: 0.63 }, Quat.from_yaw(doors), trim),
		],
	])
}

## The bar down the left wall: the counter and its top, a brass foot rail,
## the back bar's cabinet and two shelves of bottles, four stools, and the
## lamp over the counter.
bar : List(Vocabulary.Draw)
bar = {
	counter = [
		block(at(5.0, floor + 0.55, 2.5), { x: 7.2, y: 1.1, z: 0.6 }, dark_wood),
		{ ..block(at(5.0, floor + 1.13, 2.48), { x: 7.4, y: 0.06, z: 0.78 }, wood), material: glossy },
		{ ..rod(Cylinder, at(1.4, 0.42, 2.08), at(8.6, 0.42, 2.08), 0.05, brass), material: metal },
		block(at(5.1, floor + 0.45, 3.65), { x: 7.0, y: 0.9, z: 0.5 }, dark_wood),
		block(at(5.1, 1.55, 3.76), { x: 6.6, y: 0.05, z: 0.28 }, wood),
		block(at(5.1, 2.05, 3.76), { x: 6.6, y: 0.05, z: 0.28 }, wood),
	]
	bottles = List.join(
		[1.58, 2.08].map(
			|shelf| List.repeat({}, 12).map_with_index(
				|_, i| {
					tall = 0.2 + 0.04 * (i % 3).to_f32() + (if (shelf > 2.0) 0.03 else 0.0)
					{ ..piece(Cylinder, at(2.0 + 0.55 * i.to_f32() + (if (shelf > 2.0) 0.2 else 0.0), shelf + tall / 2.0, 3.76), { x: 0.075, y: tall, z: 0.075 }, Quat.identity, glass(i)), material: glossy }
				},
			),
		),
	)
	stools = List.join([1.9, 3.0, 6.6, 7.7].map(|dx| stool(at(dx, floor, 1.85), 0.78)))
	lamp = hanging_lamp(at(4.0, 0.0, 2.5), { shade: { r: 0.05, g: 0.16, b: 0.07 }, width: 0.55, bulb: 2.5 })
	List.join([counter, bottles, stools, lamp])
}

## A bottle's glass, in turn: amber, green, clear and a deep red.
glass : U64 -> Vocabulary.Rgb
glass = |i| match i % 4 {
	0 => { r: 0.5, g: 0.25, b: 0.05 }
	1 => { r: 0.08, g: 0.3, b: 0.1 }
	2 => { r: 0.55, g: 0.6, b: 0.55 }
	_ => { r: 0.35, g: 0.05, b: 0.05 }
}

## A stool on the floor at `foot`, its seat `high` up.
stool : Vocabulary.Vec3, F32 -> List(Vocabulary.Draw)
stool = |foot, high| [
	piece(Cylinder, Vec3.add(foot, { x: 0.0, y: high - 0.03, z: 0.0 }), { x: 0.36, y: 0.06, z: 0.36 }, Quat.identity, leather),
	{ ..piece(Cylinder, Vec3.add(foot, { x: 0.0, y: high / 2.0, z: 0.0 }), { x: 0.06, y: high, z: 0.06 }, Quat.identity, brass), material: metal },
]

## A lamp hung from the ceiling over `under` (its x and z): a cord, a shade
## and a glowing bulb.
hanging_lamp : Vocabulary.Vec3, { shade : Vocabulary.Rgb, width : F32, bulb : F32 } -> List(Vocabulary.Draw)
hanging_lamp = |under, { shade, width, bulb }| [
	no_shadow(block({ ..under, y: 3.2 }, { x: 0.02, y: 0.8, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
	no_shadow(piece(Cylinder, { ..under, y: 2.8 }, { x: width, y: 0.22, z: width }, Quat.identity, shade)),
	lamp_glow(Sphere, { ..under, y: 2.68 }, { x: 0.14, y: 0.14, z: 0.14 }, Quat.identity, scale(warm, bulb)),
]

## Where each booth stands, metres in from the front wall.
booth_places : List(F32)
booth_places = [2.0, 4.4, 6.8]

## Three booths along the right wall: a table, two benches with high backs,
## and a lamp over each.
booths : List(Vocabulary.Draw)
booths = List.join(
	booth_places.map(
		|dx| List.join([
			[
				block(at(dx, floor + 0.75, -3.15), { x: 0.8, y: 0.06, z: 1.4 }, wood),
				block(at(dx, floor + 0.36, -3.2), { x: 0.14, y: 0.72, z: 0.14 }, dark_wood),
				block(at(dx - 0.75, floor + 0.225, -3.15), { x: 0.45, y: 0.45, z: 1.5 }, leather),
				block(at(dx + 0.75, floor + 0.225, -3.15), { x: 0.45, y: 0.45, z: 1.5 }, leather),
				block(at(dx - 1.02, floor + 0.71, -3.15), { x: 0.12, y: 1.42, z: 1.5 }, dark_wood),
				block(at(dx + 1.02, floor + 0.71, -3.15), { x: 0.12, y: 1.42, z: 1.5 }, dark_wood),
			],
			hanging_lamp(at(dx, 0.0, -3.15), { shade: { r: 0.45, g: 0.28, b: 0.1 }, width: 0.34, bulb: 2.2 }),
		]),
	),
)

## The back of the room: the pool table, its balls and its long green lamp,
## the jukebox in the corner, and the card table.
back_of_room : List(Vocabulary.Draw)
back_of_room = {
	pool = [
		block(at(9.9, floor + 0.38, -0.2), { x: 1.25, y: 0.76, z: 2.35 }, dark_wood),
		{ ..block(at(9.9, floor + 0.78, -0.2), { x: 1.05, y: 0.04, z: 2.15 }, { r: 0.03, g: 0.25, b: 0.08 }), material: { ..Material.default, properties: [Roughness(0.9)] } },
		{ ..piece(Sphere, at(9.7, floor + 0.83, -0.7), { x: 0.06, y: 0.06, z: 0.06 }, Quat.identity, { r: 0.9, g: 0.88, b: 0.8 }), material: glossy },
		{ ..piece(Sphere, at(10.1, floor + 0.83, -0.5), { x: 0.06, y: 0.06, z: 0.06 }, Quat.identity, { r: 0.6, g: 0.05, b: 0.04 }), material: glossy },
		{ ..piece(Sphere, at(9.95, floor + 0.83, 0.3), { x: 0.06, y: 0.06, z: 0.06 }, Quat.identity, { r: 0.7, g: 0.55, b: 0.05 }), material: glossy },
		{ ..piece(Sphere, at(9.8, floor + 0.83, 0.5), { x: 0.06, y: 0.06, z: 0.06 }, Quat.identity, { r: 0.03, g: 0.03, b: 0.03 }), material: glossy },
		no_shadow(block(at(9.9, 1.95, -0.2), { x: 0.42, y: 0.2, z: 1.6 }, { r: 0.04, g: 0.2, b: 0.06 })),
		lamp_glow(Cube, at(9.9, 1.845, -0.2), { x: 0.34, y: 0.02, z: 1.5 }, Quat.identity, { r: 2.6, g: 2.3, b: 1.6 }),
		no_shadow(block(at(9.9, 2.83, -0.8), { x: 0.02, y: 1.55, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
		no_shadow(block(at(9.9, 2.83, 0.4), { x: 0.02, y: 1.55, z: 0.02 }, { r: 0.05, g: 0.05, b: 0.05 })),
	]
	jukebox = [
		block(at(11.45, floor + 0.7, -3.35), { x: 0.5, y: 1.4, z: 0.85 }, { r: 0.3, g: 0.12, b: 0.06 }),
		lamp_glow(Cube, at(11.18, floor + 0.75, -3.35), { x: 0.04, y: 0.75, z: 0.6 }, Quat.identity, { r: 2.2, g: 0.7, b: 0.5 }),
		lamp_glow(Cylinder, at(11.45, floor + 1.4, -3.35), { x: 0.85, y: 0.5, z: 0.85 }, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, { x: 1.0, y: 0.0, z: 0.0 }), { r: 1.4, g: 0.5, b: 0.25 }),
	]
	card = { r: 0.85, g: 0.82, b: 0.75 }
	cards = [
		piece(Cylinder, at(5.6, floor + 0.74, -1.0), { x: 1.1, y: 0.05, z: 1.1 }, Quat.identity, { r: 0.05, g: 0.2, b: 0.08 }),
		piece(Cylinder, at(5.6, floor + 0.37, -1.0), { x: 0.1, y: 0.72, z: 0.1 }, Quat.identity, dark_wood),
		piece(Cylinder, at(5.6, floor + 0.02, -1.0), { x: 0.55, y: 0.04, z: 0.55 }, Quat.identity, dark_wood),
		# Each player's hand face down in front of it, and the pot.
		block(at(5.6, floor + 0.77, -1.45), { x: 0.07, y: 0.01, z: 0.1 }, card),
		block(at(5.25, floor + 0.77, -0.75), { x: 0.1, y: 0.01, z: 0.07 }, card),
		block(at(5.8, floor + 0.77, -0.65), { x: 0.1, y: 0.01, z: 0.07 }, card),
		block(at(5.99, floor + 0.77, -1.1), { x: 0.1, y: 0.01, z: 0.07 }, card),
		block(at(5.6, floor + 0.77, -1.0), { x: 0.08, y: 0.03, z: 0.11 }, { r: 0.6, g: 0.1, b: 0.08 }),
	]
	seats = List.join([late_seat, tall_seat, squat_seat, domed_seat].map(|seat| stool(seat, 0.5)))
	List.join([pool, jukebox, cards, seats])
}

## Where the four card players sit, round the card table, each 0.85 m from
## its middle. The late model sits on the booths' side, facing the bar's wall,
## so the doors lie about 68 degrees to its left: from the doorway it shows
## in profile, and a turn of its head toward the doors (Quat.from_yaw of
## about 1.19 in its frame) reads as a turn. The tall robot sits round the
## far side from it, the domed robot toward the bar, and the squat robot
## where it sat, the side toward the doors left open.
late_seat : Vocabulary.Vec3
late_seat = at(5.6, floor, -1.85)

tall_seat : Vocabulary.Vec3
tall_seat = at(6.42, floor, -1.22)

squat_seat : Vocabulary.Vec3
squat_seat = at(4.85, floor, -0.45)

domed_seat : Vocabulary.Vec3
domed_seat = at(6.03, floor, -0.26)

card_table : Vocabulary.Vec3
card_table = at(5.6, floor, -1.0)

## The cast, standing still: Rivet at the bar, the four card players, the
## prospector, the zebra and the stranger. (The barkeep is Kangaroo.roc's.)
cast : Assets.Ids -> List(Vocabulary.Draw)
cast = |ids| {
	List.join([rivet, late_model(late_seat, 0.0), tall_robot(tall_seat), squat_robot(squat_seat), domed_robot(domed_seat), prospector, zebra(ids), stranger])
}

## The figure's frame for a card player: on its stool, facing the table.
facing_table : Vocabulary.Vec3 -> Vocabulary.Vec3
facing_table = |seat| Vec3.sub(card_table, seat)

## The late model: a newer robot than the other three, and the room's jaded,
## suspicious one. A humanoid build in smooth dark gunmetal: a capsule of a
## torso on a rounded pelvis, cylinders for the upper and lower arms and
## legs, ball joints at the shoulders, elbows and knees, forearms on the
## table, and a head on a neck with a dark visor and two narrow cold eyes
## slanted into a scowl. The head is built round the top of its neck,
## tipped down at the cards and turned `turn` radians from the table toward
## its left (toward the doors, from its seat); it sits still at 0 this
## round.
late_model : Vocabulary.Vec3, F32 -> List(Vocabulary.Draw)
late_model = |seat, turn| {
	gunmetal = { r: 0.2, g: 0.21, b: 0.24 }
	joint = { r: 0.05, g: 0.05, b: 0.06 }
	sleek = { ..Material.default, properties: [Metallic(0.9), Roughness(0.24)] }
	satin = { ..Material.default, properties: [Metallic(0.6), Roughness(0.45)] }
	# The joints, the hands, the feet and the visor are too small to cast a
	# shadow worth its triangles.
	ball = |pos, size| no_shadow({ ..piece(Sphere, pos, { x: size, y: size, z: size }, Quat.identity, joint), material: satin })
	limb = |a, b, width| { ..rod(Cylinder, a, b, width, gunmetal), material: sleek }
	shoulder = |side| { x: 0.2 * side, y: 1.13, z: -0.03 }
	elbow = |side| { x: 0.23 * side, y: 0.86, z: 0.14 }
	wrist = |side| { x: 0.12 * side, y: 0.83, z: 0.42 }
	hip = |side| { x: 0.1 * side, y: 0.6, z: 0.0 }
	knee = |side| { x: 0.11 * side, y: 0.6, z: 0.42 }
	ankle = |side| { x: 0.11 * side, y: 0.08, z: 0.43 }
	arm = |side| [
		ball(shoulder(side), 0.1),
		limb(shoulder(side), elbow(side), 0.075),
		ball(elbow(side), 0.085),
		limb(elbow(side), wrist(side), 0.065),
		no_shadow({ ..piece(Sphere, Vec3.add(wrist(side), { x: -0.02 * side, y: -0.01, z: 0.05 }), { x: 0.07, y: 0.05, z: 0.1 }, Quat.identity, gunmetal), material: sleek }),
	]
	leg = |side| [
		limb(hip(side), knee(side), 0.11),
		ball(knee(side), 0.11),
		limb(knee(side), ankle(side), 0.085),
		no_shadow({ ..piece(Sphere, Vec3.add(ankle(side), { x: 0.0, y: -0.04, z: 0.06 }), { x: 0.1, y: 0.06, z: 0.2 }, Quat.identity, gunmetal), material: sleek }),
	]
	body = [
		{ ..piece(Sphere, { x: 0.0, y: 0.64, z: -0.02 }, { x: 0.34, y: 0.18, z: 0.26 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Cylinder, { x: 0.0, y: 0.92, z: -0.03 }, { x: 0.3, y: 0.42, z: 0.22 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Sphere, { x: 0.0, y: 1.13, z: -0.03 }, { x: 0.3, y: 0.16, z: 0.22 }, Quat.identity, gunmetal), material: sleek },
		{ ..piece(Cylinder, { x: 0.0, y: 1.25, z: -0.03 }, { x: 0.07, y: 0.14, z: 0.07 }, Quat.identity, joint), material: satin },
	]
	# The head in its own frame, the top of the neck at its origin.
	eye_glow = { r: 1.7, g: 2.1, b: 3.0 }
	head = [
		{ ..piece(Sphere, { x: 0.0, y: 0.14, z: 0.0 }, { x: 0.2, y: 0.25, z: 0.22 }, Quat.identity, gunmetal), material: sleek },
		no_shadow({ ..piece(Sphere, { x: 0.0, y: 0.16, z: 0.045 }, { x: 0.18, y: 0.075, z: 0.16 }, Quat.identity, { r: 0.01, g: 0.01, b: 0.012 }), material: glossy }),
		lamp_glow(Cube, { x: 0.04, y: 0.163, z: 0.118 }, { x: 0.045, y: 0.011, z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 0.22), eye_glow),
		lamp_glow(Cube, { x: -0.04, y: 0.163, z: 0.118 }, { x: 0.045, y: 0.011, z: 0.01 }, Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, -0.22), eye_glow),
	]
	neck_top = { x: 0.0, y: 1.31, z: -0.03 }
	tilt = Quat.mul(Quat.from_yaw(turn), Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.25))
	turned = head.map(|draw| { ..draw, pos: Vec3.add(neck_top, Quat.rotate(draw.pos, tilt)), rot: Quat.mul(tilt, draw.rot) })
	figure(seat, facing_table(seat), List.join([body, arm(1.0), arm(-1.0), leg(1.0), leg(-1.0), turned]))
}

## A tall, thin robot: a slab of a body, a small head with a cyan visor, and
## an antenna with a red tip.
tall_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
tall_robot = |seat| {
	steel = { r: 0.45, g: 0.5, b: 0.55 }
	figure(
		seat,
		facing_table(seat),
		List.join([
			[
				block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.28, y: 0.12, z: 0.4 }, steel),
				block({ x: 0.0, y: 1.0, z: 0.0 }, { x: 0.26, y: 0.8, z: 0.18 }, steel),
				piece(Cylinder, { x: 0.0, y: 1.46, z: 0.0 }, { x: 0.06, y: 0.12, z: 0.06 }, Quat.identity, steel),
				block({ x: 0.0, y: 1.62, z: 0.0 }, { x: 0.2, y: 0.22, z: 0.2 }, steel),
				piece(Cylinder, { x: 0.0, y: 1.82, z: 0.0 }, { x: 0.02, y: 0.18, z: 0.02 }, Quat.identity, steel),
				rod(Cube, { x: 0.17, y: 1.35, z: 0.0 }, { x: 0.12, y: 0.82, z: 0.4 }, 0.06, steel),
				rod(Cube, { x: -0.17, y: 1.35, z: 0.0 }, { x: -0.12, y: 0.82, z: 0.4 }, 0.06, steel),
			].map(|draw| { ..draw, material: metal }),
			[
				lamp_glow(Cube, { x: 0.0, y: 1.64, z: 0.105 }, { x: 0.14, y: 0.04, z: 0.02 }, Quat.identity, { r: 0.4, g: 2.0, b: 2.4 }),
				lamp_glow(Sphere, { x: 0.0, y: 1.92, z: 0.0 }, { x: 0.04, y: 0.04, z: 0.04 }, Quat.identity, { r: 3.0, g: 0.2, b: 0.1 }),
			],
		]),
	)
}

## A squat, wide robot in rust orange, with two amber eyes in a low head.
squat_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
squat_robot = |seat| {
	rust = { r: 0.5, g: 0.25, b: 0.1 }
	figure(
		seat,
		facing_table(seat),
		List.join([
			[
				block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.42, y: 0.14, z: 0.4 }, rust),
				block({ x: 0.0, y: 0.88, z: 0.0 }, { x: 0.55, y: 0.45, z: 0.4 }, rust),
				block({ x: 0.0, y: 1.2, z: 0.0 }, { x: 0.3, y: 0.16, z: 0.26 }, rust),
				rod(Cube, { x: 0.32, y: 1.0, z: 0.0 }, { x: 0.2, y: 0.82, z: 0.4 }, 0.1, rust),
				rod(Cube, { x: -0.32, y: 1.0, z: 0.0 }, { x: -0.2, y: 0.82, z: 0.4 }, 0.1, rust),
			].map(|draw| { ..draw, material: metal }),
			[
				lamp_glow(Cube, { x: 0.07, y: 1.21, z: 0.135 }, { x: 0.05, y: 0.04, z: 0.02 }, Quat.identity, { r: 2.4, g: 1.4, b: 0.3 }),
				lamp_glow(Cube, { x: -0.07, y: 1.21, z: 0.135 }, { x: 0.05, y: 0.04, z: 0.02 }, Quat.identity, { r: 2.4, g: 1.4, b: 0.3 }),
			],
		]),
	)
}

## A brass robot with a round body and a glass dome for a head, a green eye
## inside it.
domed_robot : Vocabulary.Vec3 -> List(Vocabulary.Draw)
domed_robot = |seat| figure(
	seat,
	facing_table(seat),
	List.join([
		[
			block({ x: 0.0, y: 0.56, z: 0.12 }, { x: 0.36, y: 0.12, z: 0.4 }, brass),
			piece(Cylinder, { x: 0.0, y: 0.95, z: 0.0 }, { x: 0.44, y: 0.6, z: 0.44 }, Quat.identity, brass),
			rod(Cylinder, { x: 0.24, y: 1.05, z: 0.0 }, { x: 0.15, y: 0.82, z: 0.4 }, 0.07, brass),
			rod(Cylinder, { x: -0.24, y: 1.05, z: 0.0 }, { x: -0.15, y: 0.82, z: 0.4 }, 0.07, brass),
		].map(|draw| { ..draw, material: metal }),
		[
			{ ..piece(Sphere, { x: 0.0, y: 1.3, z: 0.0 }, { x: 0.42, y: 0.42, z: 0.42 }, Quat.identity, { r: 0.25, g: 0.3, b: 0.32 }), material: glossy },
			lamp_glow(Cube, { x: 0.0, y: 1.33, z: 0.2 }, { x: 0.16, y: 0.05, z: 0.02 }, Quat.identity, { r: 0.6, g: 2.4, b: 0.8 }),
		],
	]),
)

## Rivet, a barrel of a robot on the bar stool nearest the door, half turned
## from the bar toward the room: two bands round the barrel, a box of a
## head with one orange eye, arms on the counter, legs down to the stool's
## foot.
rivet : List(Vocabulary.Draw)
rivet = {
	worn = { r: 0.5, g: 0.5, b: 0.48 }
	band = { r: 0.2, g: 0.2, b: 0.2 }
	parts = List.join([
		[
			piece(Cylinder, { x: 0.0, y: 1.18, z: 0.0 }, { x: 0.56, y: 0.7, z: 0.56 }, Quat.identity, worn),
			piece(Cylinder, { x: 0.0, y: 0.95, z: 0.0 }, { x: 0.59, y: 0.04, z: 0.59 }, Quat.identity, band),
			piece(Cylinder, { x: 0.0, y: 1.42, z: 0.0 }, { x: 0.59, y: 0.04, z: 0.59 }, Quat.identity, band),
			block({ x: 0.0, y: 1.68, z: 0.02 }, { x: 0.34, y: 0.26, z: 0.3 }, worn),
			rod(Cylinder, { x: 0.3, y: 1.4, z: 0.0 }, { x: 0.3, y: 1.15, z: 0.38 }, 0.08, worn),
			rod(Cylinder, { x: -0.3, y: 1.4, z: 0.0 }, { x: -0.26, y: 1.15, z: 0.38 }, 0.08, worn),
			rod(Cylinder, { x: 0.12, y: 0.85, z: 0.1 }, { x: 0.14, y: 0.42, z: 0.25 }, 0.09, worn),
			rod(Cylinder, { x: -0.12, y: 0.85, z: 0.1 }, { x: -0.14, y: 0.42, z: 0.25 }, 0.09, worn),
		].map(|draw| { ..draw, material: metal }),
		[lamp_glow(Cube, { x: 0.0, y: 1.69, z: 0.17 }, { x: 0.11, y: 0.08, z: 0.03 }, Quat.identity, { r: 4.0, g: 1.3, b: 0.25 })],
	])
	figure(at(3.0, floor, 1.85), { x: -1.0, y: 0.0, z: 0.6 }, parts)
}

## The prospector, asleep on the far bench of the first booth, facing the
## door: a coat, a head with a grey beard, a hat tipped forward over his
## eyes, his arms folded.
prospector : List(Vocabulary.Draw)
prospector = {
	coat = { r: 0.25, g: 0.16, b: 0.08 }
	hat = { r: 0.2, g: 0.14, b: 0.08 }
	tip = Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.35)
	figure(
		at(2.82, floor, -3.15),
		{ x: 1.0, y: 0.0, z: 0.0 },
		[
			piece(Cube, { x: 0.0, y: 0.75, z: -0.02 }, { x: 0.42, y: 0.55, z: 0.26 }, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.15), coat),
			block({ x: 0.0, y: 0.5, z: 0.25 }, { x: 0.36, y: 0.14, z: 0.45 }, { r: 0.18, g: 0.15, b: 0.12 }),
			block({ x: 0.0, y: 0.72, z: 0.15 }, { x: 0.4, y: 0.1, z: 0.14 }, coat),
			piece(Sphere, { x: 0.0, y: 1.15, z: 0.06 }, { x: 0.24, y: 0.27, z: 0.24 }, Quat.identity, { r: 0.55, g: 0.38, b: 0.28 }),
			piece(Sphere, { x: 0.0, y: 1.02, z: 0.14 }, { x: 0.2, y: 0.3, z: 0.12 }, Quat.identity, { r: 0.55, g: 0.53, b: 0.5 }),
			piece(Cylinder, { x: 0.0, y: 1.27, z: 0.08 }, { x: 0.46, y: 0.03, z: 0.46 }, tip, hat),
			piece(Cylinder, { x: 0.0, y: 1.35, z: 0.05 }, { x: 0.24, y: 0.16, z: 0.24 }, tip, hat),
		],
	)
}

## The zebra from the road, at the pool table in a red waistcoat, standing
## in its Idle clip with a cue propped at its shoulder.
zebra : Assets.Ids -> List(Vocabulary.Draw)
zebra = |ids| {
	stands = at(9.9, floor, 1.9)
	[
		{ ..Draw.default, mesh: ids.zebra, pos: stands, rot: Quat.from_yaw(1.5707964), scale: { x: 0.22, y: 0.22, z: 0.22 }, pose: Pose.still(ids.zebra_idle, 0.0) },
		block(Vec3.add(stands, { x: 0.25, y: 0.95, z: 0.0 }), { x: 0.55, y: 0.42, z: 0.48 }, { r: 0.4, g: 0.05, b: 0.06 }),
		rod(Cylinder, Vec3.add(stands, { x: 0.75, y: 0.02, z: -0.4 }), Vec3.add(stands, { x: 0.55, y: 1.45, z: -0.25 }), 0.035, { r: 0.55, g: 0.4, b: 0.22 }),
	]
}

## The hooded stranger, alone on the far bench of the far booth, facing the
## door: a dark cloak and hood, a face in shadow with two faint red eyes,
## hands on the table.
stranger : List(Vocabulary.Draw)
stranger = {
	cloak = { r: 0.07, g: 0.07, b: 0.08 }
	figure(
		at(7.62, floor, -3.15),
		{ x: 1.0, y: 0.0, z: 0.0 },
		[
			piece(Cylinder, { x: 0.0, y: 0.8, z: 0.0 }, { x: 0.48, y: 0.72, z: 0.4 }, Quat.identity, cloak),
			piece(Sphere, { x: 0.0, y: 1.18, z: 0.0 }, { x: 0.34, y: 0.4, z: 0.34 }, Quat.identity, cloak),
			block({ x: 0.0, y: 1.14, z: 0.15 }, { x: 0.18, y: 0.2, z: 0.04 }, { r: 0.01, g: 0.01, b: 0.01 }),
			block({ x: 0.0, y: 0.78, z: 0.3 }, { x: 0.25, y: 0.08, z: 0.12 }, { r: 0.2, g: 0.15, b: 0.12 }),
			lamp_glow(Cube, { x: 0.045, y: 1.17, z: 0.172 }, { x: 0.03, y: 0.015, z: 0.01 }, Quat.identity, { r: 0.8, g: 0.2, b: 0.08 }),
			lamp_glow(Cube, { x: -0.045, y: 1.17, z: 0.172 }, { x: 0.03, y: 0.015, z: 0.01 }, Quat.identity, { r: 0.8, g: 0.2, b: 0.08 }),
		],
	)
}

## The room's point lights: the bar lamp's pool, the neon's blue spill, a
## pool under each booth's lamp (the far booth's dimmer, for the stranger),
## two under the pool table's long lamp, and the jukebox's glow.
lights : List(Vocabulary.Node)
lights = List.join([
	[
		Light(Light.point(at(4.0, 2.55, 2.4), scale(warm, 1.8), 5.0)),
		Light(Light.point(at(3.2, 2.45, 3.4), scale(neon, 0.45), 3.5)),
	],
	booth_places.map_with_index(|dx, i| Light(Light.point(at(dx, 2.4, -3.0), scale(warm, if (i == 2) 0.7 else 1.2), 3.4))),
	[
		Light(Light.point(at(9.9, 1.7, -0.7), { r: 1.6, g: 1.45, b: 1.0 }, 2.8)),
		Light(Light.point(at(9.9, 1.7, 0.3), { r: 1.6, g: 1.45, b: 1.0 }, 2.8)),
		Light(Light.point(at(10.9, 1.2, -3.3), { r: 1.5, g: 0.45, b: 0.8 }, 2.6)),
	],
])

tinted : Vocabulary.Rgb, Vocabulary.Rgb -> Vocabulary.Rgb
tinted = |colour, light| { r: colour.r * light.r, g: colour.g * light.g, b: colour.b * light.b }

scale : Vocabulary.Rgb, F32 -> Vocabulary.Rgb
scale = |c, k| { r: c.r * k, g: c.g * k, b: c.b * k }

smooth : F32 -> F32
smooth = |t| {
	c = F32.max(0.0, F32.min(1.0, t))
	c * c * (3.0 - 2.0 * c)
}

expect Roost.indoors(at(-1.0, 1.9, 0.0)) == 0.0 and Roost.indoors(at(3.0, 1.9, 0.0)) == 1.0

# The room's draws fit between 600 and the inside sign's 900.
expect {
	nodes = Roost.nodes(Assets.unloaded, { seconds: 0.0, moment: Daylight.moment_at(1.0), doors: 0.0 })
	ids = nodes.map(
		|node| match node {
			Draw(draw) => draw.id
			_ => 600
		},
	)
	ids.all(|id| id >= 500) and ids.keep_if(|id| id >= 600 and id < 900).len() < 300
}

expect Roost.shadow_light(0.0, Bool.True).is_empty() and Roost.shadow_light(1.0, Bool.True).len() == 1

expect Roost.point_lights == 8
