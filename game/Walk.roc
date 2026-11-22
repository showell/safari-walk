import linalg.Vec3
import pf.Emitter
import pf.Vocabulary

## The walker: how far down the road, the eye that sways with each step, and
## the dust the feet kick up. The road runs from z = 0 toward -z.
Walk := [].{

	## The road's length in metres. The walk starts again at its end.
	road_length : F32
	road_length = 200.0

	## Walking pace, in metres a second: a slow stroll, so the light has time
	## to change.
	pace : F32
	pace = 1.4

	## The walked distance after `seconds` more, back to the start past the end.
	walked_after : F32, F32 -> F32
	walked_after = |walked, seconds| {
		next = walked + pace * seconds
		if (next >= road_length) next - road_length else next
	}

	## How much of the road is behind the walker, from 0 to 1.
	fraction : F32 -> F32
	fraction = |walked| walked / road_length

	## The eye: 1.65 m up, rising and falling a little with each step and
	## swaying side to side every two steps, with a slight roll.
	camera : F32 -> Vocabulary.Camera
	camera = |walked| {
		stride = walked * 3.1415927 / step_length
		eye = { x: 0.05 * (stride / 2.0).sin() + 0.4 * (walked * 0.021).sin(), y: 1.65 + 0.035 * stride.sin().abs(), z: -walked }
		ahead = { x: 0.6 * (walked * 0.013).sin(), y: -0.25, z: -12.0 }
		roll = 0.008 * (stride / 2.0).sin()
		{ eye, target: Vec3.add(eye, ahead), up: { x: roll, y: 1.0, z: 0.0 }, fov_y: 1.0 }
	}

	## Fine road dust lifted at the feet. The breeze at the walker's back
	## carries it ahead and up into view, where the low sun lights it.
	dust : F32 -> Vocabulary.Emitter
	dust = |walked| {
		..Emitter.default,
		id: 1,
		position: { x: 0.0, y: 0.05, z: -walked - 0.7 },
		rate: 18.0,
		lifetime: 4.5,
		start_size: 0.08,
		end_size: 1.3,
		start_colour: { r: 0.70, g: 0.55, b: 0.38, a: 0.22 },
		end_colour: { r: 0.78, g: 0.64, b: 0.48, a: 0.0 },
		velocity: { x: 0.3, y: 0.3, z: -2.4 },
		velocity_spread: { x: 0.35, y: 0.12, z: 0.4 },
		drag: 0.15,
		seed: 7,
	}
}

## Metres from one footfall to the next.
step_length : F32
step_length = 0.75

expect Walk.walked_after(199.0, 1.0) < 1.0

expect Walk.camera(0.0).eye.y == 1.65
