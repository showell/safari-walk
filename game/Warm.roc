import Assets
import Roadside
import Switches
import linalg.Quat
import pf.Draw
import pf.Pose
import pf.Vocabulary

## While the page holds the walk at its start behind the loading screen, and
## for the walk's first quarter second in any case, one of everything the
## walk draws, close in front of the eye: the zebra twice (near and far, so
## both shadow maps take its skinned shadow), each conifer and grass shape,
## and both towers. The walk's own fade from black has barely begun then. A browser or GPU driver that finishes a
## pipeline the first time something draws with it does that here, not the
## moment the first zebra comes near mid-walk. What the URL's switches leave
## out of the walk (`on`) it leaves out too, so it makes no pipeline the walk
## would not.
Warm := [].{

	## Whether the walk is warming up: held behind the loading screen, or in
	## its first quarter second.
	warming : F32, Bool -> Bool
	warming = |seconds, held| held or seconds < warm_seconds

	nodes : Assets.Ids, { seconds : F32, held : Bool, eye : Vocabulary.Vec3, on : Switches.Choices } -> List(Vocabulary.Node)
	nodes = |ids, { seconds, held, eye, on }|
		if (!Warm.warming(seconds, held)) []
		else {
			at = |side, ahead| { x: eye.x + side, y: 0.0, z: eye.z - ahead }
			zebras = (if (on.zebras) [6.0, 40.0] else []).map_with_index(
				|ahead, i| Draw({
					..Draw.default,
					id: 30 + i,
					mesh: ids.zebra,
					pos: at(1.5, ahead),
					rot: Quat.from_yaw(1.5707964),
					scale: { x: 0.22, y: 0.22, z: 0.22 },
					pose: Pose.still(ids.zebra_walk.clip, 0.0),
				}),
			)
			trees = ids.trees.map_with_index(
				|mesh, i| Draw({ ..Draw.default, id: 33 + i, mesh, pos: at(-3.0 + 3.0 * i.to_f32(), 12.0) }),
			)
			tufts = (if (on.grass) ids.grasses else []).map_with_index(
				|mesh, i| Draw({ ..Draw.default, id: 36 + i, mesh, pos: at(-1.0 + i.to_f32(), 4.0), casts_shadow: Bool.False, material: Roadside.grass_material }),
			)
			towers = (if (on.towers) [ids.mast, ids.tower] else []).map_with_index(
				|mesh, i| Draw({ ..Draw.default, id: 39 + i, mesh, pos: at(-8.0 + 16.0 * i.to_f32(), 30.0), casts_shadow: Bool.False, material: if (on.lattice) Roadside.tower_material else Draw.default.material }),
			)
			List.join([zebras, trees, tufts, towers])
		}
}

## How long the warm-up lasts without the page's hold, in seconds of the
## walk's clock.
warm_seconds : F32
warm_seconds = 0.25

expect Warm.nodes(Assets.unloaded, { seconds: 1.0, held: Bool.False, eye: { x: 0.0, y: 1.65, z: 0.0 }, on: Switches.all_on }).is_empty()

expect Warm.nodes(Assets.unloaded, { seconds: 0.0, held: Bool.False, eye: { x: 0.0, y: 1.65, z: 0.0 }, on: Switches.all_on }).len() == 4

expect Warm.nodes(Assets.unloaded, { seconds: 9.0, held: Bool.True, eye: { x: 0.0, y: 1.65, z: 0.0 }, on: Switches.all_on }).len() == 4

expect Warm.nodes(Assets.unloaded, { seconds: 9.0, held: Bool.True, eye: { x: 0.0, y: 1.65, z: 0.0 }, on: Switches.from_args(["pipelines=min"]) }).is_empty()
