import Assets
import linalg.Quat
import pf.Draw
import pf.Pose
import pf.Vocabulary

## A zebra that walks across the road ahead. Each crossing is tied to the
## walker's distance, not to the clock: every `crossing_every` metres a new
## crossing starts that far ahead, and the zebra reaches the far verge as the
## walker reaches the next one.
Zebra := [].{

	## The zebra, walking its Clip, on its way across.
	node : Assets.Ids, { walked : F32, seconds : F32 } -> Vocabulary.Node
	node = |ids, { walked, seconds }| {
		crossings = walked.div_floor_by(crossing_every)
		progress = (walked - crossings * crossing_every) / crossing_every
		Draw({
			..Draw.default,
			id: 20,
			mesh: ids.zebra,
			pos: { x: -half_crossing + 2.0 * half_crossing * progress, y: 0.0, z: -(crossings + 1.0) * crossing_every - 4.0 },
			rot: Quat.from_yaw(1.5707964),
			scale: { x: model_scale, y: model_scale, z: model_scale },
			pose: Pose.still(ids.zebra_walk.clip, Pose.loop(seconds, ids.zebra_walk.duration)),
		})
	}
}

## Metres of walking between crossings.
crossing_every : F32
crossing_every = 45.0

## The zebra starts this far left of the road's middle and ends as far right.
half_crossing : F32
half_crossing = 24.0

## Quaternius's zebra stands about 7 units tall, so this makes it about 1.5 m.
model_scale : F32
model_scale = 0.22

expect {
	node = Zebra.node(Assets.unloaded, { walked: 0.0, seconds: 0.0 })
	match node {
		Draw(draw) => draw.pos.x == -half_crossing and draw.pos.z == -49.0
		_ => Bool.False
	}
}
