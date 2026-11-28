# A dust devil in Rocco: one module, start to finish

Steve has used Claude to build a small app with [Rocco](https://github.com/Pixelsprout/rocco-engine), Braeden's 3D engine for Roc: [Safari Walk](https://roc.lynrummy.com/safari-walk/), a walk down a savanna road at sunset that ends in a tavern with a boxing ring in the back. He is happy to report that the package provides lots of functionality with almost no pitfalls. Steve mostly directs Claude to build out things and wears the "movie director" hat more than the "quality assurance" hat. This code shows a typical module that exploits a key feature of Rocco, the Emitter paradigm.

The module is [`game/DustDevil.roc`](../game/DustDevil.roc). As the walk goes on, a whirl of dust rises on the verge, wanders across the road in the low sun, flinging bits of grass round in it, and falls apart behind you.

## The Emitter paradigm in one paragraph

A Rocco app never moves a particle. Each frame, its `view` returns a `Scene`, a tree of Nodes, and since Rocco v0.17 an `Emitter(emitter)` is one of the Node kinds, beside a Draw or a Light. An `Emitter` is a plain Roc record describing a particle source: where it is, how many particles a second it emits, how long they live, how they grow, change colour, drift and spin. The host simulates every particle on its own; the app only says what the sources look like *now*. If a source's settings change from one frame to the next, the particles already in the air follow the new settings, and when a source disappears from the tree its particles drain away with their last settings. An Emitter at the root of the tree has its place in the world, as the walk's all do; one under a Group moves with the Group, and its particles stay in the world behind it, as a trail. So a whole dust devil is a pure function from "where are we on the walk" to a short list of records.

## Two halves, and the seam between them

The module splits cleanly in two, and the seam between our game and Rocco runs between the halves.

**Ours.** `state` works out the devil from the walk: where its foot is, how fast it travels, how strong it is, the colour the sun and the haze give its dust, and the clock its particles run on. It's plain game code that uses only Rocco's vector and colour types:

```roc
State : {
	foot : Vocabulary.Vec3,
	travel : Vocabulary.Vec3,
	strength : F32,
	lit : Vocabulary.Rgb,
	clock : F32,
}

state : Watcher -> [Up(State), Down]
```

`Down` covers the time before the devil rises and after it falls apart.

**What crosses to Rocco.** Three small builders, `column`, `skirt` and `flecks`, each turn that state into one Rocco `Emitter`. They're the only code in the module that builds Emitters, and the whole module's output is just:

```roc
emitters : Watcher -> List(Vocabulary.Emitter)
emitters = |watcher| match state(watcher) {
	Up(devil) => [
		column(devil),
		skirt(devil),
		flecks(devil),
	]
	Down => []
}
```

`main.roc` puts each of them in the Scene as a root Node, `Emitter(source)`.

## One builder, whole

Here is the column, the main body of the devil ([lines 239–261](../game/DustDevil.roc#L239-L261)):

```roc
## The column: dust rising from a disc round the foot, carried along with
## the devil, spinning, lifting and flaring into a funnel as it climbs, all
## the more the stronger the devil is.
column : DustDevil.State -> Vocabulary.Emitter
column = |{ foot, travel, strength, lit, clock }| {
	..Emitter.default,
	id: column_id,
	seed: 41,
	pos: { ..foot, y: 0.15 },
	rate: 190.0 * strength,
	lifetime: 3.0,
	start_size: 0.4,
	end_size: 1.6,
	start_colour: tint(lit, { shade: 1.0, alpha: 0.38 }),
	end_colour: tint(lit, { shade: 0.8, alpha: 0.0 }),
	velocity: { ..travel, y: 2.2 * strength + 0.4 },
	velocity_spread: spread({ across: 0.2, up: 0.6 }),
	acceleration: upward(0.5 * strength),
	spawn_radius: 0.45,
	swirl: 1.0 + 3.5 * strength,
	outward: 0.25 + 0.55 * strength,
	time_scale: clock,
}
```

How to read it:

- **`..Emitter.default`** is Roc's record update: start from Rocco's defaults and set only what this source needs. Every field Rocco has, and you skip, keeps a sensible value.
- **The literal numbers are the look:** a 3-second life, particles growing from 0.4 to 1.6 metres, fading to clear.
- **The State's values are the motion.** As `strength` rises and falls, the column emits more dust, spins faster (`swirl`), lifts harder (`acceleration`) and flares wider (`outward`). `travel` carries every particle along with the devil, so the dust stays round it as it wanders.
- **`time_scale: clock`** is how the game's pause reaches Rocco's simulation. At 0 the whole whirl hangs still in the air, mid-spin.
- **`id` and `seed`** let Rocco recognize the same source from frame to frame, and keep its random sequence steady while it lives.

`tint`, `spread` and `upward` are three one-line helpers of ours, so each colour and vector reads in one line.

## What made this pleasant

- **The engine's contract is one record type, documented where it's declared.** `Vocabulary.Emitter`'s doc comment says what every field means, its units and its clamps. That's everything this module needed to know.
- **The pure-function style suits particles.** There's no particle state in the game at all, so there's nothing to keep in sync, save or reset. A pause is one field.
- **Testing is ordinary Roc.** When we split the module into its two halves, we checked it by comparing the new `emitters` with the old at 3,400 moments along the walk, value for value with `==`, in a plain `expect`. No renderer was needed.

One honest note: five of the fields used here (`acceleration`, `spawn_radius`, `swirl`, `outward` and `time_scale`) began on Steve's fork of Rocco, [showell/rocco-engine](https://github.com/showell/rocco-engine), for outdoor effects like this one, and Braeden took them into Rocco v0.17, whose particles example now has a dust devil of its own. Steve likes to hold his own forks of projects sometimes while sending work upstream. That workflow works for him because of agent assistance; it may not work for you.

*This writeup and the code were written by Claude, an AI coding agent, under Steve Howell's direction.*
