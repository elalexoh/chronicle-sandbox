extends GutTestLite

## Pruebas unitarias para textura dummy de tierra y borrado de follaje en camino de tierra (Spec 164).


func test_terrain_splat_manager_assigns_dummy_dirt_texture_by_default() -> void:
	var mgr := TerrainSplatManager.new()
	mgr._ready()

	assert_not_null(mgr.layer_1_texture, "layer_1_texture debe cargar dirt_road_dummy.png por defecto")
	assert_true(
		mgr.layer_1_texture.resource_path.ends_with("dirt_road_dummy.png"),
		"Debe usar dirt_road_dummy.png en la capa 1 (camino de tierra)"
	)
	assert_true(mgr.use_layer_1_texture, "use_layer_1_texture debe estar activo por defecto")
	assert_eq(mgr.master_material.get_shader_parameter(&"layer_1_texture"), mgr.layer_1_texture)
	assert_true(bool(mgr.master_material.get_shader_parameter(&"use_layer_1_texture")))

	mgr.free()


func test_dirt_road_suppresses_foliage_in_shader_and_plugin() -> void:
	var fol_shader: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	assert_true(fol_shader.contains("cyclops_road"), "grass_foliage_nds debe leer canal R de camino de tierra")
	assert_true(fol_shader.contains("discard;"), "grass_foliage_nds debe descartar briznas sobre camino de tierra")

	var plugin_code: String = FileAccess.get_file_as_string("res://addons/terrain_splat_brush/terrain_splat_brush_plugin.gd")
	assert_true(
		plugin_code.contains("BrushType.DIRT_ROAD and _foliage_manager != null"),
		"El pincel debe borrar follaje al pintar camino de tierra"
	)
