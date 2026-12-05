extends GutTestLite

## Pruebas para validar las 3 variantes de álamos (gnarled_tree A/B/C, Spec 160).

const ALAMO_SCENES: Array[String] = [
	"res://src/scenes/props/gnarled_tree.tscn",
	"res://src/scenes/props/gnarled_tree_b.tscn",
	"res://src/scenes/props/gnarled_tree_c.tscn",
]


func test_all_alamo_variants_have_solid_canopy_uvs_and_shader_material() -> void:
	for scene_path in ALAMO_SCENES:
		var scene := load(scene_path) as PackedScene
		assert_not_null(scene, "Debe cargar %s" % scene_path)
		var tree_node := scene.instantiate() as Node3D
		assert_not_null(tree_node, "Debe instanciarse %s" % scene_path)
		tree_node._ready()

		var model := tree_node.get_node_or_null("Model") as Node3D
		assert_not_null(model, "%s debe tener nodo Model" % scene_path)

		var trunk_mesh: MeshInstance3D = null
		var leaves_mesh: MeshInstance3D = null
		for child in model.get_children():
			if child is MeshInstance3D:
				if child.name.begins_with("trunk") and trunk_mesh == null:
					trunk_mesh = child as MeshInstance3D
				elif child.name.begins_with("leaves") and leaves_mesh == null:
					leaves_mesh = child as MeshInstance3D

		assert_not_null(trunk_mesh, "%s debe tener mesh con prefijo 'trunk'" % scene_path)
		assert_not_null(leaves_mesh, "%s debe tener mesh con prefijo 'leaves'" % scene_path)

		if leaves_mesh != null:
			var mat := leaves_mesh.get_surface_override_material(0) as ShaderMaterial
			assert_not_null(mat, "%s debe tener ShaderMaterial aplicado" % scene_path)
			if mat != null and mat.shader != null:
				assert_true(mat.shader.resource_path.ends_with("tree_leaves.gdshader"), "%s debe usar tree_leaves.gdshader" % scene_path)
			var mesh_res := leaves_mesh.mesh
			assert_not_null(mesh_res)
			if mesh_res != null and mesh_res.get_surface_count() > 0:
				var arrays := mesh_res.surface_get_arrays(0)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				assert_true(verts.size() > 0, "%s debe tener vértices en leaves" % scene_path)
				assert_eq(uvs.size(), verts.size(), "%s debe tener UVs completos en leaves" % scene_path)

		tree_node.free()
