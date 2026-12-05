extends GutTestLite

## Pruebas para validar paridad visual del pincel de follaje con el MultiMesh del bosque (Spec 162).


func test_grass_foliage_shader_matches_multimesh_lighting_and_keeps_voronoi() -> void:
	var code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	assert_true(code.contains("ROUGHNESS = 0.0;"), "El shader del pincel debe excluir el pasto de outlines (ROUGHNESS = 0.0)")
	assert_true(code.contains("LIGHT_VERTEX = v_node_pos_view;"), "El shader del pincel debe iluminar desde el pivote como grass_billboard.gdshader")
	assert_true(code.contains("voronoi_enabled"), "El shader del pincel debe conservar las celdas Voronoi")
	assert_true(code.contains("_sample_voronoi_cell"), "El shader del pincel debe conservar el muestreo Voronoi")


func test_terrain_foliage_manager_uses_forest_grass_mesh_and_preserves_voronoi_and_color_params() -> void:
	var mgr := TerrainFoliageManager.new()
	mgr._ready()

	assert_not_null(mgr.billboard_mesh, "Debe cargar billboard_mesh")
	assert_true(
		mgr.billboard_mesh.resource_path.ends_with("grass_plane_mesh.res"),
		"Debe usar grass_plane_mesh.res por defecto para paridad con el MultiMesh del bosque"
	)

	var mat := mgr._get_material_for_preset("green_grass")
	assert_not_null(mat)
	assert_true(bool(mat.get_shader_parameter(&"is_billboard")), "green_grass debe usar modo billboard")
	assert_true(bool(mat.get_shader_parameter(&"use_alpha_texture")), "green_grass debe usar grass_round.png")
	assert_true(bool(mat.get_shader_parameter(&"voronoi_enabled")), "Voronoi debe mantenerse activo")

	mgr.voronoi_tint_a = Color(0.8, 0.2, 0.1, 1.0)
	assert_eq(mat.get_shader_parameter(&"voronoi_tint_a"), Color(0.8, 0.2, 0.1, 1.0), "Debe propagar variaciones manuales de color Voronoi")

	mgr.free()
