import pf.Vocabulary

## What the page's URL turns off, to find what a frame's time goes to: each
## word of `Config.args` is one URL parameter (on the web, Rocco passes the
## query as the args). `?msaa=1` draws without MSAA and `?msaa=2` with 2x;
## `?grass=0`, `?shadows=0` and `?bloom=0` leave out the grass, the sun's
## shadows and the bloom. The page itself reads `?scale=`. Any other word is
## left alone.
Switches := [].{

	Choices : {
		samples : Vocabulary.Msaa,
		grass : Bool,
		shadows : Bool,
		bloom : Bool,
	}

	## Everything on, at 4x MSAA.
	all_on : Choices
	all_on = { samples: X4, grass: Bool.True, shadows: Bool.True, bloom: Bool.True }

	from_args : List(Str) -> Choices
	from_args = |args| {
		samples: if (args.contains("msaa=1")) Off else if (args.contains("msaa=2")) X2 else X4,
		grass: !args.contains("grass=0"),
		shadows: !args.contains("shadows=0"),
		bloom: !args.contains("bloom=0"),
	}
}

expect Switches.from_args([]) == Switches.all_on

expect Switches.from_args(["grass=0", "msaa=1", "scale=0.5"]) == { ..Switches.all_on, samples: Off, grass: Bool.False }
