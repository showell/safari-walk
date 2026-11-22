import Walk
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Material
import pf.Vocabulary

## The open jeep the rider sits in: its hood at the bottom of the picture,
## no windshield, the top of the dash just under the eye, two fenders, and a
## spare tyre lashed to the hood. It is Rocco's primitives, fixed to the
## rider's eye: it rolls and jolts with the camera (Walk.camera), and the
## scene's sun, sky and shadows light it, so the trees' shadows sweep over
## it and the dusk and the neon colour it.
Jeep := [].{

	nodes : F32 -> List(Vocabulary.Node)
	nodes = |walked| {
		eye = (Walk.camera(walked)).eye
		turn = Quat.from_axis_angle({ x: 0.0, y: 0.0, z: 1.0 }, 0.0 - Walk.roll(walked))
		place = |offset| Vec3.add(eye, Quat.rotate(offset, turn))
		tilt = Quat.mul(turn, Quat.from_axis_angle({ x: 1.0, y: 0.0, z: 0.0 }, 0.05))
		part = |id, shape, offset, size, rot, colour, material| Draw({
			..Draw.default,
			id,
			mesh: Mesh.primitive(shape),
			pos: place(offset),
			rot,
			scale: size,
			tint: colour,
			material,
		})
		[
			# The hood, sloping a little down to the front.
			part(500, Cube, { x: 0.0, y: -0.78, z: -1.95 }, { x: 1.3, y: 0.1, z: 1.7 }, tilt, paint, painted),
			# The fenders either side, a little lower and darker.
			part(501, Cube, { x: 0.8, y: -0.86, z: -1.9 }, { x: 0.3, y: 0.1, z: 1.7 }, tilt, fender, painted),
			part(502, Cube, { x: -0.8, y: -0.86, z: -1.9 }, { x: 0.3, y: 0.1, z: 1.7 }, tilt, fender, painted),
			# The top of the dash, where a windshield would stand.
			part(503, Cube, { x: 0.0, y: -0.66, z: -0.9 }, { x: 1.7, y: 0.1, z: 0.2 }, turn, dash, matte),
			# A spare tyre lashed to the hood, lying flat.
			part(504, Cylinder, { x: 0.38, y: -0.7, z: -2.25 }, { x: 0.5, y: 0.13, z: 0.5 }, tilt, tyre, matte),
			part(505, Cylinder, { x: 0.38, y: -0.69, z: -2.25 }, { x: 0.22, y: 0.14, z: 0.22 }, tilt, hub, matte),
		]
	}
}

## Sun-faded sand paint, a darker sand for the fenders, a black dash and
## tyre.
paint : Vocabulary.Rgb
paint = { r: 0.38, g: 0.34, b: 0.14 }

fender : Vocabulary.Rgb
fender = { r: 0.26, g: 0.24, b: 0.1 }

hub : Vocabulary.Rgb
hub = { r: 0.2, g: 0.19, b: 0.15 }

dash : Vocabulary.Rgb
dash = { r: 0.06, g: 0.06, b: 0.06 }

tyre : Vocabulary.Rgb
tyre = { r: 0.04, g: 0.04, b: 0.04 }

## Old paint with a little shine, so it catches the low sun and the neon;
## the dash and the tyre are rubber.
painted : Material.Override
painted = { ..Material.default, properties: [Roughness(0.8), Metallic(0.0)] }

matte : Material.Override
matte = { ..Material.default, properties: [Roughness(0.9)] }

expect Jeep.nodes(0.0).len() == 6
