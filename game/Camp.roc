import Room
import linalg.Quat
import pf.Vocabulary

## Where the radio company's crew camps for the evening: a fire on the left
## verge a little before the tavern, 6 m off the road's middle, their work truck
## parked behind it. The company's colours are the towers' red and white,
## and its emblem, a red lattice tower on a white disc, is on the truck's
## doors and the crew's vests. The walk slows as it passes the camp
## (`Camp.pace_share`). Shared by the fire (Campfire.roc), the crew
## (CampCrew.roc), the robots (WorkRobot.roc) and the truck (WorkTruckArt.roc).
Camp := [].{

	## The middle of the fire, on the ground: 286 m down the road, 14 m
	## before the Approach tavern chapter starts.
	hearth : Vocabulary.Vec3
	hearth = {
		x: -6.0,
		y: 0.0,
		z: -286.0,
	}

	## Where the work truck stands, and which way its front faces: parked
	## behind the fire, its nose angled toward the road ahead and its side,
	## with the company's emblem, to the walker coming down it.
	truck_at : Vocabulary.Vec3
	truck_at = {
		x: hearth.x - 4.6,
		y: 0.0,
		z: hearth.z + 0.3,
	}

	truck_facing : Vocabulary.Vec3
	truck_facing = {
		x: 0.5,
		y: 0.0,
		z: -1.0,
	}

	## Whether the camp is drawn for an eye at `eye`: from 160 m up the road,
	## where the fire is a spark in the dusk, until the walker is 12 m past
	## it and it is behind the view for good.
	is_in_view : Vocabulary.Vec3 -> Bool
	is_in_view = |eye| eye.z < hearth.z + 160.0 and eye.z > hearth.z - 12.0

	## How much of the jeep's pace (Walk.pace) it keeps at `walked` metres:
	## all of it on most of the road, but as the camp comes into view it
	## eases off to a quarter, so the camp goes by slowly, and past the fire
	## it pulls away again, as a vehicle does: its speed's square eases up
	## (a smoothstep over the distance), so it leaves the low speed at once,
	## pulls hardest in the middle and settles into its full pace 22 m past
	## the fire, then cruises to the road's end and the turn into the lot.
	## The page reckons the walk's place by the same numbers
	## (game/web/index.html, WALK_SLOW, which scripts/build_web.shale checks).
	pace_share : F32 -> F32
	pace_share = |walked| {
		slowing = slow_low_share + (1.0 - slow_low_share) * (1.0 - Room.smooth((walked - slow_from) / (slow_low - slow_from)))
		low_squared = slow_low_share * slow_low_share
		speeding = (low_squared + (1.0 - low_squared) * Room.smooth((walked - slow_high) / (slow_to - slow_high))).sqrt()
		if (walked < slow_low) slowing else speeding
	}

	## Whether a grass tuft at `place` stands clear of the camp and of the
	## strip between it and the road, so the fire's foot shows from the road.
	is_clear_for_tuft : Vocabulary.Vec3 -> Bool
	is_clear_for_tuft = |place| !is_in_patch(place, camp_patch)

	## Whether a tree at `place` stands clear of the camp, and of the verge
	## up the road from it, through which the walker sees it coming.
	is_clear_for_tree : Vocabulary.Vec3 -> Bool
	is_clear_for_tree = |place| Camp.is_clear_for_tuft(place) and !is_in_patch(place, sight_patch)

	## The company's red and white, the towers' colours.
	company_red : Vocabulary.Rgb
	company_red = {
		r: 0.62,
		g: 0.05,
		b: 0.04,
	}

	company_white : Vocabulary.Rgb
	company_white = {
		r: 0.84,
		g: 0.84,
		b: 0.8,
	}

	## The company's emblem, `across` metres wide, its face toward +z and its
	## middle at the origin: a white disc and on it a red lattice tower, two
	## legs leaning together under two cross braces and a mast above them, a
	## red lamp at the top and two short red waves either side of it.
	emblem_draws : F32 -> List(Vocabulary.Draw)
	emblem_draws = |across| {
		face = 0.03 * across
		leg = |side| Room.piece(
			Cube,
			{
				x: side * 0.055 * across,
				y: -0.04 * across,
				z: face,
			},
			{
				x: 0.06 * across,
				y: 0.6 * across,
				z: 0.01,
			},
			Quat.from_axis_angle(z_axis, side * 0.17),
			Camp.company_red,
		)
		brace = |{ height, width }| Room.block(
			{
				x: 0.0,
				y: height * across,
				z: face,
			},
			{
				x: width * across,
				y: 0.035 * across,
				z: 0.01,
			},
			Camp.company_red,
		)
		wave = |{ side, out }| Room.piece(
			Cube,
			{
				x: side * out * across,
				y: 0.33 * across,
				z: face,
			},
			{
				x: 0.025 * across,
				y: 0.13 * across,
				z: 0.01,
			},
			Quat.from_axis_angle(z_axis, side * 0.35),
			Camp.company_red,
		)
		[
			Room.piece(
				Cylinder,
				{
					x: 0.0,
					y: 0.0,
					z: 0.0,
				},
				{
					x: across,
					y: 0.05 * across,
					z: across,
				},
				Quat.from_axis_angle(x_axis, 1.5707964),
				Camp.company_white,
			),
			leg(1.0),
			leg(-1.0),
			brace({ height: -0.18, width: 0.2 }),
			brace({ height: 0.05, width: 0.12 }),
			Room.block(
				{
					x: 0.0,
					y: 0.31 * across,
					z: face,
				},
				{
					x: 0.025 * across,
					y: 0.16 * across,
					z: 0.01,
				},
				Camp.company_red,
			),
			Room.lamp_glow(
				Cube,
				{
					x: 0.0,
					y: 0.4 * across,
					z: face,
				},
				{
					x: 0.05 * across,
					y: 0.05 * across,
					z: 0.01,
				},
				Quat.identity,
				{
					r: 2.0,
					g: 0.1,
					b: 0.05,
				},
			),
			wave({ side: 1.0, out: 0.14 }),
			wave({ side: -1.0, out: 0.14 }),
			wave({ side: 1.0, out: 0.22 }),
			wave({ side: -1.0, out: 0.22 }),
		]
	}
}

## The slow stretch by the camp: it eases in from `slow_from` to `slow_low`
## metres walked, holds at `slow_low_share` of the pace, and eases out from
## `slow_high` to `slow_to`. The camp is 48 m ahead at its start; the pull
## away starts 2 m past the fire and is done 20 m on, 12 m short of the
## road's end (Walk.roc), so the jeep cruises a little before it slows for
## the lot (Walk.driven).
slow_from : F32
slow_from = 238.0

slow_low : F32
slow_low = 252.0

slow_high : F32
slow_high = 288.0

slow_to : F32
slow_to = 308.0

slow_low_share : F32
slow_low_share = 0.25

## A patch of ground, from `x_from` to `x_to` across the road and from
## `z_from` to `z_to` along it.
Patch : {
	x_from : F32,
	x_to : F32,
	z_from : F32,
	z_to : F32,
}

## The camp and the ground between it and the road, 7 m down the road from
## the fire to 12 m up it; and the verge up the road from it, which the
## walker sees it across, out to 26 m.
camp_patch : Patch
camp_patch = {
	x_from: Camp.hearth.x - 8.0,
	x_to: -1.5,
	z_from: Camp.hearth.z - 7.0,
	z_to: Camp.hearth.z + 12.0,
}

sight_patch : Patch
sight_patch = {
	x_from: Camp.hearth.x - 8.0,
	x_to: -4.0,
	z_from: Camp.hearth.z - 7.0,
	z_to: Camp.hearth.z + 26.0,
}

is_in_patch : Vocabulary.Vec3, Patch -> Bool
is_in_patch = |place, patch| {
	across = place.x > patch.x_from and place.x < patch.x_to
	along = place.z > patch.z_from and place.z < patch.z_to
	across and along
}

x_axis : Vocabulary.Vec3
x_axis = {
	x: 1.0,
	y: 0.0,
	z: 0.0,
}

z_axis : Vocabulary.Vec3
z_axis = {
	x: 0.0,
	y: 0.0,
	z: 1.0,
}

# The walk keeps its full pace up to the slow stretch and from its end on,
# a quarter of it by the camp, and never stops or jumps.
expect {
	places = List.repeat({}, 799).map_with_index(|_, i| 200.0 + 0.2 * i.to_f32())
	steady = places.all(|w| Camp.pace_share(w) >= slow_low_share - 0.0001 and Camp.pace_share(w) <= 1.0001)
	gentle = places.all(|w| (Camp.pace_share(w + 0.2) - Camp.pace_share(w)).abs() < 0.03)
	ends = Camp.pace_share(slow_from) == 1.0 and Camp.pace_share(slow_to) == 1.0 and Camp.pace_share(100.0) == 1.0 and Camp.pace_share(500.0) == 1.0
	steady and gentle and ends and Camp.pace_share(270.0) == slow_low_share
}

# The camp is in view on the way to it and just past it, and never from the
# tavern's lot or the start of the road.
expect Camp.is_in_view({
	x: 0.0,
	y: 1.65,
	z: -240.0,
}) and Camp.is_in_view({
	x: 0.0,
	y: 1.65,
	z: -295.0,
})

expect !Camp.is_in_view({
	x: -5.0,
	y: 1.65,
	z: -358.0,
}) and !Camp.is_in_view({
	x: 0.0,
	y: 1.65,
	z: -100.0,
})

# No tuft grows in the fire or between it and the road; the road's far
# verge and the verge well up the road keep theirs.
expect !Camp.is_clear_for_tuft(Camp.hearth) and !Camp.is_clear_for_tuft({
	x: -2.0,
	y: 0.0,
	z: Camp.hearth.z,
}) and Camp.is_clear_for_tuft({
	x: 3.0,
	y: 0.0,
	z: Camp.hearth.z,
}) and Camp.is_clear_for_tuft({
	x: -8.0,
	y: 0.0,
	z: Camp.hearth.z + 20.0,
})

# A tree up the road from the camp on its side is cleared too, so the fire
# shows from the road; one across the road stays.
expect !Camp.is_clear_for_tree({
	x: -8.0,
	y: 0.0,
	z: Camp.hearth.z + 20.0,
}) and Camp.is_clear_for_tree({
	x: 8.0,
	y: 0.0,
	z: Camp.hearth.z + 20.0,
}) and Camp.is_clear_for_tree({
	x: -8.0,
	y: 0.0,
	z: Camp.hearth.z + 30.0,
})
