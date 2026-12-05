extends GutTestLite

## Pruebas unitarias para los 11 props de prado importados desde Blender y su shader de hojas (Spec 169).

const PROP_NAMES: Array[String] = [
	"bush_green",
	"bush_flowers",
	"bush_berries",
	"mushroom_red_cluster",
	"mushroom_forest_cluster",
	"rock_tall_a",
	"rock_tall_b",
	"rock_tall_c",
	"lettuce_head",
	"apple_single",
	"apple_cluster",
]

const LEAFY_PROPS: Array[String] = [
	"bush_green",
	"bush_flowers",
	"bush_berries",
	"lettuce_head",
	"apple_single",
	"apple_cluster",
]


func test_all_11_meadow_prop_glbs_and_scenes_exist_and_load() -> void:
	for pname: String in PROP_NAMES:
		var glb_path: String = "res://assets/models/terrain_meadow_props/%s.glb" % pname
		assert_true(ResourceLoader.exists(glb_path), "Debe existir %s" % glb_path)
		var scene_path: String = "res://src/scenes/props/meadow/%s.tscn" % pname
		assert_true(ResourceLoader.exists(scene_path), "Debe existir %s" % scene_path)
		var ps: PackedScene = ResourceLoader.load(scene_path) as PackedScene
		assert_not_null(ps, "Debe cargar %s" % scene_path)
		var inst: Node = ps.instantiate()
		assert_true(inst is GodotMeadowProp, "%s debe usar GodotMeadowProp" % pname)
		inst.free()


func test_leafy_meadow_props_receive_tree_leaves_shader_material() -> void:
	var expected_shader: Shader = ResourceLoader.load("res://src/shaders/forest/tree_leaves.gdshader") as Shader
	assert_not_null(expected_shader)
	for pname: String in LEAFY_PROPS:
		var ps: PackedScene = ResourceLoader.load("res://src/scenes/props/meadow/%s.tscn" % pname) as PackedScene
		var inst := ps.instantiate() as GodotMeadowProp
		inst.apply_leaf_materials()
		var found_leaf_shader: bool = false
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				if mi.mesh != null:
					for i in range(mi.mesh.get_surface_count()):
						var ov: Material = mi.get_surface_override_material(i)
						if ov is ShaderMaterial and (ov as ShaderMaterial).shader == expected_shader:
							found_leaf_shader = true
			for ch in cur.get_children():
				stack.append(ch)
		assert_true(found_leaf_shader, "%s debe tener tree_leaves.gdshader en su superficie de hojas" % pname)
		inst.free()
