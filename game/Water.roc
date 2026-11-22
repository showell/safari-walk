import pf.Shader

Water := [].{

	## The shader asset key within the supplied Pack.
	asset : Str -> Shader.Asset
	asset = |pack| { pack, asset: "shader/Water" }

	## Numeric Scene values. Start from scene_default for declared defaults.
	SceneParameters : { clock : F32, pond : Shader.Vec3, duck_a : Shader.Vec3, duck_b : Shader.Vec3, duck_c : Shader.Vec3, duck_d : Shader.Vec3 }

	## Declared numeric defaults for Scene scope.
	scene_default : SceneParameters
	scene_default = { clock: 0.0, pond: { x: 0.0, y: 0.0, z: 0.0 }, duck_a: { x: 0.0, y: 0.0, z: 0.0 }, duck_b: { x: 0.0, y: 0.0, z: 0.0 }, duck_c: { x: 0.0, y: 0.0, z: 0.0 }, duck_d: { x: 0.0, y: 0.0, z: 0.0 } }

	## Assign numeric values only to Scene scope.
	scene : Str, SceneParameters -> Shader.Values
	scene = |pack, values| { shader: asset(pack), scope: Scene, parameters: [{ name: "clock", value: Scalar(values.clock) }, { name: "pond", value: Vector3(values.pond) }, { name: "duck_a", value: Vector3(values.duck_a) }, { name: "duck_b", value: Vector3(values.duck_b) }, { name: "duck_c", value: Vector3(values.duck_c) }, { name: "duck_d", value: Vector3(values.duck_d) }], textures: [] }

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
