import Camp
import Room
import WorkRobot
import linalg.Quat
import linalg.Vec3
import pf.Material
import pf.Vocabulary

## How the crew round the campfire looks, apart from the robots themselves
## (WorkRobotArt.roc): each robot's paint, vest and face, the beer bottles,
## the cable reel the laugher sits on, the cooler and the stoker's stick.
## Where each stands and what each does is CampCrew.roc's.
CampCrewArt := [].{

	## The drinker: olive paint, an orange vest, oval eyes in its visor.
	drinker : WorkRobot.Build
	drinker = {
		paint: { r: 0.3, g: 0.33, b: 0.2 },
		trim: { r: 0.1, g: 0.1, b: 0.09 },
		vest: { r: 0.95, g: 0.36, b: 0.04 },
		face: Visor,
		glow: { r: 1.0, g: 2.0, b: 1.3 },
	}

	## The laugher: worn safety yellow, round amber eyes over a grille.
	laugher : WorkRobot.Build
	laugher = {
		paint: { r: 0.62, g: 0.47, b: 0.1 },
		trim: { r: 0.12, g: 0.12, b: 0.13 },
		vest: { r: 0.95, g: 0.4, b: 0.05 },
		face: Grille,
		glow: { r: 2.6, g: 1.5, b: 0.4 },
	}

	## The stoker: steel blue, a lime vest, round cyan eyes.
	stoker : WorkRobot.Build
	stoker = {
		paint: { r: 0.18, g: 0.27, b: 0.42 },
		trim: { r: 0.08, g: 0.09, b: 0.11 },
		vest: { r: 0.55, g: 0.85, b: 0.08 },
		face: Eyes,
		glow: { r: 0.6, g: 1.9, b: 2.4 },
	}

	## A brown bottle of beer `size` times a real one, its middle at `grip`
	## and its neck along `axis`: the brown glass, a cream label, the
	## shoulder, the neck and a gold cap. Its glass glints faintly amber, as
	## the firelight through it would.
	beer : { grip : Vocabulary.Vec3, axis : Vocabulary.Vec3, size : F32 } -> List(Vocabulary.Draw)
	beer = |{ grip, axis, size }| Room.placed(grip, Quat.between({ x: 0.0, y: 1.0, z: 0.0 }, axis), Room.grown(size, bottle_parts))

	## The empty cable reel the laugher sits on, standing at `at`, `size`
	## times the laugher's own scale: two round wooden flanges on a drum with
	## a few turns of black cable left on it.
	reel : Vocabulary.Vec3, F32 -> List(Vocabulary.Draw)
	reel = |at, size| {
		wood = { r: 0.36, g: 0.25, b: 0.14 }
		disc = |y, across, tall, colour| Room.piece(Cylinder, { x: 0.0, y, z: 0.0 }, { x: across, y: tall, z: across }, Quat.identity, colour)
		Room.placed(
			at,
			Quat.identity,
			Room.grown(
				size,
				[
					disc(0.03, 0.85, 0.05, wood),
					disc(0.31, 0.36, 0.52, wood),
					disc(0.31, 0.48, 0.3, { r: 0.04, g: 0.04, b: 0.04 }),
					disc(0.59, 0.85, 0.05, wood),
				],
			),
		)
	}

	## A red cooler with a white lid at `at`, turned `turn`, a full bottle
	## standing on it.
	cooler : Vocabulary.Vec3, F32 -> List(Vocabulary.Draw)
	cooler = |at, turn| List.join([
		Room.placed(
			at,
			Quat.from_yaw(turn),
			Room.grown(
				1.3,
				[
					Room.block({ x: 0.0, y: 0.19, z: 0.0 }, { x: 0.56, y: 0.36, z: 0.36 }, { r: 0.55, g: 0.06, b: 0.05 }),
					Room.block({ x: 0.0, y: 0.39, z: 0.0 }, { x: 0.58, y: 0.06, z: 0.38 }, Camp.company_white),
					Room.block({ x: 0.0, y: 0.44, z: 0.0 }, { x: 0.3, y: 0.03, z: 0.05 }, { r: 0.1, g: 0.1, b: 0.1 }),
				],
			),
		),
		CampCrewArt.beer({ grip: Vec3.add(at, { x: 0.18, y: 0.72, z: 0.06 }), axis: { x: 0.0, y: 1.0, z: 0.0 }, size: 1.4 }),
	])

	## An empty bottle on its side in the grass at `at`.
	empty_bottle : Vocabulary.Vec3 -> List(Vocabulary.Draw)
	empty_bottle = |at|
		CampCrewArt.beer({ grip: { ..at, y: 0.046 }, axis: Vec3.normalize({ x: 1.0, y: 0.0, z: 0.35 }), size: 1.4 })

	## The stoker's stick: a long, stout dry branch, pale enough to read
	## against the dusk from the road, from a little behind its `grip`
	## to its charred `tip`, which glows `hot` times its resting glow.
	stick : { grip : Vocabulary.Vec3, tip : Vocabulary.Vec3, hot : F32 } -> List(Vocabulary.Draw)
	stick = |{ grip, tip, hot }| {
		along = Vec3.normalize(Vec3.sub(tip, grip))
		back = Vec3.sub(grip, Vec3.scale(along, 0.3))
		charred = Vec3.lerp(grip, tip, 0.85)
		[
			Room.rod(Cylinder, back, charred, 0.045, { r: 0.42, g: 0.29, b: 0.16 }),
			Room.rod(Cylinder, charred, tip, 0.038, { r: 0.04, g: 0.03, b: 0.03 }),
			Room.lamp_glow(Sphere, tip, { x: 0.05, y: 0.05, z: 0.05 }, Quat.identity, Room.scale({ r: 3.0, g: 0.8, b: 0.1 }, hot)),
		]
	}
}

bottle_parts : List(Vocabulary.Draw)
bottle_parts = {
	glass = { r: 0.3, g: 0.13, b: 0.03 }
	shine = { ..Material.default, properties: [Roughness(0.12)] }
	cylinder = |y, across, tall, colour| Room.piece(Cylinder, { x: 0.0, y, z: 0.0 }, { x: across, y: tall, z: across }, Quat.identity, colour)
	parts = [
		cylinder(0.0, 0.065, 0.15, glass),
		cylinder(-0.005, 0.068, 0.075, { r: 0.9, g: 0.85, b: 0.68 }),
		Room.piece(Sphere, { x: 0.0, y: 0.075, z: 0.0 }, { x: 0.065, y: 0.05, z: 0.065 }, Quat.identity, glass),
		cylinder(0.125, 0.026, 0.07, glass),
		cylinder(0.163, 0.03, 0.012, { r: 0.6, g: 0.48, b: 0.15 }),
	]
	parts.map(|draw| { ..draw, material: shine, glow: if (draw.tint == glass) amber_glint else draw.glow })
}

amber_glint : Vocabulary.Rgb
amber_glint = { r: 0.4, g: 0.15, b: 0.02 }
