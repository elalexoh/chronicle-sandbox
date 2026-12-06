@tool
class_name TerrainColorPreset
extends Resource
## Recurso serializable (.tres) para guardar e intercambiar configuraciones de colorimetría de follaje y terreno.

const TerrainColorPresetCoreScript := preload("res://src/core/terrain/terrain_color_preset_core.gd")

@export_group("Color General")
@export_range(-0.5, 0.5, 0.01) var global_hue_shift: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_HUE
@export_range(0.0, 2.0, 0.02) var global_saturation: float = TerrainColorParityCore.DEFAULT_COZY_GLOBAL_SATURATION

@export_group("Bioma Maestro (Legacy)")
@export var biome_master_enabled: bool = false
@export var biome_color: Color = TerrainColorParityCore.DEFAULT_BIOME_COLOR
@export_range(-0.4, 0.4, 0.01) var biome_tip_value_offset: float = TerrainColorParityCore.DEFAULT_BIOME_TIP_VALUE_OFFSET
@export_range(-0.2, 0.2, 0.01) var biome_tip_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_TIP_HUE_SHIFT
@export_range(0.2, 1.0, 0.02) var biome_dark_value_scale: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_VALUE_SCALE
@export_range(0.5, 1.5, 0.02) var biome_dark_sat_scale: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_SAT_SCALE
@export_range(-0.2, 0.2, 0.01) var biome_dark_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_DARK_HUE_SHIFT
@export_range(1.0, 1.8, 0.02) var biome_bright_value_scale: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_VALUE_SCALE
@export_range(0.5, 1.5, 0.02) var biome_bright_sat_scale: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_SAT_SCALE
@export_range(-0.2, 0.2, 0.01) var biome_bright_hue_shift: float = TerrainColorParityCore.DEFAULT_BIOME_BRIGHT_HUE_SHIFT

@export_group("Variación Voronoi")
@export var voronoi_enabled: bool = true
@export var grass_base_color: Color = Color(0.30, 0.39, 0.30, 1.0)
@export var grass_tip_color: Color = Color(0.34, 0.43, 0.32, 1.0)
@export_range(0.02, 2.0, 0.02) var voronoi_scale: float = 0.22
@export_range(0.0, 1.0, 0.02) var voronoi_strength: float = 0.38
@export_range(0.0, 1.0, 0.02) var voronoi_smoothness: float = 0.65
@export var voronoi_tint_a: Color = Color(0.26, 0.34, 0.27, 1.0)
@export var voronoi_tint_b: Color = Color(0.35, 0.43, 0.32, 1.0)
@export_range(0.0, 12.0, 1.0) var voronoi_quantize_steps: float = 0.0

@export_group("Influencia de Pasto Seco")
@export var dry_grass_color: Color = Color(0.50, 0.46, 0.34, 1.0)
@export_range(0.0, 1.0, 0.05) var dry_influence_strength: float = 1.0
@export_range(0.05, 1.0, 0.05) var dry_edge_softness: float = 0.45

@export_group("Estilo Cozy Toon")
@export var cozy_toon_enabled: bool = false
@export var organic_fbm_enabled: bool = true
@export_range(0.02, 2.0, 0.02) var cozy_variation_scale: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_SCALE
@export_range(0.0, 1.0, 0.02) var cozy_variation_strength: float = TerrainColorParityCore.DEFAULT_COZY_VARIATION_STRENGTH
@export var cozy_base_color: Color = TerrainColorParityCore.DEFAULT_COZY_BASE_COLOR
@export var cozy_tip_color: Color = TerrainColorParityCore.DEFAULT_COZY_TIP_COLOR
@export var cozy_tint_a: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_A
@export var cozy_tint_b: Color = TerrainColorParityCore.DEFAULT_COZY_TINT_B
@export_range(-0.5, 0.5, 0.01) var hue_shift_root: float = TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_ROOT
@export_range(-0.5, 0.5, 0.01) var hue_shift_tip: float = TerrainColorParityCore.DEFAULT_COZY_HUE_SHIFT_TIP
@export_range(0.0, 1.0, 0.02) var root_ao_strength: float = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_STRENGTH
@export_range(0.05, 1.0, 0.02) var root_ao_height: float = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_HEIGHT
@export var root_ao_color: Color = TerrainColorParityCore.DEFAULT_COZY_ROOT_AO_COLOR
@export_range(0.0, 1.0, 0.05) var normal_blend_up: float = TerrainColorParityCore.DEFAULT_COZY_NORMAL_BLEND_UP
@export var backlight_color: Color = TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_COLOR
@export_range(0.0, 2.0, 0.05) var backlight_strength: float = TerrainColorParityCore.DEFAULT_COZY_BACKLIGHT_STRENGTH
@export_range(2.0, 6.0, 1.0) var toon_light_steps: float = TerrainColorParityCore.DEFAULT_COZY_TOON_LIGHT_STEPS
@export_range(0.01, 0.35, 0.01) var toon_smoothness: float = TerrainColorParityCore.DEFAULT_COZY_TOON_SMOOTHNESS
@export var toon_shadow_tint: Color = TerrainColorParityCore.DEFAULT_COZY_TOON_SHADOW_TINT
@export var gust_highlight_color: Color = TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_COLOR
@export_range(0.0, 1.0, 0.05) var gust_highlight_strength: float = TerrainColorParityCore.DEFAULT_COZY_GUST_HIGHLIGHT_STRENGTH
@export_range(0.01, 0.25, 0.01) var gust_scale: float = TerrainColorParityCore.DEFAULT_COZY_GUST_SCALE
@export_range(0.2, 0.9, 0.05) var gust_threshold: float = TerrainColorParityCore.DEFAULT_COZY_GUST_THRESHOLD


func to_dictionary() -> Dictionary:
	return {
		"global_hue_shift": global_hue_shift,
		"global_saturation": global_saturation,
		"biome_master_enabled": biome_master_enabled,
		"biome_color": biome_color,
		"biome_tip_value_offset": biome_tip_value_offset,
		"biome_tip_hue_shift": biome_tip_hue_shift,
		"biome_dark_value_scale": biome_dark_value_scale,
		"biome_dark_sat_scale": biome_dark_sat_scale,
		"biome_dark_hue_shift": biome_dark_hue_shift,
		"biome_bright_value_scale": biome_bright_value_scale,
		"biome_bright_sat_scale": biome_bright_sat_scale,
		"biome_bright_hue_shift": biome_bright_hue_shift,
		"voronoi_enabled": voronoi_enabled,
		"grass_base_color": grass_base_color,
		"grass_tip_color": grass_tip_color,
		"voronoi_scale": voronoi_scale,
		"voronoi_strength": voronoi_strength,
		"voronoi_smoothness": voronoi_smoothness,
		"voronoi_tint_a": voronoi_tint_a,
		"voronoi_tint_b": voronoi_tint_b,
		"voronoi_quantize_steps": voronoi_quantize_steps,
		"dry_grass_color": dry_grass_color,
		"dry_influence_strength": dry_influence_strength,
		"dry_edge_softness": dry_edge_softness,
		"cozy_toon_enabled": cozy_toon_enabled,
		"organic_fbm_enabled": organic_fbm_enabled,
		"cozy_variation_scale": cozy_variation_scale,
		"cozy_variation_strength": cozy_variation_strength,
		"cozy_base_color": cozy_base_color,
		"cozy_tip_color": cozy_tip_color,
		"cozy_tint_a": cozy_tint_a,
		"cozy_tint_b": cozy_tint_b,
		"hue_shift_root": hue_shift_root,
		"hue_shift_tip": hue_shift_tip,
		"root_ao_strength": root_ao_strength,
		"root_ao_height": root_ao_height,
		"root_ao_color": root_ao_color,
		"normal_blend_up": normal_blend_up,
		"backlight_color": backlight_color,
		"backlight_strength": backlight_strength,
		"toon_light_steps": toon_light_steps,
		"toon_smoothness": toon_smoothness,
		"toon_shadow_tint": toon_shadow_tint,
		"gust_highlight_color": gust_highlight_color,
		"gust_highlight_strength": gust_highlight_strength,
		"gust_scale": gust_scale,
		"gust_threshold": gust_threshold,
	}


func apply_from_dictionary(raw: Dictionary) -> void:
	var clean: Dictionary = TerrainColorPresetCoreScript.sanitize_preset_dict(raw)
	for key: Variant in clean.keys():
		set(str(key), clean[key])
