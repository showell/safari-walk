import linalg.Vec3
import pf.Vocabulary

## The walker: how far down the road, and the eye that sways with each step.
## The road runs from z = 0 toward -z.
Walk := [].{

	## The road's length in metres. At its end the picture fades to black and
	## the walk starts again from the afternoon. The trees and the grass
	## repeat along it (Roadside), so a longer road costs no more draws.
	road_length : F32
	road_length = 320.0

	## Walking pace, in metres a second: a brisk jog, so the verges stream
	## past; one walk down the road takes about 83 seconds. What happens on
	## the road (the zebras, the pond, the kangaroo, the sunset) is placed by
	## the walker's distance, so a change of pace moves none of it.
	pace : F32
	pace = 5.3

	## The walked distance after `seconds` more, back to the start past the end.
	walked_after : F32, F32 -> F32
	walked_after = |walked, seconds| {
		next = walked + pace * seconds
		if (next >= road_length) next - road_length else next
	}

	## How much of the road is behind the walker, from 0 to 1.
	fraction : F32 -> F32
	fraction = |walked| walked / road_length

	## Seconds since this walk down the road began.
	seconds_in : F32 -> F32
	seconds_in = |walked| walked / pace

	## How much of the picture shows, from 0 (black) to 1: it fades in over
	## the first 6 metres and out over the last 12 (one and a half seconds
	## and three), so the jump back to the start of the road is never seen.
	shown : F32 -> F32
	shown = |walked| {
		fade_in = F32.min(1.0, walked / 6.0)
		fade_out = F32.min(1.0, (road_length - walked) / 12.0)
		F32.max(0.0, F32.min(fade_in, fade_out))
	}

	## The eye: 1.65 m up, rising and falling a little with each stride and
	## swaying side to side every two, with a slight roll.
	camera : F32 -> Vocabulary.Camera
	camera = |walked| {
		stride = walked * 3.1415927 / step_length
		eye = { x: 0.033 * (stride / 2.0).sin() + 0.4 * (walked * 0.021).sin(), y: 1.65 + 0.023 * stride.sin().abs(), z: -walked }
		ahead = { x: 0.6 * (walked * 0.013).sin(), y: -0.25, z: -12.0 }
		roll = 0.0053 * (stride / 2.0).sin()
		{ eye, target: Vec3.add(eye, ahead), up: { x: roll, y: 1.0, z: 0.0 }, fov_y: 1.0 }
	}

}

## Metres from one footfall to the next: a faster jogger's longer stride,
## about 3.4 footfalls a second at the pace (the bob and the roll follow
## the footfalls).
step_length : F32
step_length = 1.55

expect Walk.walked_after(319.5, 0.5) < 3.0

expect Walk.camera(0.0).eye.y == 1.65

expect Walk.shown(0.0) == 0.0 and Walk.shown(100.0) == 1.0 and Walk.shown(Walk.road_length) == 0.0

# The eye moves down the road from the first step.
expect Walk.camera(Walk.walked_after(0.0, 1.0)).eye.z < -3.9
