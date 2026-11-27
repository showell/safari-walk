import Room
import pf.Vocabulary

## Where the back room's boxing ring stands, and its corners' colours: the
## measures the ring is built to (BackRoom.roc), the bout is fought inside
## (BoxingKangaroos.roc), and the bookie's slate is chalked in.
Ring := [].{

	## The middle of the ring's canvas.
	middle : Vocabulary.Vec3
	middle = Room.at(24.0, Ring.canvas_top, -17.2)

	## The canvas's height over the ground.
	canvas_top : F32
	canvas_top = Room.floor + 0.64

	## Half the spacing of the ring's posts, from the middle along either side.
	post_half : F32
	post_half = 2.6

	## The red corner's colour and the blue's, on the posts' pads, the
	## boxers' gloves and trunks, and the slate.
	red_corner : Vocabulary.Rgb
	red_corner = {
		r: 0.55,
		g: 0.04,
		b: 0.04,
	}

	blue_corner : Vocabulary.Rgb
	blue_corner = {
		r: 0.05,
		g: 0.1,
		b: 0.5,
	}
}
