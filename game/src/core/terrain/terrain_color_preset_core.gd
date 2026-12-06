class_name TerrainColorPresetCore
extends RefCounted

## Lógica pura para sanitizar nombres, rutas y diccionarios de presets de colorimetría de terreno/follaje.

const PRESETS_DIR: String = "res://assets/resources/terrain/presets"
const DEFAULT_PRESET_FILENAME: String = "custom_preset"


static func sanitize_preset_filename(raw_name: String) -> String:
	var trimmed: String = raw_name.strip_edges().to_lower()
	if trimmed.ends_with(".tres"):
		trimmed = trimmed.substr(0, trimmed.length() - 5)
	var out: String = ""
	var prev_underscore: bool = false
	for i: int in range(trimmed.length()):
		var ch: String = trimmed.substr(i, 1)
		var is_alnum: bool = (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
		if is_alnum:
			out += ch
			prev_underscore = false
		elif ch == " " or ch == "-" or ch == "_":
			if not out.is_empty() and not prev_underscore:
				out += "_"
				prev_underscore = true
	while out.ends_with("_"):
		out = out.substr(0, out.length() - 1)
	if out.is_empty():
		return DEFAULT_PRESET_FILENAME
	return out


static func build_preset_path(raw_name: String, base_dir: String = PRESETS_DIR) -> String:
	var dir_clean: String = base_dir.strip_edges()
	while dir_clean.ends_with("/"):
		dir_clean = dir_clean.substr(0, dir_clean.length() - 1)
	if dir_clean.is_empty():
		dir_clean = PRESETS_DIR
	return "%s/%s.tres" % [dir_clean, sanitize_preset_filename(raw_name)]


static func sanitize_preset_dict(data: Dictionary) -> Dictionary:
	return {
		"global_hue_shift": clampf(float(data.get("global_hue_shift", TerrainColorParityCore.DEFAULT_COZY_GLOBAL_HUE)), -0.5, 0.5),
		"global_saturation": clampf(float(data.get("global_saturation", TerrainColorParityCore.DEFAULT_COZY_GLOBAL_SATURATION)), 0.0, 2.0),
		"biome_master_enabled": bool(data.get("biome_master_enabled", false)),
		"biome_color": data.get("biome_color", TerrainColorParityCore.DEFAULT_BIOME_COLOR) as Color,
		"biome_tip_value_offset": clampf(float(data.get("biome_tip_value_offset", TerrainColorParityCore.DEFAULT_BIOME_TIP_VALUE_OFFSET)), -0.4, 0.4),
		"biome_tip_hue_shift": clampf(float(data.get("biome_tip_hue_shift", TerrainColorParityCore.DEFAULT_BIOME_TIP_HUE_SHIFT)), -0.2, 0.2),
		"biome_dark_value_scale": clampf(float(data.get("biome_dark_value_scale", TerrainColorParityCore.DEFAULT_BIOME_DARK_VALUE_SCALE)), 0.2, 1.0),
		"biome_dark_sat_scale": clampf(float(data.get("biome_dark_sat_scale", TerrainColorParityCore.DEFAULT_BIOME_DARK_SAT_SCALE)), 0.5, 1.5),
		"biome_dark_hue_shift": clampf(float(data.get("biome_dark_hue_shift", TerrainColorParityCore.DEFAULT_BIOME_DARK_HUE_SHIFT)), -0.2, 0.2),
		"biome_bright_value_scale": clampf(float(data.get("biome_bright_value_scale", TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_VALUE_SCALE)), 1.0, 1.8),
		"biome_bright_sat_scale": clampf(float(data.get("biome_bright_sat_scale", TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_SAT_SCALE)), 0.5, 1.5),
		"biome_bright_hue_shift": clampf(float(data.get("biome_bright_hue_shift", TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_HUE_SHIFT)), -0.2, 0.2),
		"voronoi_enabled": bool(data.get("voronoi_enabled", true)),
		"grass_base_color": data.get("grass_base_color", Color(0.30, 0.39, 0.30, 1.0)) as Color,
		"grass_tip_color": data.get("grass_tip_color", Color(0.34, 0.43, 0.32, 1.0)) as Color,
		"voronoi_scale": clampf(float(data.get("voronoi_scale", 0.22)), 0.02, 2.0),
		"voronoi_strength": clampf(float(data.get("voronoi_strength", 0.38)), 0.0, 1.0),
		"voronoi_smoothness": clampf(float(data.get("voronoi_smoothness", 0.65)), 0.0, 1.0),
		"voronoi_tint_a": data.get("voronoi_tint_a", Color(0.26, 0.34, 0.27, 1.0)) as Color,
		"voronoi_tint_b": data.get("voronoi_tint_b", Color(0.35, 0.43, 0.32, 1.0)) as Color,
		"voronoi_quantize_steps": clampf(float(data.get("voronoi_quantize_steps", 0.0)), 0.0, 12.0),
		"dry_grass_color": data.get("dry_grass_color", Color(0.50, 0.46, 0.34, 1.0)) as Color,
		"dry_influence_strength": clampf(float(data.get("dry_influence_strength", 1.0)), 0.0, 1.0),
		"dry_edge_softness": clampf(float(data.get("dry_edge_softness", 0.45)), 0.05, 1.0),
		"cozy_toon_enabled": bool(data.get("cozy_toon_enabled", false)),
		"organic_fbm_enabled": bool(data.get("organic_fbm_enabled", true)),
		"cozy_variation_scale": clampf(float(data.get("cozy_variation_scale", TerrainColorParityCore.DEFAULT_COZY_VARIATION_SCALE)), 0.02, 2.0),
		"cozy_variation_strength": clampf(float(data.get("cozy_variation_strength", TerrainColorParityCore.DEFAULT_COZY_VARIATION_STRENGTH)), 0.0, 1.0),
		"cozy_base_color": data.get("cozy_base_color", TerrainColorParityCore.DEFAULT_COZY_BASE_COLOR) as Color,
		"cozy_tip_color": data.get("cozy_tip_color", TerrainColorParityCore.DEFAULT_COZY_TIP_COLOR) as Color,
		"cozy_tint_a": data.get("cozy_tint_a", TerrainColorParityCore.DEFAULT_COZY_TINT_A) as Color,
		"cozy_tint_b": data.get("cozy_tint_b", TerrainColorParityCore.DEFAULT_COZY_TINT_B) as Color,
		"hue_shift_root": clampf(float(data.get("hue_shift_root", TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_ROOT)), -0.5, 0.5),
		"hue_shift_tip": clampf(float(data.get("hue_shift_tip", TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_TIP)), -0.5, 0.5),
		"root_ao_strength": clampf(float(data.get("root_ao_strength", TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_STRENGTH)), 0.0, 1.0),
		"root_ao_height": clampf(float(data.get("root_ao_height", TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_HEIGHT)), 0.05, 1.0),
		"root_ao_color": data.get("root_ao_color", TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_COLOR) as Color,
		"normal_blend_up": clampf(float(data.get("normal_blend_up", TerrainColorParityCore.DEFAULT_COZY_NORMAL_BLEND_UP)), 0.0, 1.0),
		"backlight_color": data.get("backlight_color", TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_COLOR) as Color,
		"backlight_strength": clampf(float(data.get("backlight_strength", TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_STRENGTH)), 0.0, 2.0),
		"toon_light_steps": clampf(float(data.get("toon_light_steps", TerrainColorParityCore.DEFAULT_COZY_TOON_LIGHT_STEPS)), 2.0, 6.0),
		"toon_smoothness": clampf(float(data.get("toon_smoothness", TerrainColorParityCore.DEFAULT_COZY_TOON_SMOOTHNESS)), 0.01, 0.35),
		"toon_shadow_tint": data.get("toon_shadow_tint", TerrainColorParityCore.DEFAULT_COZY_TOON_SHADOW_TINT) as Color,
		"gust_highlight_color": data.get("gust_highlight_color", TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_COLOR) as Color,
		"gust_highlight_strength": clampf(float(data.get("gust_highlight_strength", TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_STRENGTH)), 0.0, 1.0),
		"gust_scale": clampf(float(data.get("gust_scale", TerrainColorParityCore.DEFAULT_COZY_GUST_SCALE)), 0.01, 0.25),
		"gust_threshold": clampf(float(data.get("gust_threshold", TerrainColorParityCore.DEFAULT_COZY_GUST_THRESHOLD)), 0.2, 0.9),
	}
