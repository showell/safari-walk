import pf.Shader

Lattice := [].{

	## The shader asset key within the supplied Pack.
	asset : Str -> Shader.Asset
	asset = |pack| { pack, asset: "shader/Lattice" }

	## Numeric Scene values. Start from scene_default for declared defaults.
	SceneParameters : { eye : Shader.Vec3, pixel_angle : F32 }

	## Declared numeric defaults for Scene scope.
	scene_default : SceneParameters
	scene_default = { eye: { x: 0.0, y: 0.0, z: 0.0 }, pixel_angle: 0.00182 }

	## Assign numeric values only to Scene scope.
	scene : Str, SceneParameters -> Shader.Values
	scene = |pack, values| { shader: asset(pack), scope: Scene, parameters: [{ name: "eye", value: Vector3(values.eye) }, { name: "pixel_angle", value: Scalar(values.pixel_angle) }], textures: [] }

	## Numeric Material values. Start from material_default for declared defaults.
	MaterialParameters : {}

	## Declared numeric defaults for Material scope.
	material_default : MaterialParameters
	material_default = {}

	## Assign numeric values only to Material scope.
	material : Str, MaterialParameters -> Shader.Values
	material = |pack, _values| { shader: asset(pack), scope: Material, parameters: [], textures: [] }

	## Numeric Draw values. Start from draw_default for declared defaults.
	DrawParameters : {}

	## Declared numeric defaults for Draw scope.
	draw_default : DrawParameters
	draw_default = {}

	## Assign numeric values only to Draw scope.
	draw : Str, DrawParameters -> Shader.Values
	draw = |pack, _values| { shader: asset(pack), scope: Draw, parameters: [], textures: [] }
}
