import linalg.Vec3
import pf.Vocabulary

## A camera's slow, slight push-in on a point, as a shallow focus would draw
## the eye to it (Gaze.at says on what, and how far).
PushIn := [].{

	## The eye drawn in by `share` on `on`: turned `turn` times `share` of
	## the way toward it, and its field narrowed by a fifth of `share`.
	focused : Vocabulary.Camera, { on : Vocabulary.Vec3, share : F32, turn : F32 } -> Vocabulary.Camera
	focused = |camera, { on, share, turn }|
		if (share <= 0.0) camera
		else {
			ahead = Vec3.sub(camera.target, camera.eye)
			toward = Vec3.normalize(Vec3.sub(on, camera.eye))
			look_along = Vec3.normalize(Vec3.lerp(Vec3.normalize(ahead), toward, turn * share))
			{ ..camera, target: Vec3.add(camera.eye, Vec3.scale(look_along, Vec3.length(ahead))), fov_y: camera.fov_y * (1.0 - 0.2 * share) }
		}
}
