import pf.Vocabulary

## What the page's URL turns off, to find what a frame's time goes to: each
## word of `Config.args` is one URL parameter (on the web, Rocco passes the
## query as the args). The walk draws without MSAA and smooths its edges
## in a post pass (Antialias); `?msaa=4` draws with 4x MSAA and no post
## pass instead, as rounds 1 to 4 did (WebGPU offers only 1 or 4 samples),
## and `?fxaa=0` leaves the edges rough; `?lattice=0` draws the towers'
## thin members as they are, without the Lattice shader's widening;
## `?zebras=0` leaves out the zebras; `?pond=0` the duck pond and its ducks;
## `?kangaroo=0` the kangaroo; `?tavern=0` the tavern and its sign;
## `?start=300` starts the walk 300 metres down the road (0 to 319);
## `?grass=0`, `?shadows=0` and `?bloom=0` leave out the grass, the sun's
## shadows and the bloom. The page itself reads `?scale=`. Any other word is
## left alone.
Switches := [].{

	Choices : {
		samples : Vocabulary.Msaa,
		antialias : Bool,
		lattice : Bool,
		zebras : Bool,
		pond : Bool,
		kangaroo : Bool,
		tavern : Bool,
		start : F32,
		grass : Bool,
		shadows : Bool,
		bloom : Bool,
	}

	## Everything on: no MSAA, and the post pass.
	all_on : Choices
	all_on = { samples: Off, antialias: Bool.True, lattice: Bool.True, zebras: Bool.True, pond: Bool.True, kangaroo: Bool.True, tavern: Bool.True, start: 0.0, grass: Bool.True, shadows: Bool.True, bloom: Bool.True }

	from_args : List(Str) -> Choices
	from_args = |args| {
		samples: if (args.contains("msaa=4")) X4 else Off,
		antialias: !args.contains("msaa=4") and !args.contains("fxaa=0"),
		lattice: !args.contains("lattice=0"),
		zebras: !args.contains("zebras=0"),
		pond: !args.contains("pond=0"),
		kangaroo: !args.contains("kangaroo=0"),
		tavern: !args.contains("tavern=0"),
		start: args.fold(
			0.0,
			|start, word| match word.split_on("=") {
				["start", text] => match F32.from_str(text) {
					Ok(metres) => if (metres >= 0.0 and metres < 319.0) metres else start
					Err(_) => start
				}
				_ => start
			},
		),
		grass: !args.contains("grass=0"),
		shadows: !args.contains("shadows=0"),
		bloom: !args.contains("bloom=0"),
	}
}

expect Switches.from_args([]) == Switches.all_on

expect Switches.from_args(["grass=0", "scale=0.5"]) == { ..Switches.all_on, grass: Bool.False }

expect Switches.from_args(["msaa=4"]) == { ..Switches.all_on, samples: X4, antialias: Bool.False }

expect Switches.from_args(["start=300"]).start == 300.0 and Switches.from_args(["start=x"]).start == 0.0
