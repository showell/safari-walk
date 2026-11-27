import pf.Vocabulary

## What the page's URL turns off, to find what a frame's time goes to: each
## word of `Config.args` is one URL parameter (on the web, Rocco passes the
## query as the args). The walk draws without MSAA and smooths its edges
## in a post pass (Antialias); `?msaa=4` draws with 4x MSAA and no post
## pass instead, as rounds 1 to 4 did (WebGPU offers only 1 or 4 samples),
## and `?fxaa=0` leaves the edges rough; `?lattice=0` draws the towers'
## thin members as they are, without the Lattice shader's widening;
## `?zebras=0` leaves out the zebras; `?pond=0` the duck pond and its ducks;
## `?kangaroo=0` the kangaroo; `?campfire=0` the robots' campfire by the road,
## their truck and the fire's light; `?tavern=0` the tavern and its sign (and so
## the interior); `?interior=0` the ride on into the tavern, so the walk
## fades out short of it as it did before the Roost; `?start=300` starts the
## walk 300 metres down the road (0 to 319, or with the interior on to the
## visit's end: main.roc holds it there);
## `?grass=0`, `?shadows=0` and `?bloom=0` leave out the grass, the sun's
## shadows and the bloom; `?towers=0` the three towers; `?ground=0` the
## Ground shader (a plain ground in its place); `?skyblend=0` the blend
## toward the dusk sky; `?particles=0` the dust devil's dust and the Roost's
## smoke (Rocco then
## makes no particle pipeline). `?skinned=0` leaves out the zebras too, since Rocco
## then makes no skinned pipeline. `?pipelines=min` turns off everything
## optional, every switch above but `start`, so the walk makes the fewest
## pipelines it can. A game shader that a switch leaves unused is not
## loaded, so its pipelines and shader modules are never made; Rocco reads
## `shadows`, `bloom`, `skinned`, `coverage`, `particles`, `ui` and
## `pipelines` itself and leaves out its own pipelines for them. The page
## itself reads `?scale=`. Two switches are for probes, not for looking:
## `?slow=10` runs the walk's clock ten times slower, so a probe on a slow
## box reads frames a few centimetres apart, and `?trace=1` logs the walk's
## place and clock each frame (`game: at <walked> <seconds>`). Any other
## word is left alone.
Switches := [].{

	Choices : {
		samples : Vocabulary.Msaa,
		antialias : Bool,
		lattice : Bool,
		zebras : Bool,
		pond : Bool,
		kangaroo : Bool,
		campfire : Bool,
		tavern : Bool,
		interior : Bool,
		start : F32,
		grass : Bool,
		shadows : Bool,
		bloom : Bool,
		towers : Bool,
		ground : Bool,
		skyblend : Bool,
		particles : Bool,
		slow : F32,
		trace : Bool,
	}

	## Everything on: no MSAA, and the post pass.
	all_on : Choices
	all_on = { samples: Off, antialias: Bool.True, lattice: Bool.True, zebras: Bool.True, pond: Bool.True, kangaroo: Bool.True, campfire: Bool.True, tavern: Bool.True, interior: Bool.True, start: 0.0, grass: Bool.True, shadows: Bool.True, bloom: Bool.True, towers: Bool.True, ground: Bool.True, skyblend: Bool.True, particles: Bool.True, slow: 1.0, trace: Bool.False }

	from_args : List(Str) -> Choices
	from_args = |args| {
		least = args.contains("pipelines=min")
		on = |word| !least and !args.contains(word)
		{
			samples: if (args.contains("msaa=4")) X4 else Off,
			antialias: !args.contains("msaa=4") and on("fxaa=0"),
			lattice: on("lattice=0"),
			zebras: on("zebras=0") and !args.contains("skinned=0"),
			pond: on("pond=0"),
			kangaroo: on("kangaroo=0"),
			campfire: on("campfire=0"),
			tavern: on("tavern=0"),
			interior: on("tavern=0") and on("interior=0"),
			start: number(args, "start", 0.0, 0.0),
			slow: number(args, "slow", 1.0, 1.0),
			trace: args.contains("trace=1"),
			grass: on("grass=0"),
			shadows: on("shadows=0"),
			bloom: on("bloom=0"),
			towers: on("towers=0"),
			ground: on("ground=0"),
			skyblend: on("skyblend=0"),
			particles: on("particles=0"),
		}
	}
}

## The number `name=` gives, at least `least`, else `default`.
number : List(Str), Str, F32, F32 -> F32
number = |args, name, default, least| args.fold(
	default,
	|got, word| match word.split_on("=") {
		[key, text] if key == name => match F32.from_str(text) {
			Ok(value) => if (value >= least) value else got
			Err(_) => got
		}
		_ => got
	},
)

expect Switches.from_args([]) == Switches.all_on

expect Switches.from_args(["slow=10", "trace=1"]) == { ..Switches.all_on, slow: 10.0, trace: Bool.True } and Switches.from_args(["slow=0.5"]).slow == 1.0

expect Switches.from_args(["grass=0", "scale=0.5"]) == { ..Switches.all_on, grass: Bool.False }

expect Switches.from_args(["msaa=4"]) == { ..Switches.all_on, samples: X4, antialias: Bool.False }

expect Switches.from_args(["start=300"]).start == 300.0 and Switches.from_args(["start=x"]).start == 0.0

expect Switches.from_args(["skinned=0"]) == { ..Switches.all_on, zebras: Bool.False }

expect Switches.from_args(["interior=0"]) == { ..Switches.all_on, interior: Bool.False }

expect Switches.from_args(["campfire=0"]) == { ..Switches.all_on, campfire: Bool.False }

expect Switches.from_args(["tavern=0"]).interior == Bool.False

expect Switches.from_args(["pipelines=min", "start=100"]) == { samples: Off, antialias: Bool.False, lattice: Bool.False, zebras: Bool.False, pond: Bool.False, kangaroo: Bool.False, campfire: Bool.False, tavern: Bool.False, interior: Bool.False, start: 100.0, grass: Bool.False, shadows: Bool.False, bloom: Bool.False, towers: Bool.False, ground: Bool.False, skyblend: Bool.False, particles: Bool.False, slow: 1.0, trace: Bool.False }
