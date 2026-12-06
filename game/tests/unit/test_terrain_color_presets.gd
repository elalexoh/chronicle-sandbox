extends GutTestLite

## Pruebas unitarias para presets .tres de colorimetría de follaje y terreno (Spec 181).

const TerrainColorPresetCoreScript := preload("res://src/core/terrain/terrain_color_preset_core.gd")
const TerrainColorPresetScript := preload("res://src/adapters/terrain/terrain_color_preset.gd")

const PRESET_PATHS: Array[String] = [
	"res://assets/resources/terrain/presets/voronoi_yellow_green.tres",
	"res://assets/resources/terrain/presets/cozy_toon_vibrant.tres",
	"res://assets/resources/terrain/presets/autumn_warm.tres",
]


func test_core_sanitizes_filenames_paths_and_clamps_values() -> void:
	assert_eq(TerrainColorPresetCoreScript.sanitize_preset_filename("Mi Preset Bosque!"), "mi_preset_bosque")
	assert_eq(TerrainColorPresetCoreScript.sanitize_preset_filename("...///"), "custom_preset")
	assert_eq(
		TerrainColorPresetCoreScript.build_preset_path("Prado Verano.tres"),
		"res://assets/resources/terrain/presets/prado_verano.tres"
	)
	var clamped: Dictionary = TerrainColorPresetCoreScript.sanitize_preset_dict({
		"global_saturation": 5.0,
		"global_hue_shift": -2.0,
		"voronoi_strength": 3.0,
	})
	assert_true(absf(float(clamped["global_saturation"]) - 2.0) < 0.001)
	assert_true(absf(float(clamped["global_hue_shift"]) - (-0.5)) < 0.001)
	assert_true(absf(float(clamped["voronoi_strength"]) - 1.0) < 0.001)


func test_starter_presets_load_and_apply_preserving_voronoi_colors() -> void:
	for path: String in PRESET_PATHS:
		assert_true(ResourceLoader.exists(path), "Debe existir %s" % path)
		var loaded := ResourceLoader.load(path) as TerrainColorPreset
		assert_not_null(loaded, "Debe cargar como TerrainColorPreset: %s" % path)

	var mgr := TerrainFoliageManager.new()
	mgr.cozy_toon_enabled = true
	var voronoi_preset := ResourceLoader.load(PRESET_PATHS[0]) as TerrainColorPreset
	mgr.color_preset = voronoi_preset

	assert_false(mgr.cozy_toon_enabled, "voronoi_yellow_green debe desactivar cozy_toon_enabled")
	assert_false(mgr.biome_master_enabled, "voronoi_yellow_green debe mantener biome_master_enabled desactivado")
	assert_eq(mgr.grass_base_color, voronoi_preset.grass_base_color)
	assert_eq(mgr.grass_tip_color, voronoi_preset.grass_tip_color)
	assert_eq(mgr.voronoi_tint_a, voronoi_preset.voronoi_tint_a)
	assert_eq(mgr.voronoi_tint_b, voronoi_preset.voronoi_tint_b)

	var parity: Dictionary = mgr.get_ground_parity_params()
	assert_eq(parity["base_tint"], voronoi_preset.grass_base_color)
	assert_eq(parity["voronoi_tint_b"], voronoi_preset.voronoi_tint_b)
	mgr.free()


func test_save_and_reload_custom_preset_round_trip() -> void:
	var src := TerrainFoliageManager.new()
	src.cozy_toon_enabled = false
	src.biome_master_enabled = false
	src.grass_base_color = Color(0.15, 0.55, 0.22, 1.0)
	src.grass_tip_color = Color(0.62, 0.78, 0.18, 1.0)
	src.voronoi_tint_a = Color(0.09, 0.28, 0.24, 1.0)
	src.voronoi_tint_b = Color(0.82, 0.88, 0.20, 1.0)
	src.global_saturation = 1.12
	src.preset_save_name = "Test Round Trip"

	var err: Error = src.save_current_color_preset("user://test_presets")
	assert_eq(err, OK, "Debe guardar el preset en user://test_presets")

	var expected_path: String = "user://test_presets/test_round_trip.tres"
	assert_true(FileAccess.file_exists(expected_path), "El archivo .tres guardado debe existir")

	var reloaded := ResourceLoader.load(expected_path, "", ResourceLoader.CACHE_MODE_IGNORE) as TerrainColorPreset
	assert_not_null(reloaded)

	var dst := TerrainFoliageManager.new()
	dst.color_preset = reloaded
	assert_eq(dst.grass_base_color, src.grass_base_color)
	assert_eq(dst.grass_tip_color, src.grass_tip_color)
	assert_eq(dst.voronoi_tint_a, src.voronoi_tint_a)
	assert_eq(dst.voronoi_tint_b, src.voronoi_tint_b)
	assert_true(absf(dst.global_saturation - 1.12) < 0.001)

	if FileAccess.file_exists(expected_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(expected_path))
	src.free()
	dst.free()
