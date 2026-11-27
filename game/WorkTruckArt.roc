import Camp
import Room
import linalg.Quat
import pf.Material
import pf.Vocabulary

## The crew's work truck, parked behind the fire: a white utility pickup in
## the radio company's colours, a red stripe down each side and the
## company's emblem on both doors, dusty along its sills. A service body
## of side lockers stands on its back, under a ladder rack with an aluminium
## ladder on it; a coil of black cable lies on the lockers, a whip antenna
## stands on the cab, and an amber beacon, off, sits on its roof. Two
## traffic cones stand by its tailgate.
##
## It is built in its own frame (y up, +z its front, the ground at y 0),
## 5.5 m long and 2 m wide, of Rocco's primitives.
WorkTruckArt := [].{

	## The truck's draws in its own frame.
	parts : List(Vocabulary.Draw)
	parts = List.join([
		List.join([
			wheel_draws({ x: 0.86, z: 1.75 }),
			wheel_draws({ x: -0.86, z: 1.75 }),
			wheel_draws({ x: 0.86, z: -1.7 }),
			wheel_draws({ x: -0.86, z: -1.7 }),
		]),
		draws_in_material(body_draws, paint),
		draws_in_material(glass_draws, shiny),
		draws_in_material(fitting_draws, metal),
		Room.placed(
			{
				x: 0.99,
				y: 1.27,
				z: 1.0,
			},
			Quat.from_yaw(1.5707964),
			Camp.emblem_draws(0.55),
		),
		Room.placed(
			{
				x: -0.99,
				y: 1.27,
				z: 1.0,
			},
			Quat.from_yaw(-1.5707964),
			Camp.emblem_draws(0.55),
		),
		ladder_draws,
		cone_draws({ x: -0.7, z: -3.4 }),
		cone_draws({ x: -1.4, z: -3.0 }),
	])
}

white : Vocabulary.Rgb
white = Camp.company_white

dark : Vocabulary.Rgb
dark = {
	r: 0.05,
	g: 0.05,
	b: 0.055,
}

dust : Vocabulary.Rgb
dust = {
	r: 0.36,
	g: 0.3,
	b: 0.22,
}

steel : Vocabulary.Rgb
steel = {
	r: 0.45,
	g: 0.45,
	b: 0.46,
}

aluminium : Vocabulary.Rgb
aluminium = {
	r: 0.7,
	g: 0.7,
	b: 0.72,
}

## The truck's enamel, its windows' glass and its bare metal fittings.
paint : Material.Override
paint = { ..Material.default, properties: [Metallic(0.2), Roughness(0.45)] }

shiny : Material.Override
shiny = { ..Material.default, properties: [Roughness(0.08)] }

metal : Material.Override
metal = { ..Material.default, properties: [Metallic(0.8), Roughness(0.35)] }

draws_in_material : List(Vocabulary.Draw), Material.Override -> List(Vocabulary.Draw)
draws_in_material = |draws, material| draws.map(|draw| { ..draw, material })

## A wheel at `x` across and `z` along: the tyre, its axis across the
## truck, and the hub.
wheel_draws : { x : F32, z : F32 } -> List(Vocabulary.Draw)
wheel_draws = |{ x, z }| {
	across = Quat.from_axis_angle(
		{
			x: 0.0,
			y: 0.0,
			z: 1.0,
		},
		1.5707964,
	)
	[
		Room.piece(
			Cylinder,
			{ x, y: 0.38, z },
			{
				x: 0.76,
				y: 0.28,
				z: 0.76,
			},
			across,
			{
				r: 0.03,
				g: 0.03,
				b: 0.03,
			},
		),
		{ ..Room.piece(
			Cylinder,
			{
				x: x * 1.02,
				y: 0.38,
				z,
			},
			{
				x: 0.38,
				y: 0.28,
				z: 0.38,
			},
			across,
			steel,
		), material: metal },
	]
}

## The painted body: the chassis, the hood, the cab, the service body with
## its locker doors, the red stripe and the dust along the sills.
body_draws : List(Vocabulary.Draw)
body_draws = {
	locker_seam = |{ x, z }| Room.block(
		{ x, y: 1.05, z },
		{
			x: 0.02,
			y: 0.8,
			z: 0.025,
		},
		dark,
	)
	[
		Room.block(
			{
				x: 0.0,
				y: 0.52,
				z: 0.0,
			},
			{
				x: 1.7,
				y: 0.25,
				z: 5.4,
			},
			dark,
		),
		Room.block(
			{
				x: 0.0,
				y: 0.85,
				z: 2.2,
			},
			{
				x: 1.95,
				y: 0.5,
				z: 1.05,
			},
			white,
		),
		Room.block(
			{
				x: 0.0,
				y: 1.27,
				z: 1.02,
			},
			{
				x: 1.95,
				y: 1.35,
				z: 1.4,
			},
			white,
		),
		Room.block(
			{
				x: 0.0,
				y: 1.05,
				z: -1.2,
			},
			{
				x: 1.95,
				y: 0.95,
				z: 2.85,
			},
			white,
		),
		Room.block(
			{
				x: 0.0,
				y: 0.98,
				z: 0.05,
			},
			{
				x: 1.97,
				y: 0.1,
				z: 5.25,
			},
			Camp.company_red,
		),
		Room.block(
			{
				x: 0.0,
				y: 0.68,
				z: 0.05,
			},
			{
				x: 1.97,
				y: 0.2,
				z: 5.25,
			},
			dust,
		),
		locker_seam({ x: 0.98, z: -0.3 }),
		locker_seam({ x: 0.98, z: -1.2 }),
		locker_seam({ x: 0.98, z: -2.1 }),
		locker_seam({ x: -0.98, z: -0.3 }),
		locker_seam({ x: -0.98, z: -1.2 }),
		locker_seam({ x: -0.98, z: -2.1 }),
		Room.block(
			{
				x: 0.0,
				y: 1.6,
				z: -2.0,
			},
			{
				x: 0.6,
				y: 0.14,
				z: 0.6,
			},
			dark,
		),
		Room.block(
			{
				x: 0.0,
				y: 0.82,
				z: 2.73,
			},
			{
				x: 1.6,
				y: 0.35,
				z: 0.03,
			},
			dark,
		),
	]
}

## The windscreen, leaning back, the side windows, the dark headlamps and
## tail lamps, and the amber beacon on the roof.
glass_draws : List(Vocabulary.Draw)
glass_draws = [
	Room.piece(
		Cube,
		{
			x: 0.0,
			y: 1.62,
			z: 1.72,
		},
		{
			x: 1.75,
			y: 0.62,
			z: 0.04,
		},
		Quat.from_axis_angle(
			{
				x: 1.0,
				y: 0.0,
				z: 0.0,
			},
			-0.35,
		),
		dark,
	),
	Room.block(
		{
			x: 0.985,
			y: 1.65,
			z: 1.0,
		},
		{
			x: 0.03,
			y: 0.45,
			z: 1.1,
		},
		dark,
	),
	Room.block(
		{
			x: -0.985,
			y: 1.65,
			z: 1.0,
		},
		{
			x: 0.03,
			y: 0.45,
			z: 1.1,
		},
		dark,
	),
	Room.block(
		{
			x: 0.0,
			y: 1.62,
			z: 0.31,
		},
		{
			x: 1.5,
			y: 0.4,
			z: 0.03,
		},
		dark,
	),
	Room.block(
		{
			x: 0.65,
			y: 0.93,
			z: 2.73,
		},
		{
			x: 0.32,
			y: 0.16,
			z: 0.03,
		},
		{
			r: 0.6,
			g: 0.6,
			b: 0.55,
		},
	),
	Room.block(
		{
			x: -0.65,
			y: 0.93,
			z: 2.73,
		},
		{
			x: 0.32,
			y: 0.16,
			z: 0.03,
		},
		{
			r: 0.6,
			g: 0.6,
			b: 0.55,
		},
	),
	Room.block(
		{
			x: 0.85,
			y: 0.95,
			z: -2.63,
		},
		{
			x: 0.16,
			y: 0.25,
			z: 0.03,
		},
		{
			r: 0.35,
			g: 0.03,
			b: 0.02,
		},
	),
	Room.block(
		{
			x: -0.85,
			y: 0.95,
			z: -2.63,
		},
		{
			x: 0.16,
			y: 0.25,
			z: 0.03,
		},
		{
			r: 0.35,
			g: 0.03,
			b: 0.02,
		},
	),
	Room.block(
		{
			x: 0.0,
			y: 2.0,
			z: 0.9,
		},
		{
			x: 0.36,
			y: 0.12,
			z: 0.2,
		},
		{
			r: 0.8,
			g: 0.38,
			b: 0.04,
		},
	),
]

## The bare metal: the bumpers, the mirrors, the locker handles, the ladder
## rack's two frames and the antenna on the cab.
fitting_draws : List(Vocabulary.Draw)
fitting_draws = {
	rack = |z| [
		Room.rod(
			Cube,
			{ x: 0.92, y: 1.5, z },
			{ x: 0.92, y: 2.25, z },
			0.06,
			steel,
		),
		Room.rod(
			Cube,
			{ x: -0.92, y: 1.5, z },
			{ x: -0.92, y: 2.25, z },
			0.06,
			steel,
		),
		Room.block(
			{ x: 0.0, y: 2.25, z },
			{
				x: 1.9,
				y: 0.06,
				z: 0.06,
			},
			steel,
		),
	]
	handle = |{ x, z }| Room.block(
		{ x, y: 1.15, z },
		{
			x: 0.03,
			y: 0.04,
			z: 0.14,
		},
		steel,
	)
	List.join([
		[
			Room.block(
				{
					x: 0.0,
					y: 0.5,
					z: 2.78,
				},
				{
					x: 2.0,
					y: 0.18,
					z: 0.15,
				},
				steel,
			),
			Room.block(
				{
					x: 0.0,
					y: 0.5,
					z: -2.7,
				},
				{
					x: 2.0,
					y: 0.16,
					z: 0.12,
				},
				steel,
			),
			Room.block(
				{
					x: 1.08,
					y: 1.55,
					z: 1.62,
				},
				{
					x: 0.05,
					y: 0.26,
					z: 0.18,
				},
				dark,
			),
			Room.block(
				{
					x: -1.08,
					y: 1.55,
					z: 1.62,
				},
				{
					x: 0.05,
					y: 0.26,
					z: 0.18,
				},
				dark,
			),
			Room.rod(
				Cylinder,
				{
					x: 0.8,
					y: 1.95,
					z: 0.45,
				},
				{
					x: 0.82,
					y: 3.1,
					z: 0.4,
				},
				0.015,
				dark,
			),
			handle({ x: 0.985, z: -0.75 }),
			handle({ x: 0.985, z: -1.65 }),
			handle({ x: -0.985, z: -0.75 }),
			handle({ x: -0.985, z: -1.65 }),
		],
		rack(-0.15),
		rack(-2.45),
	])
}

## The aluminium ladder on the rack, overhanging the cab a little, its two
## rails and its rungs.
ladder_draws : List(Vocabulary.Draw)
ladder_draws = {
	rails = [
		Room.block(
			{
				x: 0.22,
				y: 2.31,
				z: -1.1,
			},
			{
				x: 0.05,
				y: 0.06,
				z: 3.7,
			},
			aluminium,
		),
		Room.block(
			{
				x: -0.22,
				y: 2.31,
				z: -1.1,
			},
			{
				x: 0.05,
				y: 0.06,
				z: 3.7,
			},
			aluminium,
		),
	]
	rungs = List.repeat({}, 11).map_with_index(
		|_, rung| Room.block(
			{
				x: 0.0,
				y: 2.31,
				z: 0.6 - 0.33 * rung.to_f32(),
			},
			{
				x: 0.44,
				y: 0.03,
				z: 0.03,
			},
			aluminium,
		),
	)
	List.join([rails, rungs]).map(|draw| { ..draw, material: metal })
}

## A traffic cone on the ground at `x` across and `z` along: its square
## foot, three tapering tiers in hi-vis orange and a white reflective band.
cone_draws : { x : F32, z : F32 } -> List(Vocabulary.Draw)
cone_draws = |{ x, z }| {
	orange = {
		r: 0.95,
		g: 0.3,
		b: 0.03,
	}
	[
		Room.block(
			{ x, y: 0.015, z },
			{
				x: 0.36,
				y: 0.03,
				z: 0.36,
			},
			orange,
		),
		Room.piece(
			Cylinder,
			{ x, y: 0.1, z },
			{
				x: 0.25,
				y: 0.15,
				z: 0.25,
			},
			Quat.identity,
			orange,
		),
		Room.piece(
			Cylinder,
			{ x, y: 0.24, z },
			{
				x: 0.18,
				y: 0.14,
				z: 0.18,
			},
			Quat.identity,
			Camp.company_white,
		),
		Room.piece(
			Cylinder,
			{ x, y: 0.37, z },
			{
				x: 0.11,
				y: 0.13,
				z: 0.11,
			},
			Quat.identity,
			orange,
		),
	]
}

# The truck stands on its wheels: nothing of it below the ground, and its
# tyres touch it.
expect {
	bottoms = WorkTruckArt.parts.map(|draw| draw.pos.y - 0.5 * draw.scale.y)
	lowest = bottoms.fold(10.0, F32.min)
	lowest > -0.01 and lowest < 0.05
}
