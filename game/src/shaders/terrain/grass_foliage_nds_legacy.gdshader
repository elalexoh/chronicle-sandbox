shader_type spatial;
render_mode cull_disabled, specular_disabled;

global uniform float wind_scale;
global uniform float wind_speed;
global uniform float wind_strength;
global uniform vec3 wind_direction;
global uniform sampler2D wind_noise : filter_linear_mipmap;

uniform bool is_billboard = false;
uniform vec4 base_color : source_color = vec4(0.18, 0.45, 0.16, 1.0);
uniform vec4 tip_color : source_color = vec4(0.38, 0.76, 0.28, 1.0);
uniform sampler2D grass_alpha : source_color;
uniform bool use_alpha_texture = false;

uniform float grass_bend_amount = 1.0;
uniform float sway_back : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float distance_fade_start = 28.0;
uniform float distance_fade_end = 36.0;

#include "res://src/shaders/forest/dry_grass_common.gdshaderinc"
#include "res://src/shaders/forest/terrain_splat_common.gdshaderinc"

// Influencia de pasto seco sobre pasto circundante
uniform vec4 dry_grass_color : source_color = vec4(0.50, 0.46, 0.34, 1.0);
uniform float dry_influence_strength : hint_range(0.0, 1.0, 0.05) = 1.0;
uniform float dry_edge_softness : hint_range(0.05, 1.0, 0.05) = 0.45;

// Splatmap por chunks de TerrainSplatManager (opcional)
uniform bool cyclops_splat_enabled = false;
uniform sampler2DArray cyclops_splat_array : filter_linear, repeat_disable;
uniform vec2 cyclops_grid_origin = vec2(-64.0, -64.0);
uniform ivec2 cyclops_grid_size = ivec2(4, 4);
uniform float cyclops_chunk_size = 32.0;

// Variación orgánica por celdas Voronoi en World-Space XZ
uniform bool voronoi_enabled = true;
uniform float voronoi_scale = 0.22;
uniform float voronoi_strength : hint_range(0.0, 1.0, 0.01) = 0.38;
uniform float voronoi_smoothness : hint_range(0.0, 1.0, 0.02) = 0.65;
uniform vec4 voronoi_tint_a : source_color = vec4(0.26, 0.34, 0.27, 1.0);
uniform vec4 voronoi_tint_b : source_color = vec4(0.35, 0.43, 0.32, 1.0);
uniform float voronoi_quantize_steps = 0.0;
uniform float global_hue_shift : hint_range(-0.5, 0.5, 0.01) = 0.0;
uniform float global_saturation : hint_range(0.0, 2.0, 0.02) = 1.0;

varying vec3 v_world_pos;
varying float v_cam_dist;
varying vec3 v_node_pos_view;
varying vec3 v_node_pos_world;

vec2 _voronoi_hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

vec3 _legacy_shift_hue(vec3 col, float shift) {
	if (abs(shift) < 0.0001) {
		return col;
	}
	float angle = shift * 6.2831853;
	const vec3 k = vec3(0.57735, 0.57735, 0.57735);
	float cos_a = cos(angle);
	vec3 rotated = col * cos_a + cross(k, col) * sin(angle) + k * dot(k, col) * (1.0 - cos_a);
	return clamp(rotated, 0.0, 1.0);
}

vec2 _voronoi_smooth_warp(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 a = _voronoi_hash22(i) - 0.5;
	vec2 b = _voronoi_hash22(i + vec2(1.0, 0.0)) - 0.5;
	vec2 c = _voronoi_hash22(i + vec2(0.0, 1.0)) - 0.5;
	vec2 d = _voronoi_hash22(i + vec2(1.0, 1.0)) - 0.5;
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _sample_voronoi_cell(vec2 xz) {
	vec2 warped_xz = xz + _voronoi_smooth_warp(xz * 0.45) * (0.45 * clamp(voronoi_smoothness, 0.0, 1.0));
	vec2 n = floor(warped_xz);
	vec2 f = fract(warped_xz);
	float min_d = 8.0;
	vec2 best_cell = n;
	float weight_sum = 0.0;
	float val_sum = 0.0;
	float falloff_k = mix(32.0, 2.4, clamp(voronoi_smoothness, 0.0, 1.0));
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = _voronoi_hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < min_d) {
				min_d = d;
				best_cell = n + g;
			}
			float w = exp(-falloff_k * d);
			weight_sum += w;
			val_sum += w * _voronoi_hash22(n + g).x;
		}
	}
	float val = (voronoi_smoothness > 0.01 && weight_sum > 0.0001)
		? (val_sum / weight_sum)
		: _voronoi_hash22(best_cell).x;
	if (voronoi_quantize_steps >= 2.0) {
		val = floor(val * voronoi_quantize_steps + 0.5) / voronoi_quantize_steps;
	}
	return clamp(val, 0.0, 1.0);
}

void vertex() {
	v_node_pos_view = NODE_POSITION_VIEW;
	v_node_pos_world = NODE_POSITION_WORLD;
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float tip_mask = 1.0 - UV.y;

	// Viento global NDS (paridad con grass_billboard.gdshader)
	vec2 wind_uv = (world_pos.xz * max(wind_scale, 0.001)) - (TIME * wind_speed * wind_direction.xz);
	float w_noise = textureLod(wind_noise, wind_uv, 2.0).r;
	w_noise = w_noise * (1.0 + sway_back) - sway_back;
	vec3 wind_dir_local = is_billboard ? normalize(VIEW_MATRIX * vec4(wind_direction, 0.0)).xyz : wind_direction;
	vec3 wind_offset = wind_dir_local * (w_noise * wind_strength * grass_bend_amount * tip_mask);

	if (is_billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
			vec4(0.0, 1.0, 0.0, 0.0),
			vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
			MODEL_MATRIX[3]
		);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0)
		);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}

	VERTEX += wind_offset;
	NORMAL = vec3(0.0, 1.0, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cam_dist = distance(CAMERA_POSITION_WORLD, v_world_pos);
}

void fragment() {
	float tip_mask = clamp(1.0 - UV.y, 0.0, 1.0);
	float blade_alpha = 1.0;
	if (use_alpha_texture) {
		blade_alpha = texture(grass_alpha, UV).r;
	} else {
		// Silueta procedural estilizada de 3 briznas NDS
		float x_rep = abs(fract(UV.x * 3.0) * 2.0 - 1.0);
		float taper = mix(0.85, 0.08, tip_mask);
		blade_alpha = step(x_rep, taper);
	}

	float dist_fade = 1.0 - smoothstep(distance_fade_start, max(distance_fade_end, distance_fade_start + 0.1), v_cam_dist);

	float noise = texture(wind_noise, v_node_pos_world.xz * 0.04).r;
	noise = (noise + 2.5) / 3.5;
	noise = ceil(noise * 5.0) / 5.0;

	vec3 grass_albedo = mix(base_color.rgb, tip_color.rgb, tip_mask) * noise;
	if (voronoi_enabled && voronoi_strength > 0.001) {
		float v_cell = _sample_voronoi_cell(v_world_pos.xz * max(voronoi_scale, 0.005));
		float dark_w = (1.0 - smoothstep(0.28, 0.45, v_cell)) * voronoi_strength;
		float bright_w = smoothstep(0.55, 0.72, v_cell) * voronoi_strength;
		grass_albedo = mix(grass_albedo, voronoi_tint_a.rgb, clamp(dark_w, 0.0, 1.0));
		grass_albedo = mix(grass_albedo, voronoi_tint_b.rgb, clamp(bright_w, 0.0, 1.0));
	}

	// Impacto de color del pasto seco (parches + splatmap global + splatmap Cyclops) + supresión en camino de tierra
	float cyclops_dry = 0.0;
	float cyclops_road = 0.0;
	if (cyclops_splat_enabled && cyclops_chunk_size > 0.001) {
		vec2 rel = (v_world_pos.xz - cyclops_grid_origin) / cyclops_chunk_size;
		ivec2 cell = ivec2(floor(rel));
		if (cell.x >= 0 && cell.y >= 0 && cell.x < cyclops_grid_size.x && cell.y < cyclops_grid_size.y) {
			vec2 c_uv = fract(rel);
			int layer_idx = cell.y * cyclops_grid_size.x + cell.x;
			vec4 raw_splat = textureLod(cyclops_splat_array, vec3(c_uv, float(layer_idx)), 0.0);
			cyclops_dry = smoothstep(0.04, clamp(0.15 + dry_edge_softness * 0.85, 0.15, 1.0), raw_splat.b);
			cyclops_road = raw_splat.r;
		}
	}
	vec4 global_splat = sample_terrain_splat(v_world_pos.xz);
	if (max(cyclops_road, global_splat.r) > 0.35) {
		discard;
	}
	float dryness = max(max(compute_dryness(v_world_pos.xz), global_splat.b), cyclops_dry);
	grass_albedo = mix(grass_albedo, dry_grass_color.rgb * noise, clamp(dryness * dry_influence_strength, 0.0, 1.0));

	if (abs(global_hue_shift) > 0.0001) {
		grass_albedo = _legacy_shift_hue(grass_albedo, global_hue_shift);
	}
	if (abs(global_saturation - 1.0) > 0.0001) {
		float luma = dot(grass_albedo, vec3(0.299, 0.587, 0.114));
		grass_albedo = clamp(mix(vec3(luma), grass_albedo, global_saturation), 0.0, 1.0);
	}

	ALBEDO = grass_albedo;
	ALPHA = blade_alpha * dist_fade;
	ALPHA_SCISSOR_THRESHOLD = 0.75;
	SPECULAR = 0.0;
	ROUGHNESS = 0.0;
	LIGHT_VERTEX = v_node_pos_view;
}

void light() {
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}
