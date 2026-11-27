import Room
import pf.Vocabulary

## How a boxer moves while it spars, each move a curve over the bout's
## clock, `seconds`: the footwork of two boxers circling each other, the
## bounce on its toes, a jab thrown and pulled back, and a kangaroo's tail
## kick, rocked back onto its tail with both feet thrust out. Who throws
## what, and when, is the bout's (BoxingKangaroos.roc); how a body looks
## doing it is Kangaroo.roc's.
Sparring := [].{

	## Two boxers circling at `seconds`: their middle's `sway` from the ring's
	## middle, the level `axis` from one to the other, and how far each stands
	## from the middle, `apart`. They sway round each other, a little each
	## way, but stay side on to the walker at the ring's near side, so neither
	## hides the other; they close in and back off.
	circling : F32 -> {
		sway : Vocabulary.Vec3,
		axis : Vocabulary.Vec3,
		apart : F32,
	}
	circling = |seconds| {
		angle = 0.15 + 0.55 * (0.12 * seconds).sin() + 0.2 * (0.31 * seconds).sin()
		{
			sway: {
				x: 0.35 * (0.17 * seconds).sin(),
				y: 0.0,
				z: 0.25 * (0.23 * seconds).cos(),
			},
			axis: {
				x: angle.cos(),
				y: 0.0,
				z: angle.sin(),
			},
			apart: 1.06 + 0.14 * (0.8 * seconds + 1.0).sin(),
		}
	}

	## A boxer's bounce on its toes at `seconds`, a few centimetres, `phase`
	## keeping two boxers out of step.
	bounce : F32, { phase : F32 } -> F32
	bounce = |seconds, { phase }| 0.05 * (3.1415927 * (1.5 * seconds + phase)).sin().abs()

	## A jab every `every` seconds, `offset` into the cycle: the glove thrown out
	## and back over 0.3 s, from 0 to 1 and back.
	jab : F32, { every : F32, offset : F32 } -> F32
	jab = |seconds, { every, offset }| {
		into = Room.cycle(seconds + offset, { every: every })
		if into < 0.3 {
			(3.1415927 * into / 0.3).sin()
		} else {
			0.0
		}
	}

	## How far into a tail kick a kangaroo is, `into` seconds after it starts:
	## it rocks back onto its tail (0.5 s), thrusts both feet out (0.35 s),
	## holds a moment, and comes back down onto its feet (0.8 s), all within
	## two seconds.
	tail_kick : F32 -> F32
	tail_kick = |into|
		if into < 0.5 {
			0.55 * Room.ease(into / 0.5)
		} else if into < 0.85 {
			0.55 + 0.45 * Room.ease((into - 0.5) / 0.35)
		} else if into < 1.2 {
			1.0
		} else if into < 2.0 {
			1.0 - Room.ease((into - 1.2) / 0.8)
		} else {
			0.0
		}
}

# A jab goes out and comes back within 0.3 s, and the glove is home until
# the next.
expect {
	jab_at = |seconds| Sparring.jab(seconds, { every: 2.0, offset: 0.0 })
	jab_at(0.15) > 0.99 and jab_at(0.31) == 0.0 and jab_at(1.9) == 0.0 and jab_at(2.15) > 0.99
}

# A bounce stays within its few centimetres off the canvas.
expect {
	moments = List.repeat({}, 100).map_with_index(|_, i| 0.05 * i.to_f32())
	rises = moments.map(|seconds| Sparring.bounce(seconds, { phase: 0.31 }))
	rises.all(|rise| rise >= 0.0 and rise <= 0.05)
}
