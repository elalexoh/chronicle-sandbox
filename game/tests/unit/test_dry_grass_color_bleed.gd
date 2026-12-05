extends GutTestLite

## Pruebas para validar el impacto de color suave del pasto seco sobre terreno y pasto cercano (Spec 163).


func test_shaders_support_smooth_dry_grass_color_bleed() -> void:
	var foliage_shader: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	assert_true(foliage_shader.contains("dry_grass_common.gdshaderinc"), "grass_foliage_nds debe incluir dry_grass_common")
	assert_true(foliage_shader.contains("terrain_splat_common.gdshaderinc"), "grass_foliage_nds debe incluir terrain_splat_common")
	assert_true(foliage_shader.contains("cyclops_splat_array"), "grass_foliage_nds debe leer el splatmap de TerrainSplatManager")
	assert_true(foliage_shader.contains("dry_influence_strength"), "grass_foliage_nds debe exponer dry_influence_strength")

	var terrain_shader: String = FileAccess.get_file_as_string("res://src/shaders/terrain/cyclops_terrain_splat.gdshader")
	assert_true(terrain_shader.contains("dry_blend"), "cyclops_terrain_splat debe suavizar la transición de canal B")


func test_terrain_foliage_manager_syncs_splat_manager_and_dry_grass_exports() -> void:
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.chunk_size_m = 16.0
	splat_mgr.grid_origin_chunk = Vector2i(-1, -1)
	splat_mgr.grid_size = Vector2i(2, 2)
	splat_mgr._ready()

	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.dry_grass_color = Color(0.75, 0.62, 0.22, 1.0)
	fol_mgr.dry_influence_strength = 0.85
	fol_mgr.dry_edge_softness = 0.6
	fol_mgr._ready()
	fol_mgr.sync_from_splat_manager(splat_mgr)

	var mat := fol_mgr._get_material_for_preset("green_grass")
	assert_not_null(mat)
	assert_true(bool(mat.get_shader_parameter(&"cyclops_splat_enabled")), "Debe habilitar cyclops_splat_enabled al vincular TerrainSplatManager")
	assert_eq(mat.get_shader_parameter(&"cyclops_splat_array"), splat_mgr.get_chunk_array_texture())
	assert_eq(mat.get_shader_parameter(&"cyclops_chunk_size"), 16.0)
	assert_eq(mat.get_shader_parameter(&"dry_grass_color"), Color(0.75, 0.62, 0.22, 1.0))
	assert_eq(float(mat.get_shader_parameter(&"dry_influence_strength")), 0.85)
	assert_eq(float(mat.get_shader_parameter(&"dry_edge_softness")), 0.6)

	fol_mgr.free()
	splat_mgr.free()
