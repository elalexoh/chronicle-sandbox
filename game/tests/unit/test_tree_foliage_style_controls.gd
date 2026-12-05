extends GutTestLite

## Pruebas unitarias y de adaptador para controles completos de estilo de follaje (Spec 161).


func test_tree_canopy_config_clamps_and_resolves_style_params() -> void:
	var low := TreeCanopyConfig.resolve_style_params(true, Color(1, 0, 0, 1), -2.0, -0.5)
	assert_eq(low["light_steps"], TreeCanopyConfig.MIN_LIGHT_STEPS)
	assert_eq(low["leaf_bend_amount"], TreeCanopyConfig.MIN_LEAF_BEND)

	var high := TreeCanopyConfig.resolve_style_params(true, Color(1, 0, 0, 1), 20.0, 5.0)
	assert_eq(high["light_steps"], TreeCanopyConfig.MAX_LIGHT_STEPS)
	assert_eq(high["leaf_bend_amount"], TreeCanopyConfig.MAX_LEAF_BEND)

	var base_c := Color(0.2, 0.7, 0.3, 1.0)
	var fallback := TreeCanopyConfig.resolve_style_params(false, Color(1, 0, 0, 1), 2.0, 1.5, base_c, 4.0, 0.8)
	assert_eq(fallback["color"], base_c)
	assert_eq(fallback["light_steps"], 4.0)
	assert_eq(fallback["leaf_bend_amount"], 0.8)


func test_godot_tree_prop_overrides_foliage_style_and_particles_per_instance() -> void:
	var scene := load("res://src/scenes/props/oak_tree.tscn") as PackedScene
	assert_not_null(scene)

	var tree_a := scene.instantiate() as Node3D
	var tree_b := scene.instantiate() as Node3D
	tree_a._ready()
	tree_b._ready()

	var shared_mat := tree_a.get("leaves_material") as ShaderMaterial
	assert_not_null(shared_mat)
	var orig_color: Color = shared_mat.get_shader_parameter("color")

	var custom_tex := load("res://assets/textures/forest/leaf_alpha_alamo.png") as Texture2D
	assert_not_null(custom_tex)

	var autumn := Color(0.95, 0.45, 0.12, 1.0)
	tree_a.set("override_foliage_style", true)
	tree_a.set("foliage_color", autumn)
	tree_a.set("foliage_alpha_texture", custom_tex)
	tree_a.set("foliage_light_steps", 3.0)
	tree_a.set("foliage_leaf_bend_amount", 1.4)

	var leaves_a := tree_a.get_node("Model").find_child("leaves*", false, false) as MeshInstance3D
	var leaves_b := tree_b.get_node("Model").find_child("leaves*", false, false) as MeshInstance3D
	var mat_a := leaves_a.get_surface_override_material(0) as ShaderMaterial
	var mat_b := leaves_b.get_surface_override_material(0) as ShaderMaterial

	assert_ne(mat_a, mat_b, "Instancia A debe tener material duplicado propio")
	assert_eq(mat_b, shared_mat, "Instancia B debe mantener el material compartido")
	assert_eq(mat_a.get_shader_parameter("color"), autumn)
	assert_eq(mat_a.get_shader_parameter("alpha"), custom_tex)
	assert_eq(float(mat_a.get_shader_parameter("light_steps")), 3.0)
	assert_eq(float(mat_a.get_shader_parameter("leaf_bend_amount")), 1.4)
	assert_eq(shared_mat.get_shader_parameter("color"), orig_color, "No debe mutar el .tres compartido")

	var particles := tree_a.get_node("LeafParticles") as GPUParticles3D
	var quad := particles.draw_pass_1 as QuadMesh
	var p_mat := quad.material as ShaderMaterial
	assert_eq(p_mat.get_shader_parameter("albedo"), autumn, "Las partículas deben sincronizarse con foliage_color")

	tree_a.free()
	tree_b.free()
