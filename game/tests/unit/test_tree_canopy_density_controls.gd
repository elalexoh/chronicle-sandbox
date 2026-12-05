extends GutTestLite

## Pruebas unitarias y de adaptador para control de frondosidad de copa (Spec 159).


func test_tree_canopy_config_clamps_and_resolves_params() -> void:
	var clamped_low := TreeCanopyConfig.resolve_params(true, 0.05, 0.01)
	assert_eq(clamped_low["leaves_scale"], TreeCanopyConfig.MIN_LEAVES_SCALE)
	assert_eq(clamped_low["alpha_cutout"], TreeCanopyConfig.MIN_ALPHA_CUTOUT)

	var clamped_high := TreeCanopyConfig.resolve_params(true, 9.0, 1.5)
	assert_eq(clamped_high["leaves_scale"], TreeCanopyConfig.MAX_LEAVES_SCALE)
	assert_eq(clamped_high["alpha_cutout"], TreeCanopyConfig.MAX_ALPHA_CUTOUT)

	var fallback := TreeCanopyConfig.resolve_params(false, 0.7, 0.8, 1.35, 0.5)
	assert_eq(fallback["leaves_scale"], 1.35)
	assert_eq(fallback["alpha_cutout"], 0.5)


func test_godot_tree_prop_overrides_canopy_per_instance_without_mutating_shared_resource() -> void:
	var scene := load("res://src/scenes/props/sakura_tree.tscn") as PackedScene
	assert_not_null(scene)

	var tree_a := scene.instantiate() as Node3D
	var tree_b := scene.instantiate() as Node3D
	tree_a._ready()
	tree_b._ready()

	var shared_mat := tree_a.get("leaves_material") as ShaderMaterial
	assert_not_null(shared_mat)
	var original_scale: float = float(shared_mat.get_shader_parameter("leaves_scale"))

	tree_a.set("override_canopy_density", true)
	tree_a.set("canopy_leaves_scale", 0.75)
	tree_a.set("canopy_alpha_cutout", 0.72)

	var leaves_a := tree_a.get_node("Model").find_child("leaves*", false, false) as MeshInstance3D
	var leaves_b := tree_b.get_node("Model").find_child("leaves*", false, false) as MeshInstance3D
	assert_not_null(leaves_a)
	assert_not_null(leaves_b)

	var mat_a := leaves_a.get_surface_override_material(0) as ShaderMaterial
	var mat_b := leaves_b.get_surface_override_material(0) as ShaderMaterial
	assert_not_null(mat_a)
	assert_not_null(mat_b)
	assert_ne(mat_a, mat_b, "La instancia con override debe usar su propio ShaderMaterial duplicado")
	assert_eq(mat_b, shared_mat, "La instancia sin override debe mantener el material compartido")

	assert_eq(float(mat_a.get_shader_parameter("leaves_scale")), 0.75)
	assert_eq(float(mat_a.get_shader_parameter("alpha_cutout")), 0.72)
	assert_eq(float(shared_mat.get_shader_parameter("leaves_scale")), original_scale, "No debe mutar el .tres compartido")

	tree_a.free()
	tree_b.free()
