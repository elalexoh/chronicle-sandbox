extends GutTestLite

## Pruebas unitarias del Pulido Visual Cozy Toon del Pasto (Spec 179).


func test_core_cozy_toon_defaults_and_clamping() -> void:
	var defaults: Dictionary = TerrainColorParityCore.build_cozy_toon_defaults()
	assert_almost_eq(float(defaults["hue_shift_root"]), TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_ROOT, 0.0001)
	assert_almost_eq(float(defaults["hue_shift_tip"]), TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_TIP, 0.0001)
	assert_almost_eq(float(defaults["root_ao_strength"]), TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_STRENGTH, 0.0001)
	assert_almost_eq(float(defaults["root_ao_height"]), TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_HEIGHT, 0.0001)
	assert_eq(defaults["root_ao_color"], TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_COLOR)
	assert_almost_eq(float(defaults["normal_blend_up"]), TerrainColorParityCore.DEFAULT_COZY_NORMAL_BLEND_UP, 0.0001)
	assert_eq(defaults["backlight_color"], TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_COLOR)
	assert_almost_eq(float(defaults["backlight_strength"]), TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_STRENGTH, 0.0001)

	var clamped: Dictionary = TerrainColorParityCore.clamp_cozy_toon_params(
		-2.0, 2.0, 5.0, 0.0, Color.BLACK, -1.0, Color.WHITE, 10.0
	)
	assert_almost_eq(float(clamped["hue_shift_root"]), -0.5, 0.0001)
	assert_almost_eq(float(clamped["hue_shift_tip"]), 0.5, 0.0001)
	assert_almost_eq(float(clamped["root_ao_strength"]), 1.0, 0.0001)
	assert_almost_eq(float(clamped["root_ao_height"]), 0.05, 0.0001)
	assert_almost_eq(float(clamped["normal_blend_up"]), 0.0, 0.0001)
	assert_almost_eq(float(clamped["backlight_strength"]), 2.0, 0.0001)


func test_grass_foliage_shader_has_cozy_toon_increment1_uniforms_and_backlight() -> void:
	var shader_code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	assert_true(not shader_code.is_empty(), "grass_foliage_nds.gdshader debe existir")
	for token: String in [
		"uniform float hue_shift_root",
		"uniform float hue_shift_tip",
		"uniform float root_ao_strength",
		"uniform float root_ao_height",
		"uniform vec4 root_ao_color",
		"uniform float normal_blend_up",
		"uniform vec4 backlight_color",
		"uniform float backlight_strength",
		"_shift_hue(",
		"BACKLIGHT =",
	]:
		assert_true(shader_code.contains(token), "Falta '%s' en grass_foliage_nds.gdshader" % token)


func test_foliage_manager_propagates_cozy_toon_params_to_grass_material() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.cozy_toon_enabled = true
	var mat: Material = fol_mgr._get_material_for_preset("green_grass")
	assert_true(mat is ShaderMaterial, "green_grass debe usar ShaderMaterial")
	var sm := mat as ShaderMaterial

	assert_almost_eq(float(sm.get_shader_parameter(&"normal_blend_up")), TerrainColorParityCore.DEFAULT_COZY_NORMAL_BLEND_UP, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"root_ao_strength")), TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_STRENGTH, 0.0001)

	fol_mgr.hue_shift_root = -0.12
	fol_mgr.hue_shift_tip = 0.09
	fol_mgr.root_ao_strength = 0.72
	fol_mgr.root_ao_height = 0.45
	fol_mgr.root_ao_color = Color(0.10, 0.18, 0.12, 1.0)
	fol_mgr.normal_blend_up = 0.90
	fol_mgr.backlight_color = Color(0.95, 0.90, 0.40, 1.0)
	fol_mgr.backlight_strength = 0.80

	assert_almost_eq(float(sm.get_shader_parameter(&"hue_shift_root")), -0.12, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"hue_shift_tip")), 0.09, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"root_ao_strength")), 0.72, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"root_ao_height")), 0.45, 0.0001)
	assert_eq(sm.get_shader_parameter(&"root_ao_color"), Color(0.10, 0.18, 0.12, 1.0))
	assert_almost_eq(float(sm.get_shader_parameter(&"normal_blend_up")), 0.90, 0.0001)
	assert_eq(sm.get_shader_parameter(&"backlight_color"), Color(0.95, 0.90, 0.40, 1.0))
	assert_almost_eq(float(sm.get_shader_parameter(&"backlight_strength")), 0.80, 0.0001)

	fol_mgr.free()


func test_grass_billboard_shader_remains_isolated() -> void:
	var classic_code: String = FileAccess.get_file_as_string("res://src/shaders/forest/grass_billboard.gdshader")
	assert_true(not classic_code.is_empty(), "grass_billboard.gdshader debe existir")
	assert_false(classic_code.contains("hue_shift_root"), "grass_billboard.gdshader no debe modificarse")
	assert_false(classic_code.contains("root_ao_strength"), "grass_billboard.gdshader no debe modificarse")
	assert_false(classic_code.contains("normal_blend_up"), "grass_billboard.gdshader no debe modificarse")


func test_cozy_toon_switch_toggles_shader_param_without_overwriting_exports() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	var mat: Material = fol_mgr._get_material_for_preset("green_grass")
	assert_true(mat is ShaderMaterial)
	var sm := mat as ShaderMaterial

	fol_mgr.hue_shift_root = -0.15
	fol_mgr.root_ao_strength = 0.68
	assert_eq(sm.shader.resource_path, TerrainFoliageManager.LEGACY_SHADER_PATH, "Por defecto debe iniciar en Legacy")

	fol_mgr.cozy_toon_enabled = true
	assert_eq(sm.shader.resource_path, TerrainFoliageManager.SHADER_PATH, "Cozy Toon debe activar grass_foliage_nds.gdshader")
	assert_almost_eq(float(sm.get_shader_parameter(&"hue_shift_root")), -0.15, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"root_ao_strength")), 0.68, 0.0001)

	fol_mgr.cozy_toon_enabled = false
	assert_eq(sm.shader.resource_path, TerrainFoliageManager.LEGACY_SHADER_PATH, "Legacy debe usar grass_foliage_nds_legacy.gdshader")
	assert_almost_eq(fol_mgr.hue_shift_root, -0.15, 0.0001, "Legacy no debe sobrescribir exports")
	assert_almost_eq(fol_mgr.root_ao_strength, 0.68, 0.0001, "Legacy no debe sobrescribir exports")

	fol_mgr.free()


func test_grass_style_dock_syncs_signal_and_label() -> void:
	var dock := TerrainSplatBrushDock.new()
	var captured: Array[bool] = []
	dock.grass_style_toggled.connect(func(v: bool) -> void: captured.append(v))

	dock.set_grass_style_enabled(false)
	assert_eq(dock._grass_style_btn.text, "Estilo Pasto: Legacy")
	assert_false(dock._grass_style_btn.button_pressed)
	assert_eq(captured.size(), 0, "set_grass_style_enabled no debe re-emitir señal")

	dock._grass_style_btn.button_pressed = true
	assert_eq(dock._grass_style_btn.text, "Estilo Pasto: Cozy Toon")
	assert_eq(captured, [true])

	dock.free()


func test_dock_brush_buttons_emit_distinct_brush_types() -> void:
	var dock := TerrainSplatBrushDock.new()
	var emitted: Array[int] = []
	dock.brush_selected.connect(func(b: int) -> void: emitted.append(b))

	for b_type: int in [
		TerrainBrushConfig.BrushType.GRASS,
		TerrainBrushConfig.BrushType.DIRT_ROAD,
		TerrainBrushConfig.BrushType.STONE_PATH,
		TerrainBrushConfig.BrushType.DRY_GRASS,
		TerrainBrushConfig.BrushType.SAND_SHORE,
	]:
		var btn: Button = dock._brush_buttons[b_type] as Button
		btn.pressed.emit()

	assert_eq(emitted, [0, 1, 2, 3, 4], "Cada botón de brocha debe emitir su BrushType distinto")
	dock.free()


func test_core_cozy_toon_increment2_clamping() -> void:
	var c_lg: Dictionary = TerrainColorParityCore.clamp_cozy_toon_lighting_and_gust_params(
		10.0, 0.0, Color.BLUE, Color.YELLOW, 2.0, 1.0, 0.05
	)
	assert_almost_eq(float(c_lg["toon_light_steps"]), 6.0, 0.0001)
	assert_almost_eq(float(c_lg["toon_smoothness"]), 0.01, 0.0001)
	assert_almost_eq(float(c_lg["gust_highlight_strength"]), 1.0, 0.0001)
	assert_almost_eq(float(c_lg["gust_scale"]), 0.25, 0.0001)
	assert_almost_eq(float(c_lg["gust_threshold"]), 0.2, 0.0001)

	var c_mv: Dictionary = TerrainColorParityCore.clamp_ground_micro_variation_params(-1.0, 10.0, 1.0)
	assert_almost_eq(float(c_mv["micro_variation_strength"]), 0.0, 0.0001)
	assert_almost_eq(float(c_mv["micro_variation_scale"]), 4.0, 0.0001)
	assert_almost_eq(float(c_mv["micro_variation_steps"]), 2.0, 0.0001)


func test_shaders_have_cozy_toon_increment2_uniforms() -> void:
	var grass_code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	for token: String in [
		"uniform float toon_light_steps",
		"uniform float toon_smoothness",
		"uniform vec4 toon_shadow_tint",
		"uniform vec4 gust_highlight_color",
		"uniform float gust_highlight_strength",
		"uniform float gust_scale",
		"uniform float gust_threshold",
	]:
		assert_true(grass_code.contains(token), "Falta '%s' en grass_foliage_nds.gdshader" % token)

	var splat_code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/cyclops_terrain_splat.gdshader")
	for token: String in [
		"uniform float micro_variation_strength",
		"uniform float micro_variation_scale",
		"uniform float micro_variation_steps",
	]:
		assert_true(splat_code.contains(token), "Falta '%s' en cyclops_terrain_splat.gdshader" % token)


func test_foliage_and_splat_managers_propagate_increment2_params() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.cozy_toon_enabled = true
	var sm := fol_mgr._get_material_for_preset("green_grass") as ShaderMaterial
	fol_mgr.toon_light_steps = 4.0
	fol_mgr.toon_smoothness = 0.12
	fol_mgr.toon_shadow_tint = Color(0.25, 0.35, 0.50, 1.0)
	fol_mgr.gust_highlight_color = Color(0.95, 1.0, 0.65, 1.0)
	fol_mgr.gust_highlight_strength = 0.50
	fol_mgr.gust_scale = 0.08
	fol_mgr.gust_threshold = 0.62

	assert_almost_eq(float(sm.get_shader_parameter(&"toon_light_steps")), 4.0, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"toon_smoothness")), 0.12, 0.0001)
	assert_eq(sm.get_shader_parameter(&"toon_shadow_tint"), Color(0.25, 0.35, 0.50, 1.0))
	assert_eq(sm.get_shader_parameter(&"gust_highlight_color"), Color(0.95, 1.0, 0.65, 1.0))
	assert_almost_eq(float(sm.get_shader_parameter(&"gust_highlight_strength")), 0.50, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"gust_scale")), 0.08, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"gust_threshold")), 0.62, 0.0001)
	fol_mgr.free()

	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	splat_mgr._cozy_toon_enabled = true
	splat_mgr.micro_variation_strength = 0.22
	splat_mgr.micro_variation_scale = 0.75
	splat_mgr.micro_variation_steps = 5.0
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"micro_variation_strength")), 0.22, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"micro_variation_scale")), 0.75, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"micro_variation_steps")), 5.0, 0.0001)
	splat_mgr.free()


func test_organic_fbm_replaces_voronoi_when_enabled_and_syncs_parity() -> void:
	var grass_code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/grass_foliage_nds.gdshader")
	assert_true(grass_code.contains("uniform bool organic_fbm_enabled"), "Debe existir organic_fbm_enabled en pasto")
	assert_true(grass_code.contains("_sample_organic_fbm("), "Debe existir _sample_organic_fbm en pasto")

	var splat_code: String = FileAccess.get_file_as_string("res://src/shaders/terrain/cyclops_terrain_splat.gdshader")
	assert_true(splat_code.contains("uniform bool organic_fbm_enabled"), "Debe existir organic_fbm_enabled en suelo")
	assert_true(splat_code.contains("_gnd_sample_organic_fbm("), "Debe existir _gnd_sample_organic_fbm en suelo")

	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.cozy_toon_enabled = true
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	var sm := fol_mgr._get_material_for_preset("green_grass") as ShaderMaterial

	assert_true(bool(sm.get_shader_parameter(&"organic_fbm_enabled")))
	fol_mgr.organic_fbm_enabled = false
	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_false(bool(sm.get_shader_parameter(&"organic_fbm_enabled")))
	assert_false(bool(splat_mgr.master_material.get_shader_parameter(&"organic_fbm_enabled")))

	fol_mgr.organic_fbm_enabled = true
	fol_mgr.cozy_variation_scale = 0.42
	fol_mgr.cozy_variation_strength = 0.55
	fol_mgr.cozy_tint_a = Color(0.20, 0.35, 0.22, 1.0)
	fol_mgr.cozy_tint_b = Color(0.45, 0.60, 0.32, 1.0)
	fol_mgr.cozy_toon_enabled = false
	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_eq(sm.shader.resource_path, TerrainFoliageManager.LEGACY_SHADER_PATH)
	assert_eq(splat_mgr.master_material.shader.resource_path, TerrainSplatManager.LEGACY_SHADER_PATH)

	fol_mgr.cozy_toon_enabled = true
	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_eq(sm.shader.resource_path, TerrainFoliageManager.SHADER_PATH)
	assert_eq(splat_mgr.master_material.shader.resource_path, TerrainSplatManager.SHADER_PATH)
	assert_almost_eq(float(sm.get_shader_parameter(&"cozy_variation_scale")), 0.42, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"cozy_variation_scale")), 0.42, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"cozy_variation_strength")), 0.55, 0.0001)

	splat_mgr.free()
	fol_mgr.free()


func test_global_hue_and_saturation_propagate_and_clamp() -> void:
	var c_grade: Dictionary = TerrainColorParityCore.clamp_global_color_grade_params(-2.0, 5.0)
	assert_almost_eq(float(c_grade["global_hue_shift"]), -0.5, 0.0001)
	assert_almost_eq(float(c_grade["global_saturation"]), 2.0, 0.0001)

	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.cozy_toon_enabled = true
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	var sm := fol_mgr._get_material_for_preset("green_grass") as ShaderMaterial

	fol_mgr.global_hue_shift = 0.08
	fol_mgr.global_saturation = 1.35
	splat_mgr.sync_from_foliage_manager(fol_mgr)

	assert_almost_eq(float(sm.get_shader_parameter(&"global_hue_shift")), 0.08, 0.0001)
	assert_almost_eq(float(sm.get_shader_parameter(&"global_saturation")), 1.35, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"global_hue_shift")), 0.08, 0.0001)
	assert_almost_eq(float(splat_mgr.master_material.get_shader_parameter(&"global_saturation")), 1.35, 0.0001)

	splat_mgr.free()
	fol_mgr.free()


func test_legacy_shaders_use_domain_warped_smooth_voronoi() -> void:
	for path: String in [
		"res://src/shaders/terrain/grass_foliage_nds_legacy.gdshader",
		"res://src/shaders/terrain/cyclops_terrain_splat_legacy.gdshader",
	]:
		var code: String = FileAccess.get_file_as_string(path)
		assert_true(code.contains("warped_xz"), "Falta domain warping en %s" % path)
		assert_true(code.contains("_smooth_warp("), "Debe usar warp hash no-periódico en %s" % path)
		assert_false(code.contains("smoothstep(0.24, 0.76"), "No debe forzar contraste duro en %s" % path)


func test_three_tints_base_dark_bright_are_exposed_and_isolated_per_mode() -> void:
	var fol_mgr := TerrainFoliageManager.new()
	fol_mgr.cozy_toon_enabled = true
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	var sm := fol_mgr._get_material_for_preset("green_grass") as ShaderMaterial

	fol_mgr.cozy_base_color = Color(0.38, 0.68, 0.34, 1.0)
	fol_mgr.grass_base_color = Color(0.25, 0.35, 0.25, 1.0)
	fol_mgr.cozy_toon_enabled = true
	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_eq(sm.get_shader_parameter(&"base_color"), Color(0.38, 0.68, 0.34, 1.0))
	assert_eq(splat_mgr.cozy_base_color, Color(0.38, 0.68, 0.34, 1.0))

	fol_mgr.cozy_toon_enabled = false
	splat_mgr.sync_from_foliage_manager(fol_mgr)
	assert_eq(sm.get_shader_parameter(&"base_color"), Color(0.25, 0.35, 0.25, 1.0))
	assert_eq(splat_mgr.base_tint, Color(0.25, 0.35, 0.25, 1.0))

	splat_mgr.free()
	fol_mgr.free()


func test_cyclops_splat_shaders_apply_global_hue_saturation_to_dry_grass() -> void:
	for path: String in [
		"res://src/shaders/terrain/cyclops_terrain_splat.gdshader",
		"res://src/shaders/terrain/cyclops_terrain_splat_legacy.gdshader",
	]:
		var code: String = FileAccess.get_file_as_string(path)
		assert_true(code.contains("c_3 ="), "Debe ajustar c_3 (pasto seco) con global_hue_shift/global_saturation en %s" % path)
		assert_true(code.contains("luma3"), "Debe aplicar saturación global a c_3 en %s" % path)


func test_biome_master_palette_preserves_luminance_hierarchy_and_syncs_legacy() -> void:
	for master_col: Color in [
		Color(0.102, 0.690, 0.212, 1.0), # Verde bosque
		Color(0.76, 0.42, 0.14, 1.0),    # Otoño cálido
		Color(0.24, 0.40, 0.72, 1.0),    # Crepúsculo frío
	]:
		var pal: Dictionary = TerrainColorParityCore.compute_biome_palette(master_col)
		var l_base: float = TerrainColorParityCore._perceptual_luma(pal["base"] as Color)
		var l_dark: float = TerrainColorParityCore._perceptual_luma(pal["tint_a"] as Color)
		var l_bright: float = TerrainColorParityCore._perceptual_luma(pal["tint_b"] as Color)
		assert_true(l_dark < l_base, "La zona oscura debe tener menor luminancia que la base")
		assert_true(l_bright > l_base, "La zona brillante debe tener mayor luminancia que la base")

	var fol_mgr := TerrainFoliageManager.new()
	var splat_mgr := TerrainSplatManager.new()
	splat_mgr.ensure_master_material()
	var sm := fol_mgr._get_material_for_preset("green_grass") as ShaderMaterial

	fol_mgr.biome_master_enabled = true
	fol_mgr.biome_color = Color(0.76, 0.42, 0.14, 1.0)
	splat_mgr.sync_from_foliage_manager(fol_mgr)

	assert_eq(sm.get_shader_parameter(&"base_color"), Color(0.76, 0.42, 0.14, 1.0))
	assert_eq(splat_mgr.base_tint, Color(0.76, 0.42, 0.14, 1.0))
	assert_eq(splat_mgr.voronoi_tint_a, fol_mgr.voronoi_tint_a)
	assert_eq(splat_mgr.voronoi_tint_b, fol_mgr.voronoi_tint_b)

	splat_mgr.free()
	fol_mgr.free()
