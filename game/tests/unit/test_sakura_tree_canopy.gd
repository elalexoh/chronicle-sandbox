extends GutTestLite

## Pruebas para validar la estructura y materiales del árbol Sakura (Spec 158).


func test_sakura_tree_has_trunk_and_leaves_with_uvs_and_shader_material() -> void:
	var scene := load("res://src/scenes/props/sakura_tree.tscn") as PackedScene
	assert_not_null(scene, "sakura_tree.tscn debe cargar correctamente")

	var tree_node := scene.instantiate() as Node3D
	assert_not_null(tree_node, "sakura_tree.tscn debe instanciarse como Node3D")

	var main_loop := Engine.get_main_loop() as SceneTree
	if main_loop != null and main_loop.root != null:
		main_loop.root.add_child(tree_node)
	else:
		tree_node._ready()

	var model := tree_node.get_node_or_null("Model") as Node3D
	assert_not_null(model, "SakuraTree debe contener nodo Model")

	var trunk_mesh: MeshInstance3D = null
	var leaves_mesh: MeshInstance3D = null
	for child in model.get_children():
		if child is MeshInstance3D:
			if child.name.begins_with("trunk") and trunk_mesh == null:
				trunk_mesh = child as MeshInstance3D
			elif child.name.begins_with("leaves") and leaves_mesh == null:
				leaves_mesh = child as MeshInstance3D

	assert_not_null(trunk_mesh, "Model de SakuraTree debe tener un MeshInstance3D con prefijo 'trunk'")
	assert_not_null(leaves_mesh, "Model de SakuraTree debe tener un MeshInstance3D con prefijo 'leaves'")

	if leaves_mesh != null:
		assert_eq(
			leaves_mesh.cast_shadow,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Las hojas del Sakura no deben proyectar sombra dura"
		)
		var override_mat := leaves_mesh.get_surface_override_material(0) as ShaderMaterial
		assert_not_null(override_mat, "El mesh de hojas debe tener ShaderMaterial (leaves_sakura_mat.tres)")
		if override_mat != null and override_mat.shader != null:
			assert_true(
				override_mat.shader.resource_path.ends_with("tree_leaves.gdshader"),
				"El material de hojas debe usar tree_leaves.gdshader"
			)

		var mesh_res := leaves_mesh.mesh
		assert_not_null(mesh_res, "El nodo leaves debe tener una malla asignada")
		if mesh_res != null and mesh_res.get_surface_count() > 0:
			var arrays := mesh_res.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			assert_true(verts.size() > 0, "La malla de hojas debe tener vértices")
			assert_eq(uvs.size(), verts.size(), "La malla de hojas debe tener UVs (UVMap) para cada vértice")

	assert_true(bool(tree_node.get("emit_leaf_particles")), "SakuraTree debe mantener emit_leaf_particles activo")

	if is_instance_valid(tree_node):
		tree_node.queue_free()
