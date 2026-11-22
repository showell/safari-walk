import Assets
import Daylight
import Walk
import linalg.Quat
import pf.Draw
import pf.Pose
import pf.Vocabulary

## Two zebras that walk across the road ahead, from left to right, each at
## a steady walk all the way. Each is timed by the walk down the road: the
## first reaches the road's middle when the walker is 44 metres down the
## road, 18 metres from it, and the second at sunset, far down the road. Before and after,
## each is out on the plain, where the haze hides it.
Zebra := [].{

	## Both zebras, walking their Clip, darkening as the sun drops.
	nodes : Assets.Ids, { walked : F32, seconds : F32, moment : Daylight.Moment } -> List(Vocabulary.Node)
	nodes = |ids, { walked, seconds, moment }| crossings.map_with_index(
		|crossing, i| {
			Draw({
				..Draw.default,
				id: 20 + i,
				mesh: ids.zebra,
				pos: { x: zebra_speed * (Walk.seconds_in(walked) - Walk.seconds_in(crossing.middle_walked)), y: 0.0, z: crossing.z },
				rot: Quat.from_yaw(1.5707964),
				scale: { x: model_scale, y: model_scale, z: model_scale },
				tint: Daylight.dusk_tint(moment),
				pose: Pose.still(ids.zebra_walk.clip, Pose.loop(seconds + crossing.middle_walked, ids.zebra_walk.duration)),
			})
		},
	)
}

## Where each zebra crosses, and how far the walker has walked when it is
## on the road's middle (so a change of pace leaves it where it was).
crossings : List({ z : F32, middle_walked : F32 })
crossings = [{ z: -62.0, middle_walked: 44.0 }, { z: -210.0, middle_walked: 184.0 }]

## A zebra's walking pace in metres a second, which suits its Walk clip.
zebra_speed : F32
zebra_speed = 1.3

## Quaternius's zebra stands about 7 units tall, so this makes it about 1.5 m.
model_scale : F32
model_scale = 0.22

expect {
	nodes = Zebra.nodes(Assets.unloaded, { walked: 44.0, seconds: 0.0, moment: Daylight.moment_at(0.0) })
	match nodes.first() {
		Ok(Draw(draw)) => draw.pos.x == 0.0 and draw.pos.z == -62.0
		_ => Bool.False
	}
}

# At the start, the first zebra is already in view, to the left of the road.
expect {
	match Zebra.nodes(Assets.unloaded, { walked: 0.0, seconds: 0.0, moment: Daylight.moment_at(0.0) }).first() {
		Ok(Draw(draw)) => draw.pos.x < -10.0 and draw.pos.x > -20.0
		_ => Bool.False
	}
}
