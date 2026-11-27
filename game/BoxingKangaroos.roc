import Kangaroo
import Ring
import Room
import Sparring
import linalg.Vec3
import pf.Vocabulary

## The bout in the back room's ring: two kangaroo bucks spar, the road's red
## kangaroo in the red corner and an eastern grey in the blue. They stand
## tall on their tails, gloves up, bouncing on their toes; they circle,
## closing in and backing off; each jabs now and then, out of step with the
## other; and every `kick_every` seconds the red rocks back on its tail and
## kicks with both feet, and the grey hops back out of reach.
##
## The bout's clock is the walk's seconds since the cut to the porch
## (Walk.since_cut), so a pause holds the fight still. How each move goes is
## Sparring.roc's, and how a kangaroo looks making it is Kangaroo.roc's.
BoxingKangaroos := [].{

	## The two boxers at `since_cut`, each facing the other.
	boxers : F32 -> List(Vocabulary.Draw)
	boxers = |since_cut| {
		{ red, grey } = BoxingKangaroos.corners(since_cut)
		List.join([
			kangaroo_boxer({ boxer: red, opponent: grey, coat: Kangaroo.red_coat, colour: Ring.red_corner }),
			kangaroo_boxer({ boxer: grey, opponent: red, coat: Kangaroo.grey_coat, colour: Ring.blue_corner }),
		])
	}

	## Where each boxer stands at `t` and what it is doing. While the red
	## kicks, neither jabs and the red stops bouncing, and the grey hops back.
	corners : F32 -> { red : Corner, grey : Corner }
	corners = |t| {
		kick = BoxingKangaroos.tail_kick(t)
		calm = 1.0 - Room.smooth(kick / 0.3)
		hop_back = 0.5 * Room.smooth(kick / 0.6)
		{ sway, axis, apart } = Sparring.circling(t)
		middle = Vec3.add(Ring.middle, sway)
		{
			red: {
				at: Vec3.add(middle, Vec3.scale(axis, 0.0 - apart)),
				rise: calm * Sparring.bounce(t, { phase: 0.0 }),
				jab_left: calm * Sparring.jab(t, { every: 2.3, offset: 0.0 }),
				jab_right: calm * Sparring.jab(t, { every: 3.1, offset: 1.2 }),
				kick,
			},
			grey: {
				at: Vec3.add(middle, Vec3.scale(axis, apart + hop_back)),
				rise: Sparring.bounce(t, { phase: 0.31 }),
				jab_left: calm * Sparring.jab(t, { every: 2.7, offset: 0.6 }),
				jab_right: calm * Sparring.jab(t, { every: 3.7, offset: 2.0 }),
				kick: 0.0,
			},
		}
	}

	## How far into its tail kick the red is at `t`: one every `kick_every`
	## seconds from `kick_first`.
	tail_kick : F32 -> F32
	tail_kick = |t| Sparring.tail_kick(Room.cycle(t - BoxingKangaroos.kick_first, { every: kick_every }))

	## When the red first kicks, in seconds after the cut: the first kick the
	## walker sees comes 3 s after it stops at the ring.
	kick_first : F32
	kick_first = 60.0
}

## One boxer at a moment of the bout: its feet, how high it has bounced,
## how far each glove is thrown, and how far into its tail kick it is.
Corner : { at : Vocabulary.Vec3, rise : F32, jab_left : F32, jab_right : F32, kick : F32 }

## How often the red kicks.
kick_every : F32
kick_every = 11.0

## A boxer drawn as a kangaroo, gloves up, facing its `opponent`, its fur
## tinted by `coat`, in its corner's `colour`.
kangaroo_boxer : { boxer : Corner, opponent : Corner, coat : Vocabulary.Rgb, colour : Vocabulary.Rgb } -> List(Vocabulary.Draw)
kangaroo_boxer = |{ boxer, opponent, coat, colour }|
	Kangaroo.boxer({ at: boxer.at, facing: Vec3.sub(opponent.at, boxer.at), rise: boxer.rise, guard: 1.0, jab_left: boxer.jab_left, jab_right: boxer.jab_right, tail_kick: boxer.kick, coat, gloves: colour, trunks: colour })

# The boxers stay inside the ropes, and never closer than 1.4 m apart.
expect {
	moments = List.repeat({}, 600).map_with_index(|_, i| 30.0 + 0.1 * i.to_f32())
	moments.all(
		|t| {
			{ red, grey } = BoxingKangaroos.corners(t)
			inside_ropes = |p| (p.x - Ring.middle.x).abs() < Ring.post_half - 0.6 and (p.z - Ring.middle.z).abs() < Ring.post_half - 0.6
			inside_ropes(red.at) and inside_ropes(grey.at) and Vec3.length(Vec3.sub(red.at, grey.at)) > 1.4
		},
	)
}

# The red's first kick the walker sees comes after the walker stops at the
# ring, it is over in two seconds, and the next comes `kick_every` later.
expect {
	first = BoxingKangaroos.kick_first
	BoxingKangaroos.tail_kick(first - 0.1) == 0.0 and BoxingKangaroos.tail_kick(first + 1.0) == 1.0 and BoxingKangaroos.tail_kick(first + 2.1) == 0.0 and BoxingKangaroos.tail_kick(first + kick_every + 1.0) == 1.0
}
