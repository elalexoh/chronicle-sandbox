class_name TerrainColorParityCore
extends RefCounted
## Lógica pura de paridad matemática de color y variaciones entre suelo y pasto (Clean Core).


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
	foliage_origin_xz: Vector2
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
	}
