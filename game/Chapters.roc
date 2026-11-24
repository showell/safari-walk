import Walk

## The walk's chapters, which the keys B, Z, K and R jump to and the page's
## chapter key names. Each starts at a place on the walk's line, in metres
## walked (Walk.roc), so its time is those metres over the pace: Begin at 0
## s, Zebra and ducks at 5.6 s, Kangaroo at 13.0 s and Roo's Roost at 70.6
## s. game/web/index.html copies these numbers into its CHAPTER_STARTS, by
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

	## On foot a few metres short of the Roost's doors (Walk.doors_walked),
	## or with `?interior=0` the first sight of the tavern's sign.
	roost : Bool -> F32
	roost = |interior| if (interior) roost_doors else roost_sign
}

roost_doors : F32
roost_doors = 452.0

roost_sign : F32
roost_sign = 150.0

expect (Chapters.roost(Bool.True) - Walk.doors_walked).abs() < 0.01

expect Chapters.begin < Chapters.zebra_and_ducks and Chapters.zebra_and_ducks < Chapters.kangaroo and Chapters.kangaroo < Chapters.roost(Bool.True)
