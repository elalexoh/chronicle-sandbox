extends GutTestLite

## Pruebas unitarias para verificar paleta natural atenuada y coherencia suelo-follaje (Spec 165).


func test_brush_config_uses_muted_saturation_palette() -> void:
	for pid in TerrainBrushConfig.get_foliage_preset_ids():
		var preset := TerrainBrushConfig.get_foliage_preset(pid)
		var base_c: Color = preset["base_color"]
		assert_true(base_c.s <= 0.55, "Preset %s debe tener saturación atenuada (<= 0.55)" % pid)


func test_splat_and_foliage_managers_share_muted_voronoi_palette() -> void:
	var splat_mgr := TerrainSplatManager.new()
	var fol_mgr := TerrainFoliageManager.new()

	assert_eq(splat_mgr.voronoi_tint_a, fol_mgr.voronoi_tint_a, "voronoi_tint_a debe coincidir entre suelo y follaje")
	assert_eq(splat_mgr.voronoi_tint_b, fol_mgr.voronoi_tint_b, "voronoi_tint_b debe coincidir entre suelo y follaje")
	assert_eq(splat_mgr.layer_3_tint, fol_mgr.dry_grass_color, "El color seco debe coincidir entre suelo y follaje")
	assert_true(splat_mgr.base_tint.s <= 0.55, "base_tint debe tener saturación atenuada")

	splat_mgr.free()
	fol_mgr.free()
