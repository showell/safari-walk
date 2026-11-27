import Camp
import Walk

## The walk's chapters, which the keys B, Z, K, D, W, A, R, O and P jump to and
## the page's chapter key names. Each starts at a place on the walk's line, in
## metres walked (Walk.roc), so its time is those metres over the pace and
## the tempo, 7.68 m a second, but for the slow stretch by the campfire
## (Camp.pace_share), which adds about 20 s: Begin at 0 s, Zebra and ducks
## at 4.7 s, Kangaroo at 10.8 s, Dust devil at 17.6 s, Worker Campfire at
## 31.3 s, Approach tavern at 56.8 s, Roo's Roost at 69.9 s, Order drink at
## 93.1 s and Prize fight at 102.9 s. game/web/index.html copies these numbers into its CHAPTER_STARTS, by
## the same names, to mark the chapter the walk is in, and
## scripts/build_web.shale stops when the copy differs.
Chapters := [].{

	## The start of the ride, fading in from black.
	begin : F32
	begin = 0.0

	## The first zebra crossing the road in front of the duck pond, then the
	## pond and its ducks close on the right.
	zebra_and_ducks : F32
	zebra_and_ducks = 36.0

	## The kangaroo bounding toward the road, its sit and its look.
	kangaroo : F32
	kangaroo = 83.0

	## The dust devil rising out on the right as the kangaroo bounds off,
	## then crossing the road just ahead against the setting sun.
	dust_devil : F32
	dust_devil = 135.0

	## Worker Campfire: the robots' campfire coming up on the left verge,
	## 46 m ahead, the radio crew round it and their truck behind, then
	## passing it.
	campfire : F32
	campfire = 240.0

	## In the jeep near the road's end, the tavern and its signs ahead: the
	## drive on, the turn into the lot and the parking, then the cut to the
	## porch, about 14 seconds before the walker passes through the doors;
	## with `?interior=0`, as R, the first sight of the sign.
	approach : Bool -> F32
	approach = |interior| if (interior) approach_tavern else roost_sign

	## On foot on the porch, just short of the Roost's doors, at the cut
	## (Walk.doors_walked), or with `?interior=0` the first sight of the
	## tavern's sign.
	roost : Bool -> F32
	roost = |interior| if (interior) roost_doors else roost_sign

	## Coming round to the bar, a moment before the walker's eyes meet the
	## barkoo's and she turns to pour (Walk.eye_contact), so the order plays from the
	## top; with `?interior=0`, as R, the first sight of the tavern's sign.
	order : Bool -> F32
	order = |interior| if (interior) order_drink else roost_sign

	## At the bar, the beer drunk, a moment before the walker leaves it for
	## the back room: across the floor, through the red curtain, to the ring
	## and its bout; with `?interior=0`, as R, the first sight of the sign.
	back_room : Bool -> F32
	back_room = |interior| if (interior) prize_fight else roost_sign
}

approach_tavern : F32
approach_tavern = 300.0

roost_doors : F32
roost_doors = 400.0

roost_sign : F32
roost_sign = 150.0

order_drink : F32
order_drink = 578.0

prize_fight : F32
prize_fight = 653.0

expect (Chapters.roost(Bool.True) - Walk.doors_walked).abs() < 0.01

expect Chapters.begin < Chapters.zebra_and_ducks and Chapters.zebra_and_ducks < Chapters.kangaroo and Chapters.kangaroo < Chapters.dust_devil and Chapters.dust_devil < Chapters.campfire and Chapters.campfire < Chapters.approach(Bool.True) and Chapters.approach(Bool.True) < Chapters.roost(Bool.True) and Chapters.roost(Bool.True) < Chapters.order(Bool.True) and Chapters.order(Bool.True) < Chapters.back_room(Bool.True) and Chapters.back_room(Bool.True) < Walk.ride_end(Bool.True)

# Campfire starts with the camp in view ahead, 30 to 60 m off.
expect {
	eye = Walk.camera(Chapters.campfire, Bool.True).eye
	ahead = eye.z - Camp.hearth.z
	Camp.is_in_view(eye) and ahead > 30.0 and ahead < 60.0
}

# By the camp, a second of the walk goes a quarter as far as on the road.
expect (Walk.walked_after(270.0, 1.0, Bool.True) - 270.0 - Walk.pace / 4.0).abs() < 0.001

# Prize fight starts a moment before the walker leaves the bar.
expect {
	since = Walk.since_cut(Chapters.back_room(Bool.True))
	since < Walk.leaves_bar and since > Walk.leaves_bar - 0.5
}

# Approach tavern starts on the road, short of its end, and reaches the
# doorway in under 16 real seconds, at the pace the walk keeps there (the
# end of the pull away from the camp, then the jeep's own).
expect {
	from = Chapters.approach(Bool.True)
	steps = List.repeat({}, 400).map_with_index(|_, i| from + (Walk.through_doors - from) * (i.to_f32() + 0.5) / 400.0)
	metres = (Walk.through_doors - from) / 400.0
	before = steps.fold(0.0, |sum, w| sum + metres / (Walk.pace * Camp.pace_share(w) * Walk.tempo))
	from < Walk.road_length and before > 15.0 and before <= 16.0
}

# The jeep pulls away from the camp and is back to its full pace 12 m short
# of the road's end, so it cruises a moment before it slows for the lot.
expect Camp.pace_share(Walk.road_length - 12.0) == 1.0 and Camp.pace_share(Walk.road_length) == 1.0 and Camp.pace_share(Walk.road_length - 22.0) < 0.95
