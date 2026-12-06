class_name TerrainColorParityCore
extends RefCounted
## Lógica pura de paridad matemática de color y variaciones entre suelo y pasto (Clean Core).

const DEFAULT_COZY_HUE_SHIFT_ROOT: float = -0.04
const DEFAULT_COZY_HUE_SHIFT_TIP: float = 0.04
const DEFAULT_COZY_ROOT_AO_STRENGTH: float = 0.42
const DEFAULT_COZY_ROOT_AO_HEIGHT: float = 0.35
const DEFAULT_COZY_ROOT_AO_COLOR: Color = Color(0.05, 0.32, 0.15, 1.0)
const DEFAULT_COZY_NORMAL_BLEND_UP: float = 0.85
const DEFAULT_COZY_BACKLIGHT_COLOR: Color = Color(0.55, 0.92, 0.25, 1.0)
const DEFAULT_COZY_BACKLIGHT_STRENGTH: float = 0.42
const DEFAULT_COZY_TOON_LIGHT_STEPS: float = 3.0
const DEFAULT_COZY_TOON_SMOOTHNESS: float = 0.10
const DEFAULT_COZY_TOON_SHADOW_TINT: Color = Color(0.14, 0.42, 0.38, 1.0)
const DEFAULT_COZY_GUST_HIGHLIGHT_COLOR: Color = Color(0.20, 0.30, 0.34, 1.0)
const DEFAULT_COZY_GUST_HIGHLIGHT_STRENGTH: float = 0.42
const DEFAULT_COZY_GUST_SCALE: float = 0.03
const DEFAULT_COZY_GUST_THRESHOLD: float = 0.52
const DEFAULT_GROUND_MICRO_VARIATION_STRENGTH: float = 0.14
const DEFAULT_GROUND_MICRO_VARIATION_SCALE: float = 0.45
const DEFAULT_GROUND_MICRO_VARIATION_STEPS: float = 4.0
const DEFAULT_COZY_VARIATION_SCALE: float = 0.20
const DEFAULT_COZY_VARIATION_STRENGTH: float = 0.45
const DEFAULT_COZY_BASE_COLOR: Color = Color(0.30, 0.39, 0.30, 1.0)
const DEFAULT_COZY_TIP_COLOR: Color = Color(0.36, 0.47, 0.32, 1.0)
const DEFAULT_COZY_TINT_A: Color = Color(0.065, 0.44, 0.18, 1.0)
const DEFAULT_COZY_TINT_B: Color = Color(0.26, 0.84, 0.18, 1.0)
const DEFAULT_COZY_GLOBAL_HUE: float = 0.0
const DEFAULT_COZY_GLOBAL_SATURATION: float = 1.0
const DEFAULT_BIOME_COLOR: Color = Color(0.102, 0.690, 0.212, 1.0)
const DEFAULT_BIOME_TIP_VALUE_OFFSET: float = 0.08
const DEFAULT_BIOME_TIP_HUE_SHIFT: float = 0.03
const DEFAULT_BIOME_DARK_VALUE_SCALE: float = 0.68
const DEFAULT_BIOME_DARK_SAT_SCALE: float = 1.05
const DEFAULT_BIOME_DARK_HUE_SHIFT: float = -0.04
const DEFAULT_BIOME_BRIGHT_VALUE_SCALE: float = 1.24
const DEFAULT_BIOME_BRIGHT_SAT_SCALE: float = 0.92
const DEFAULT_BIOME_BRIGHT_HUE_SHIFT: float = 0.04


static func build_cozy_toon_defaults() -> Dictionary:
	return {
		"hue_shift_root": DEFAULT_COZY_HUE_SHIFT_ROOT,
		"hue_shift_tip": DEFAULT_COZY_HUE_SHIFT_TIP,
		"root_ao_strength": DEFAULT_COZY_ROOT_AO_STRENGTH,
		"root_ao_height": DEFAULT_COZY_ROOT_AO_HEIGHT,
		"root_ao_color": DEFAULT_COZY_ROOT_AO_COLOR,
		"normal_blend_up": DEFAULT_COZY_NORMAL_BLEND_UP,
		"backlight_color": DEFAULT_COZY_BACKLIGHT_COLOR,
		"backlight_strength": DEFAULT_COZY_BACKLIGHT_STRENGTH,
	}


static func clamp_cozy_toon_params(
	hue_shift_root: float,
	hue_shift_tip: float,
	root_ao_strength: float,
	root_ao_height: float,
	root_ao_color: Color,
	normal_blend_up: float,
	backlight_color: Color,
	backlight_strength: float
) -> Dictionary:
	return {
		"hue_shift_root": clampf(hue_shift_root, -0.5, 0.5),
		"hue_shift_tip": clampf(hue_shift_tip, -0.5, 0.5),
		"root_ao_strength": clampf(root_ao_strength, 0.0, 1.0),
		"root_ao_height": clampf(root_ao_height, 0.05, 1.0),
		"root_ao_color": root_ao_color,
		"normal_blend_up": clampf(normal_blend_up, 0.0, 1.0),
		"backlight_color": backlight_color,
		"backlight_strength": clampf(backlight_strength, 0.0, 2.0),
	}


static func clamp_cozy_toon_lighting_and_gust_params(
	toon_light_steps: float,
	toon_smoothness: float,
	toon_shadow_tint: Color,
	gust_highlight_color: Color,
	gust_highlight_strength: float,
	gust_scale: float,
	gust_threshold: float
) -> Dictionary:
	return {
		"toon_light_steps": clampf(toon_light_steps, 2.0, 6.0),
		"toon_smoothness": clampf(toon_smoothness, 0.01, 0.35),
		"toon_shadow_tint": toon_shadow_tint,
		"gust_highlight_color": gust_highlight_color,
		"gust_highlight_strength": clampf(gust_highlight_strength, 0.0, 1.0),
		"gust_scale": clampf(gust_scale, 0.01, 0.25),
		"gust_threshold": clampf(gust_threshold, 0.2, 0.9),
	}


static func clamp_ground_micro_variation_params(
	strength: float,
	scale: float,
	steps: float
) -> Dictionary:
	return {
		"micro_variation_strength": clampf(strength, 0.0, 0.5),
		"micro_variation_scale": clampf(scale, 0.05, 4.0),
		"micro_variation_steps": clampf(steps, 2.0, 8.0),
	}


static func clamp_global_color_grade_params(hue_shift: float, saturation: float) -> Dictionary:
	return {
		"global_hue_shift": clampf(hue_shift, -0.5, 0.5),
		"global_saturation": clampf(saturation, 0.0, 2.0),
	}


static func _perceptual_luma(col: Color) -> float:
	return col.r * 0.299 + col.g * 0.587 + col.b * 0.114


static func _derive_luminance_compensated_color(
	master_col: Color,
	hue_shift: float,
	sat_scale: float,
	val_scale: float,
	val_offset: float
) -> Color:
	var base_luma: float = maxf(_perceptual_luma(master_col), 0.02)
	var h: float = fposmod(master_col.h + hue_shift, 1.0)
	var s: float = clampf(master_col.s * sat_scale, 0.0, 1.0)
	var v: float = clampf(master_col.v * val_scale + val_offset, 0.02, 1.0)
	var candidate: Color = Color.from_hsv(h, s, v, 1.0)
	var target_luma: float = clampf(base_luma * val_scale + val_offset * 0.5, 0.02, 0.96)
	var cand_luma: float = maxf(_perceptual_luma(candidate), 0.001)
	var luma_ratio: float = clampf(target_luma / cand_luma, 0.45, 1.85)
	return Color(
		clampf(candidate.r * luma_ratio, 0.0, 1.0),
		clampf(candidate.g * luma_ratio, 0.0, 1.0),
		clampf(candidate.b * luma_ratio, 0.0, 1.0),
		1.0
	)


static func compute_biome_palette(
	biome_color: Color,
	tip_value_offset: float = DEFAULT_BIOME_TIP_VALUE_OFFSET,
	tip_hue_shift: float = DEFAULT_BIOME_TIP_HUE_SHIFT,
	dark_value_scale: float = DEFAULT_BIOME_DARK_VALUE_SCALE,
	dark_sat_scale: float = DEFAULT_BIOME_DARK_SAT_SCALE,
	dark_hue_shift: float = DEFAULT_BIOME_DARK_HUE_SHIFT,
	bright_value_scale: float = DEFAULT_BIOME_BRIGHT_VALUE_SCALE,
	bright_sat_scale: float = DEFAULT_BIOME_BRIGHT_SAT_SCALE,
	bright_hue_shift: float = DEFAULT_BIOME_BRIGHT_HUE_SHIFT
) -> Dictionary:
	var safe_base := Color(biome_color.r, biome_color.g, biome_color.b, 1.0)
	return {
		"base": safe_base,
		"tip": _derive_luminance_compensated_color(safe_base, tip_hue_shift, 1.0, 1.0, tip_value_offset),
		"tint_a": _derive_luminance_compensated_color(safe_base, dark_hue_shift, dark_sat_scale, dark_value_scale, 0.0),
		"tint_b": _derive_luminance_compensated_color(safe_base, bright_hue_shift, bright_sat_scale, bright_value_scale, 0.0),
	}


static func compute_quantized_grass_noise(raw_wind_noise_r: float) -> float:
	var n: float = (raw_wind_noise_r + 2.5) / 3.5
	return ceilf(n * 5.0) / 5.0


static func compute_dry_splat_weight(raw_b: float, dry_edge_softness: float, dry_influence_strength: float) -> float:
	var upper: float = clampf(0.15 + dry_edge_softness * 0.85, 0.15, 1.0)
	var t: float = clampf((raw_b - 0.04) / maxf(upper - 0.04, 0.0001), 0.0, 1.0)
	var smooth: float = t * t * (3.0 - 2.0 * t)
	return clampf(smooth * dry_influence_strength, 0.0, 1.0)


static func compute_ground_grass_albedo(
	base_color: Color,
	raw_wind_noise_r: float,
	voronoi_enabled: bool,
	voronoi_strength: float,
	voronoi_cell_val: float,
	voronoi_tint_a: Color,
	voronoi_tint_b: Color,
	dry_grass_color: Color,
	raw_splat_b: float,
	dry_edge_softness: float,
	dry_influence_strength: float
) -> Color:
	var noise: float = compute_quantized_grass_noise(raw_wind_noise_r)
	var col := Color(base_color.r * noise, base_color.g * noise, base_color.b * noise, 1.0)
	if voronoi_enabled and voronoi_strength > 0.001:
		var v_tint: Color = voronoi_tint_a.lerp(voronoi_tint_b, clampf(voronoi_cell_val, 0.0, 1.0))
		col = col.lerp(v_tint, clampf(voronoi_strength, 0.0, 1.0))
	var dry_w: float = compute_dry_splat_weight(raw_splat_b, dry_edge_softness, dry_influence_strength)
	if dry_w > 0.0:
		var dry_col := Color(dry_grass_color.r * noise, dry_grass_color.g * noise, dry_grass_color.b * noise, 1.0)
		col = col.lerp(dry_col, dry_w)
	return col


static func build_parity_params_from_foliage(
	preset_base_color: Color,
	voronoi_enabled: bool,
	voronoi_scale: float,
	voronoi_strength: float,
	voronoi_smoothness: float,
	voronoi_tint_a: Color,
	voronoi_tint_b: Color,
	voronoi_quantize_steps: float,
	dry_grass_color: Color,
	dry_influence_strength: float,
	dry_edge_softness: float,
	foliage_origin_xz: Vector2,
	organic_fbm_enabled: bool = true,
	cozy_toon_enabled: bool = true,
	cozy_variation_scale: float = DEFAULT_COZY_VARIATION_SCALE,
	cozy_variation_strength: float = DEFAULT_COZY_VARIATION_STRENGTH,
	cozy_tint_a: Color = DEFAULT_COZY_TINT_A,
	cozy_tint_b: Color = DEFAULT_COZY_TINT_B,
	global_hue_shift: float = DEFAULT_COZY_GLOBAL_HUE,
	global_saturation: float = DEFAULT_COZY_GLOBAL_SATURATION
) -> Dictionary:
	return {
		"base_tint": preset_base_color,
		"layer_3_tint": dry_grass_color,
		"voronoi_enabled": voronoi_enabled,
		"voronoi_scale": voronoi_scale,
		"voronoi_strength": voronoi_strength,
		"voronoi_smoothness": voronoi_smoothness,
		"voronoi_tint_a": voronoi_tint_a,
		"voronoi_tint_b": voronoi_tint_b,
		"voronoi_quantize_steps": voronoi_quantize_steps,
		"dry_influence_strength": dry_influence_strength,
		"dry_edge_softness": dry_edge_softness,
		"foliage_noise_origin_xz": foliage_origin_xz,
		"organic_fbm_enabled": organic_fbm_enabled,
		"cozy_toon_enabled": cozy_toon_enabled,
		"cozy_variation_scale": cozy_variation_scale,
		"cozy_variation_strength": cozy_variation_strength,
		"cozy_tint_a": cozy_tint_a,
		"cozy_tint_b": cozy_tint_b,
		"global_hue_shift": global_hue_shift,
		"global_saturation": global_saturation,
	}
