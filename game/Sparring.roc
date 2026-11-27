import linalg.Vec3
import pf.Vocabulary
import Room

## How a boxer moves while it spars, each move a curve over the bout's clock
## `t`, in seconds: the footwork of two boxers circling each other, the
## bounce on its toes, a jab thrown and pulled back, and a kangaroo's tail
## kick, rocked back onto its tail with both feet thrust out. Who throws
## what, and when, is the bout's (BoxingKangaroos.roc); how a body looks
## doing it is Kangaroo.roc's.
Sparring := [].{

	## Two boxers circling at `t`: their middle's `sway` from the ring's middle,
	## the level `axis` from one to the other, and how far each stands from the
	## middle, `apart`. They sway round each other, a little each way, but stay
	## side on to the walker at the ring's near side, so neither hides the
	## other; they close in and back off.
	circling : F32 -> { sway : Vocabulary.Vec3, axis : Vocabulary.Vec3, apart : F32 }
	circling = |t| {
		angle = 0.15 + 0.55 * (0.12 * t).sin() + 0.2 * (0.31 * t).sin()
		{
			sway: { x: 0.35 * (0.17 * t).sin(), y: 0.0, z: 0.25 * (0.23 * t).cos() },
			axis: { x: angle.cos(), y: 0.0, z: angle.sin() },
			apart: 1.06 + 0.14 * (0.8 * t + 1.0).sin(),
		}
	}

	## A boxer's bounce on its toes at `t`, a few centimetres, `phase` keeping
	## two boxers out of step.
	bounce : F32, { phase : F32 } -> F32
	bounce = |t, { phase }| 0.05 * (3.1415927 * (1.5 * t + phase)).sin().abs()

	## A jab every `every` seconds, `offset` into the cycle: the glove thrown out
	## and back over 0.3 s, from 0 to 1 and back.
	jab : F32, { every : F32, offset : F32 } -> F32
	jab = |t, { every, offset }| {
		into = Room.cycle(t + offset, { every: every })
		if (into < 0.3) (3.1415927 * into / 0.3).sin() else 0.0
	}

	## How far into a tail kick a kangaroo is, `into` seconds after it starts:
	## it rocks back onto its tail (0.5 s), thrusts both feet out (0.35 s),
	## holds a moment, and comes back down onto its feet (0.8 s), all within
	## two seconds.
	tail_kick : F32 -> F32
	tail_kick = |into|
		if (into < 0.5) 0.55 * Room.ease(into / 0.5)
		else if (into < 0.85) 0.55 + 0.45 * Room.ease((into - 0.5) / 0.35)
		else if (into < 1.2) 1.0
		else if (into < 2.0) 1.0 - Room.ease((into - 1.2) / 0.8)
		else 0.0
}

# A jab goes out and comes back within 0.3 s, and the glove is home until
# the next.
expect Sparring.jab(0.15, { every: 2.0, offset: 0.0 }) == 1.0 and Sparring.jab(0.31, { every: 2.0, offset: 0.0 }) == 0.0 and Sparring.jab(2.15, { every: 2.0, offset: 0.0 }) == 1.0

# A bounce stays within its few centimetres off the canvas.
expect List.repeat({}, 100).map_with_index(|_, i| Sparring.bounce(0.05 * i.to_f32(), { phase: 0.31 })).all(|rise| rise >= 0.0 and rise <= 0.05)
