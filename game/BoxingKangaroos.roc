import Kangaroo
import Ring
import Room
import Sparring
import Walk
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
		[
			boxer_draws({
				boxer: red,
				opponent: grey,
				coat: Kangaroo.red_coat,
				colour: Ring.red_corner,
			}),
			boxer_draws({
				boxer: grey,
				opponent: red,
				coat: Kangaroo.grey_coat,
				colour: Ring.blue_corner,
			}),
		].join()
	}

	## Where each boxer stands at `since_cut` and what it is doing. While the
	## red kicks, neither jabs and the red stops bouncing, and the grey hops
	## back.
	corners : F32 -> { red : Corner, grey : Corner }
	corners = |since_cut| {
		kick = BoxingKangaroos.tail_kick(since_cut)
		calm = 1.0 - Room.smooth(kick / 0.3)
		hop_back = 0.5 * Room.smooth(kick / 0.6)
		{ sway, axis, apart } = Sparring.circling(since_cut)
		middle = Vec3.add(Ring.middle, sway)
		{
			red: {
				at: Vec3.add(middle, Vec3.scale(axis, 0.0 - apart)),
				rise: calm * Sparring.bounce(since_cut, { phase: 0.0 }),
				jab_left: calm * Sparring.jab(since_cut, { every: 2.3, offset: 0.0 }),
				jab_right: calm * Sparring.jab(since_cut, { every: 3.1, offset: 1.2 }),
				kick,
			},
			grey: {
				at: Vec3.add(middle, Vec3.scale(axis, apart + hop_back)),
				rise: Sparring.bounce(since_cut, { phase: 0.31 }),
				jab_left: calm * Sparring.jab(since_cut, { every: 2.7, offset: 0.6 }),
				jab_right: calm * Sparring.jab(since_cut, { every: 3.7, offset: 2.0 }),
				kick: 0.0,
			},
		}
	}

	## How far into its tail kick the red is at `since_cut`: one every
	## `kick_every` seconds from `kick_first`.
	tail_kick : F32 -> F32
	tail_kick = |since_cut| {
		into = Room.cycle(since_cut - BoxingKangaroos.kick_first, { every: kick_every })
		Sparring.tail_kick(into)
	}

	## When the red first kicks, in seconds after the cut: the first kick the
	## walker sees comes 3 s after it stops at the ring (20.5 s after it
	## leaves the bar).
	kick_first : F32
	kick_first = Walk.leaves_bar + 23.5
}

## One boxer at a moment of the bout: its feet, how high it has bounced,
## how far each glove is thrown, and how far into its tail kick it is.
Corner : {
	at : Vocabulary.Vec3,
	rise : F32,
	jab_left : F32,
	jab_right : F32,
	kick : F32,
}

## How often the red kicks.
kick_every : F32
kick_every = 11.0

## A boxer drawn as a kangaroo, gloves up, facing its `opponent`, its fur
## tinted by `coat`, in its corner's `colour`.
boxer_draws : {
	boxer : Corner,
	opponent : Corner,
	coat : Vocabulary.Rgb,
	colour : Vocabulary.Rgb,
} -> List(Vocabulary.Draw)
boxer_draws = |{ boxer, opponent, coat, colour }|
	Kangaroo.boxer({
		at: boxer.at,
		facing: Vec3.sub(opponent.at, boxer.at),
		rise: boxer.rise,
		guard: 1.0,
		jab_left: boxer.jab_left,
		jab_right: boxer.jab_right,
		tail_kick: boxer.kick,
		coat,
		gloves: colour,
		trunks: colour,
	})

# The boxers stay inside the ropes, and never closer than 1.4 m apart.
expect {
	reach = Ring.post_half - 0.6
	is_inside_ropes = |place| {
		from_middle = Vec3.sub(place, Ring.middle)
		from_middle.x.abs() < reach and from_middle.z.abs() < reach
	}
	moments = List.repeat({}, 600).map_with_index(|_, i| 30.0 + 0.1 * i.to_f32())
	moments.all(
		|since_cut| {
			{ red, grey } = BoxingKangaroos.corners(since_cut)
			apart = Vec3.length(Vec3.sub(red.at, grey.at))
			is_inside_ropes(red.at) and is_inside_ropes(grey.at) and apart > 1.4
		},
	)
}

# The red's first kick the walker sees comes after the walker stops at the
# ring, it is over in two seconds, and the next comes `kick_every` later.
expect {
	kick = |after_first| BoxingKangaroos.tail_kick(BoxingKangaroos.kick_first + after_first)
	kick(-0.1) == 0.0 and kick(1.0) == 1.0 and kick(2.1) == 0.0 and kick(kick_every + 1.0) == 1.0
}
