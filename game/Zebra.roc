import Assets
import Daylight
import Walk
import linalg.Quat
import pf.Draw
import pf.Pose
import pf.Vocabulary

## Two zebras that walk across the road ahead, from left to right, each at
## a steady walk all the way. Each is timed by the walk down the road: the
## first reaches the road's middle 11 seconds in, about 18 metres ahead of
## the walker, and the second at sunset, far down the road. Before and after,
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
				pos: { x: zebra_speed * (Walk.seconds_in(walked) - crossing.middle_at), y: 0.0, z: crossing.z },
				rot: Quat.from_yaw(1.5707964),
				scale: { x: model_scale, y: model_scale, z: model_scale },
				tint: Daylight.dusk_tint(moment),
				pose: Pose.still(ids.zebra_walk.clip, Pose.loop(seconds + crossing.middle_at, ids.zebra_walk.duration)),
			})
		},
	)
}

## Where each zebra crosses, and the second of the walk when it is on the
## road's middle.
crossings : List({ z : F32, middle_at : F32 })
crossings = [{ z: -62.0, middle_at: 11.0 }, { z: -274.0, middle_at: 62.0 }]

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
