import Walk

## The walk's chapters, which the keys B, Z, K, A and R jump to and the
## page's chapter key names. Each starts at a place on the walk's line, in
## metres walked (Walk.roc), so its time is those metres over the pace:
## Begin at 0 s, Zebra and ducks at 5.6 s, Kangaroo at 13.0 s, Approach
## tavern at 66.1 s and Roo's Roost at 70.6 s. game/web/index.html copies these numbers into its CHAPTER_STARTS, by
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

	## Out of the jeep on the forecourt, looking up at the tavern and its neon
	## sign, about nine and a half seconds before the walker passes through
	## the doors; with `?interior=0`, as R, the first sight of the sign.
	approach : Bool -> F32
	approach = |interior| if (interior) approach_tavern else roost_sign

	## On foot a few metres short of the Roost's doors (Walk.doors_walked),
	## or with `?interior=0` the first sight of the tavern's sign.
	roost : Bool -> F32
	roost = |interior| if (interior) roost_doors else roost_sign
}

approach_tavern : F32
approach_tavern = 423.0

roost_doors : F32
roost_doors = 452.0

roost_sign : F32
roost_sign = 150.0

expect (Chapters.roost(Bool.True) - Walk.doors_walked).abs() < 0.01

expect Chapters.begin < Chapters.zebra_and_ducks and Chapters.zebra_and_ducks < Chapters.kangaroo and Chapters.kangaroo < Chapters.approach(Bool.True) and Chapters.approach(Bool.True) < Chapters.roost(Bool.True)

# Approach tavern starts no more than ten seconds before the doorway.
expect {
	before = (Walk.through_doors - Chapters.approach(Bool.True)) / Walk.pace
	before > 8.0 and before <= 10.0
}
