import Switches
import mesh.Mesh
import pf.Image
import pf.Vocabulary

## The one Pack the walk loads, and the ids `loaded` finds in its Manifest.
Assets := [].{

	## The Pack's name. The generated shader helpers take it too.
	pack : Str
	pack = "walk"

	## Every asset the walk draws, by the name `assets/` gives it.
	names : List(Str)
	names = List.join([tree_names, grass_names, ["Zebra", mast_name, tower_name, "sky/afternoon", "sky/dusk", "shader/Ground", "shader/Grass", "shader/Antialias", "shader/Lattice", "shader/Water", "image/smoke", "image/puff"]])

	## The assets the walk loads with the URL's switches: a game shader that
	## nothing draws with is left out, so the browser makes none of its
	## shader modules or pipelines.
	names_for : Switches.Choices -> List(Str)
	names_for = |on| Assets.names.keep_if(
		|name| match name {
			"shader/Ground" => on.ground
			"shader/Grass" => on.grass
			"shader/Antialias" => on.antialias
			"shader/Lattice" => on.towers and on.lattice
			"shader/Water" => on.pond
			"image/smoke" => on.particles and on.interior
			"image/puff" => on.particles and on.interior
			_ => Bool.True
		},
	)

	## The guyed mast and the self-supporting tower, as scripts/tower/make_towers.roc
	## names them. A slot of either is named by this and its material's index.
	mast_name : Str
	mast_name = "RadioMast"

	tower_name : Str
	tower_name = "RadioTower"

	## The ids of the loaded assets. Before `loaded`, every id is 0.
	Ids : {
		## One mesh per conifer shape.
		trees : List(U32),

		## One mesh per grass tuft shape.
		grasses : List(U32),

		zebra : U32,

		## The zebra's walking Clip, and its length in seconds.
		zebra_walk : { clip : U32, duration : F32 },

		## The zebra's Idle Clip: the Roost's zebra stands in it.
		zebra_idle : U32,

		## The two broadcast towers' meshes.
		mast : U32,
		tower : U32,

		## The late-afternoon sky and the dusk sky the walk blends toward.
		afternoon_sky : U32,
		dusk_sky : U32,

		## The Roost's cigarette smoke sprites (scripts/prepare_smoke.py): the
		## thin wisp off a cigarette's tip, and the round puff a smoker breathes
		## out.
		smoke : U32,
		puff : U32,
	}

	unloaded : Ids
	unloaded = { trees: [], grasses: [], zebra: 0, zebra_walk: { clip: 0, duration: 0.0 }, zebra_idle: 0, mast: 0, tower: 0, afternoon_sky: 0, dusk_sky: 0, smoke: 0, puff: 0 }

	ids_from_manifest : Vocabulary.Manifest -> Ids
	ids_from_manifest = |manifest| {
		clip = Mesh.clip(manifest, "Zebra", "Walk")
		{
			trees: tree_names.map(|name| Mesh.resolve(manifest, name)),
			grasses: grass_names.map(|name| Mesh.resolve(manifest, name)),
			zebra: Mesh.resolve(manifest, "Zebra"),
			zebra_walk: { clip, duration: Mesh.clip_duration(manifest, clip) },
			zebra_idle: Mesh.clip(manifest, "Zebra", "Idle"),
			mast: Mesh.resolve(manifest, Assets.mast_name),
			tower: Mesh.resolve(manifest, Assets.tower_name),
			afternoon_sky: Mesh.resolve(manifest, "sky/afternoon"),
			dusk_sky: Mesh.resolve(manifest, "sky/dusk"),
			smoke: Image.resolve(manifest, "image/smoke"),
			puff: Image.resolve(manifest, "image/puff"),
		}
	}
}

tree_names : List(Str)
tree_names = ["Pine_1", "Pine_3", "Pine_5"]

grass_names : List(Str)
grass_names = ["Grass_Common_Tall", "Grass_Wispy_Tall", "Grass_Common_Short"]

expect Assets.names.len() == 18

expect Assets.names_for(Switches.all_on) == Assets.names

expect Assets.names_for(Switches.from_args(["pipelines=min"])).len() == 11

expect Assets.ids_from_manifest([]).trees == [0, 0, 0]
