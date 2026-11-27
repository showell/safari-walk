import linalg.Vec3
import pf.Vocabulary

## A camera's slow, slight push-in on a point, as a shallow focus would draw
## the eye to it (MenacingRobot.focus times the Roost's).
PushIn := [].{

	## The eye drawn in by `share` on `on`: turned part way toward it and its
	## field narrowed a fifth.
	focused : Vocabulary.Camera, { share : F32, on : Vocabulary.Vec3 } -> Vocabulary.Camera
	focused = |camera, { share, on }|
		if (share <= 0.0) camera
		else {
			ahead = Vec3.sub(camera.target, camera.eye)
			toward = Vec3.normalize(Vec3.sub(on, camera.eye))
			look_along = Vec3.normalize(Vec3.lerp(Vec3.normalize(ahead), toward, 0.6 * share))
			{ ..camera, target: Vec3.add(camera.eye, Vec3.scale(look_along, Vec3.length(ahead))), fov_y: camera.fov_y * (1.0 - 0.2 * share) }
		}
}
