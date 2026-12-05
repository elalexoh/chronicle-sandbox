extends GutTestLite

## Pruebas unitarias de paridad exacta de color y variaciones entre suelo y pasto (Spec 166).


func test_quantized_grass_noise_matches_shader_formula() -> void:
	assert_almost_eq(TerrainColorParityCore.compute_quantized_grass_noise(0.0), 0.8, 0.0001)
	assert_almost_eq(TerrainColorParityCore.compute_quantized_grass_noise(1.0), 1.0, 0.0001)
	assert_almost_eq(TerrainColorParityCore.compute_quantized_grass_noise(0.5), 1.0, 0.0001)
	assert_almost_eq(TerrainColorParityCore.compute_quantized_grass_noise(0.25), 0.8, 0.0001)


func test_core_ground_grass_albedo_parity_base_voronoi_and_dry() -> void:
	var base_c := Color(0.30, 0.39, 0.30, 1.0)
	var tint_a := Color(0.26, 0.34, 0.27, 1.0)
	var tint_b := Color(0.35, 0.43, 0.32, 1.0)
	var dry_c := Color(0.50, 0.46, 0.34, 1.0)

	# Caso 1: Sin pasto seco, con Voronoi activo y ruido=0.0 (factor cuantizado 0.8)
	var col_green: Color = TerrainColorParityCore.compute_ground_grass_albedo(
		base_c, 0.0, true, 0.38, 0.5, tint_a, tint_b, dry_c, 0.0, 0.45, 1.0
	)
	var expected_noise: float = 0.8
	var expected_base := Color(base_c.r * expected_noise, base_c.g * expected_noise, base_c.b * expected_noise, 1.0)
	var expected_v: Color = tint_a.lerp(tint_b, 0.5)
	var expected_green: Color = expected_base.lerp(expected_v, 0.38)
	assert_almost_eq(col_green.r, expected_green.r, 0.0001)
	assert_almost_eq(col_green.g, expected_green.g, 0.0001)
	assert_almost_eq(col_green.b, expected_green.b, 0.0001)

	# Caso 2: Pasto seco al 100% (raw_splat_b = 1.0) también recibe el multiplicador noise
	var col_dry: Color = TerrainColorParityCore.compute_ground_grass_albedo(
		base_c, 0.0, true, 0.38, 0.5, tint_a, tint_b, dry_c, 1.0, 0.45, 1.0
	)
	assert_almost_eq(col_dry.r, dry_c.r * expected_noise, 0.0001)
	assert_almost_eq(col_dry.g, dry_c.g * expected_noise, 0.0001)
	assert_almost_eq(col_dry.b, dry_c.b * expected_noise, 0.0001)


func test_splat_manager_auto_syncs_from_foliage_manager() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()

	fol_mgr.voronoi_tint_a = Color(0.20, 0.30, 0.22, 1.0)
	fol_mgr.voronoi_tint_b = Color(0.40, 0.50, 0.38, 1.0)
	fol_mgr.voronoi_scale = 0.34
	fol_mgr.voronoi_strength = 0.52
	fol_mgr.dry_grass_color = Color(0.55, 0.48, 0.30, 1.0)
	fol_mgr.dry_influence_strength = 0.85
	fol_mgr.dry_edge_softness = 0.60

	splat_mgr.sync_from_foliage_manager(fol_mgr)

	var preset_base: Color = TerrainBrushConfig.get_foliage_preset("green_grass")["base_color"]
	assert_eq(splat_mgr.base_tint, preset_base)
	assert_eq(splat_mgr.layer_3_tint, fol_mgr.dry_grass_color)
	assert_eq(splat_mgr.voronoi_tint_a, fol_mgr.voronoi_tint_a)
	assert_eq(splat_mgr.voronoi_tint_b, fol_mgr.voronoi_tint_b)
	assert_almost_eq(splat_mgr.voronoi_scale, 0.34, 0.0001)
	assert_almost_eq(splat_mgr.voronoi_strength, 0.52, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"dry_influence_strength")), 0.85, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"dry_edge_softness")), 0.60, 0.0001)

	splat_mgr.free()
	fol_mgr.free()


func test_splat_manager_manual_override_blocks_auto_sync() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()

	splat_mgr.sync_colors_from_foliage = false
	var manual_color := Color(0.11, 0.22, 0.33, 1.0)
	splat_mgr.base_tint = manual_color
	fol_mgr.voronoi_tint_a = Color(0.9, 0.1, 0.1, 1.0)

	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_eq(splat_mgr.base_tint, manual_color, "Con sync_colors_from_foliage=false no debe sobrescribir base_tint")

	splat_mgr.free()
	fol_mgr.free()


func test_cyclops_terrain_shader_contains_grass_parity_uniforms_and_noise() -> void:
	var shader_res: Resource = ResourceLoader.load("res://src/shaders/terrain/cyclops_terrain_splat.gdshader")
	assert_true(shader_res is Shader, "El shader cyclops_terrain_splat.gdshader debe cargar correctamente")
	var code: String = (shader_res as Shader).code
	assert_true(code.contains("global uniform sampler2D wind_noise"), "Debe declarar wind_noise global")
	assert_true(code.contains("uniform vec2 foliage_noise_origin_xz"), "Debe declarar foliage_noise_origin_xz")
	assert_true(code.contains("uniform float dry_influence_strength"), "Debe declarar dry_influence_strength")
	assert_true(code.contains("uniform float dry_edge_softness"), "Debe declarar dry_edge_softness")
	assert_true(code.contains("ceil(grass_noise * 5.0) / 5.0"), "Debe cuantizar el ruido igual que grass_foliage_nds.gdshader")
