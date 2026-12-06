shader_type spatial;
render_mode specular_disabled;

global uniform sampler2D wind_noise : filter_linear_mipmap;

// Grilla de Chunks Splatmap en World-Space
uniform sampler2DArray splat_chunks_array : filter_linear, repeat_disable;
uniform vec2 splat_grid_origin = vec2(-64.0, -64.0);
uniform ivec2 splat_grid_size = ivec2(4, 4);
uniform float splat_chunk_size = 32.0;
uniform float splat_enabled = 1.0;

// Filtro opcional de altura para niveles multi-piso
uniform float use_height_range = 0.0;
uniform float min_y = -100.0;
uniform float max_y = 100.0;

// Acabado de bordes estilo Tiny Glade / NDS
uniform float edge_noise_scale = 0.16;
uniform float edge_noise_strength = 0.28;
uniform float edge_detail_weight : hint_range(0.0, 0.75, 0.05) = 0.35;
uniform float edge_softness = 0.42;
uniform float edge_filter_scale = 1.4;
uniform float edge_filter_spread : hint_range(0.02, 0.45, 0.01) = 0.12;
uniform float edge_texture_influence : hint_range(0.0, 1.0, 0.05) = 0.35;
uniform float nds_pixel_steps = 0.0;

// Proyección Triplanar World-Space y Texturas
uniform float triplanar_scale = 0.5;
uniform float triplanar_sharpness : hint_range(1.0, 16.0, 0.5) = 4.0;
uniform bool use_textures = false;
uniform bool use_layer_1_texture = true;
uniform sampler2D base_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_1_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_2_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_3_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_4_texture : source_color, filter_nearest, repeat_enable;

uniform vec4 base_tint : source_color = vec4(0.30, 0.39, 0.30, 1.0);
uniform vec4 layer_1_tint : source_color = vec4(0.42, 0.36, 0.30, 1.0);
uniform vec4 layer_2_tint : source_color = vec4(0.44, 0.45, 0.47, 1.0);
uniform vec4 layer_3_tint : source_color = vec4(0.50, 0.46, 0.34, 1.0);
uniform vec4 layer_4_tint : source_color = vec4(0.60, 0.57, 0.47, 1.0);

// Variación Voronoi compartida con el follaje en la capa base
uniform bool voronoi_enabled = true;
uniform float voronoi_scale = 0.22;
uniform float voronoi_strength : hint_range(0.0, 1.0, 0.01) = 0.38;
uniform float voronoi_smoothness : hint_range(0.0, 1.0, 0.02) = 0.65;
uniform vec4 voronoi_tint_a : source_color = vec4(0.26, 0.34, 0.27, 1.0);
uniform vec4 voronoi_tint_b : source_color = vec4(0.35, 0.43, 0.32, 1.0);
uniform float voronoi_quantize_steps = 0.0;

// Paridad de ruido y pasto seco con grass_foliage_nds.gdshader
uniform vec2 foliage_noise_origin_xz = vec2(0.0, 0.0);
uniform float dry_influence_strength : hint_range(0.0, 1.0, 0.05) = 1.0;
uniform float dry_edge_softness : hint_range(0.05, 1.0, 0.05) = 0.45;

// Micro-variación cuantizada de suelo (Incremento 2)
uniform float micro_variation_strength : hint_range(0.0, 0.5, 0.01) = 0.14;
uniform float micro_variation_scale : hint_range(0.05, 4.0, 0.05) = 0.45;
uniform float micro_variation_steps : hint_range(2.0, 8.0, 1.0) = 4.0;
uniform bool organic_fbm_enabled = true;
uniform float cozy_variation_scale : hint_range(0.02, 2.0, 0.02) = 0.28;
uniform float cozy_variation_strength : hint_range(0.0, 1.0, 0.02) = 0.35;
uniform vec4 cozy_tint_a : source_color = vec4(0.24, 0.38, 0.25, 1.0);
uniform vec4 cozy_tint_b : source_color = vec4(0.42, 0.56, 0.30, 1.0);
uniform float global_hue_shift : hint_range(-0.5, 0.5, 0.01) = 0.0;
uniform float global_saturation : hint_range(0.0, 2.0, 0.02) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

vec2 _gnd_voronoi_hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float _gnd_sample_voronoi(vec2 xz) {
	vec2 n = floor(xz);
	vec2 f = fract(xz);
	float min_d = 8.0;
	vec2 best_cell = n;
	float weight_sum = 0.0;
	float val_sum = 0.0;
	float falloff_k = mix(32.0, 3.2, clamp(voronoi_smoothness, 0.0, 1.0));
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = _gnd_voronoi_hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < min_d) {
				min_d = d;
				best_cell = n + g;
			}
			float w = exp(-falloff_k * d);
			weight_sum += w;
			val_sum += w * _gnd_voronoi_hash22(n + g).x;
		}
	}
	float val = (voronoi_smoothness > 0.01 && weight_sum > 0.0001)
		? (val_sum / weight_sum)
		: _gnd_voronoi_hash22(best_cell).x;
	if (voronoi_quantize_steps >= 2.0) {
		val = floor(val * voronoi_quantize_steps + 0.5) / voronoi_quantize_steps;
	}
	return clamp(val, 0.0, 1.0);
}

float _tri_hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float _tri_value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = _tri_hash21(i);
	float b = _tri_hash21(i + vec2(1.0, 0.0));
	float c = _tri_hash21(i + vec2(0.0, 1.0));
	float d = _tri_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _gnd_quintic_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = _tri_hash21(i);
	float b = _tri_hash21(i + vec2(1.0, 0.0));
	float c = _tri_hash21(i + vec2(0.0, 1.0));
	float d = _tri_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _gnd_sample_organic_fbm(vec2 xz) {
	float macro = _gnd_quintic_noise(xz * 0.35);
	float detail = _gnd_quintic_noise(xz * 1.15 + vec2(19.7, 7.3));
	return clamp(macro * 0.72 + detail * 0.28, 0.0, 1.0);
}

vec3 _gnd_shift_hue(vec3 col, float shift) {
	if (abs(shift) < 0.0001) {
		return col;
	}
	float angle = shift * 6.2831853;
	const vec3 k = vec3(0.57735, 0.57735, 0.57735);
	float cos_a = cos(angle);
	vec3 rotated = col * cos_a + cross(k, col) * sin(angle) + k * dot(k, col) * (1.0 - cos_a);
	return clamp(rotated, 0.0, 1.0);
}

float _tri_organic_noise(vec2 p) {
	float macro = _tri_value_noise(p);
	float detail = _tri_value_noise(p * 3.1 + vec2(17.3, 9.2));
	return (macro + detail * edge_detail_weight) / (1.0 + edge_detail_weight);
}

float _tri_bleed_field(vec2 xz) {
	float p1 = _tri_value_noise(xz * max(edge_filter_scale, 0.05));
	float p2 = _tri_value_noise(xz * max(edge_filter_scale, 0.05) * 2.7 + vec2(31.7, 11.4));
	float p3 = _tri_value_noise(xz * max(edge_filter_scale, 0.05) * 6.3 + vec2(5.9, 43.1));
	return clamp(p1 * 0.55 + p2 * 0.30 + p3 * 0.15, 0.0, 1.0);
}

float _filter_splat_blend(float weight, float bleed_field, float tex_luma) {
	if (weight <= 0.001) {
		return 0.0;
	}
	if (weight >= 0.999) {
		return 1.0;
	}
	float h = mix(bleed_field, clamp(bleed_field * 0.65 + tex_luma * 0.35, 0.0, 1.0), edge_texture_influence);
	float threshold = 1.0 - weight;
	float spread = max(edge_filter_spread, 0.015);
	float filtered = smoothstep(threshold - spread, threshold + spread, h);
	if (nds_pixel_steps >= 2.0) {
		filtered = floor(filtered * nds_pixel_steps + 0.5) / nds_pixel_steps;
	}
	return clamp(filtered, 0.0, 1.0);
}

float _shape_channel(float raw_val, float noise_offset) {
	if (raw_val <= 0.001) {
		return 0.0;
	}
	float edge_presence = smoothstep(0.0, 0.25, raw_val) * (1.0 - smoothstep(0.75, 1.0, raw_val));
	float perturbed = clamp(raw_val + noise_offset * edge_presence, 0.0, 1.0);
	float half_soft = clamp(edge_softness, 0.01, 0.50);
	float shaped = smoothstep(0.5 - half_soft, 0.5 + half_soft, perturbed);
	if (nds_pixel_steps >= 2.0) {
		shaped = floor(shaped * nds_pixel_steps + 0.5) / nds_pixel_steps;
	}
	return clamp(shaped, 0.0, 1.0);
}

vec4 sample_chunk_splat(vec3 w_pos) {
	if (splat_enabled < 0.5 || splat_chunk_size <= 0.001) {
		return vec4(0.0);
	}
	if (use_height_range > 0.5 && (w_pos.y < min_y || w_pos.y > max_y)) {
		return vec4(0.0);
	}
	vec2 rel = (w_pos.xz - splat_grid_origin) / splat_chunk_size;
	ivec2 cell = ivec2(floor(rel));
	if (cell.x < 0 || cell.y < 0 || cell.x >= splat_grid_size.x || cell.y >= splat_grid_size.y) {
		return vec4(0.0);
	}
	vec2 uv = fract(rel);
	int layer_idx = cell.y * splat_grid_size.x + cell.x;
	vec4 raw = textureLod(splat_chunks_array, vec3(uv, float(layer_idx)), 0.0);
	float n = (_tri_organic_noise(w_pos.xz * max(edge_noise_scale, 0.001)) - 0.5) * edge_noise_strength;
	float raw_b = raw.b;
	float dry_edge_presence = smoothstep(0.0, 0.25, raw_b) * (1.0 - smoothstep(0.75, 1.0, raw_b));
	float dry_blend = (nds_pixel_steps >= 2.0)
		? _shape_channel(raw_b, n)
		: smoothstep(0.04, clamp(0.15 + dry_edge_softness * 0.85, 0.15, 1.0), clamp(raw_b + n * 0.55 * dry_edge_presence, 0.0, 1.0));
	return vec4(
		_shape_channel(raw.r, n),
		_shape_channel(raw.g, n),
		dry_blend,
		_shape_channel(raw.a, n)
	);
}

vec3 sample_triplanar(sampler2D tex, vec3 w_pos, vec3 weights) {
	vec3 cx = texture(tex, w_pos.zy * triplanar_scale).rgb;
	vec3 cy = texture(tex, w_pos.xz * triplanar_scale).rgb;
	vec3 cz = texture(tex, w_pos.xy * triplanar_scale).rgb;
	return cx * weights.x + cy * weights.y + cz * weights.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 blend_w = pow(abs(v_world_normal), vec3(triplanar_sharpness));
	blend_w /= max(blend_w.x + blend_w.y + blend_w.z, 0.0001);

	float grass_noise = texture(wind_noise, foliage_noise_origin_xz * 0.04).r;
	grass_noise = (grass_noise + 2.5) / 3.5;
	grass_noise = ceil(grass_noise * 5.0) / 5.0;

	vec3 base_tex = use_textures ? sample_triplanar(base_texture, v_world_pos, blend_w) : vec3(1.0);
	vec3 c_base = base_tint.rgb * grass_noise * base_tex;
	if (organic_fbm_enabled && cozy_variation_strength > 0.001) {
		float fbm_val = _gnd_sample_organic_fbm(v_world_pos.xz * max(cozy_variation_scale, 0.005));
		float dark_w = (1.0 - smoothstep(0.18, 0.42, fbm_val)) * cozy_variation_strength;
		float bright_w = smoothstep(0.58, 0.82, fbm_val) * cozy_variation_strength;
		vec3 dark_col = mix(c_base * 0.66, cozy_tint_a.rgb * base_tex, 0.30);
		vec3 bright_col = mix(c_base * 1.28, cozy_tint_b.rgb * base_tex, 0.30);
		c_base = mix(c_base, dark_col, clamp(dark_w, 0.0, 1.0));
		c_base = mix(c_base, bright_col, clamp(bright_w, 0.0, 1.0));
	} else if (voronoi_enabled && voronoi_strength > 0.001) {
		float v_cell = _gnd_sample_voronoi(v_world_pos.xz * max(voronoi_scale, 0.005));
		vec3 v_tint = mix(voronoi_tint_a.rgb, voronoi_tint_b.rgb, v_cell);
		c_base = mix(c_base, v_tint * base_tex, voronoi_strength);
	}
	vec3 c_1_tex = (use_textures || use_layer_1_texture) ? sample_triplanar(layer_1_texture, v_world_pos, blend_w) : vec3(0.5);
	vec3 c_2_tex = use_textures ? sample_triplanar(layer_2_texture, v_world_pos, blend_w) : vec3(0.5);
	vec3 c_3_tex = use_textures ? sample_triplanar(layer_3_texture, v_world_pos, blend_w) : vec3(0.5);
	vec3 c_4_tex = use_textures ? sample_triplanar(layer_4_texture, v_world_pos, blend_w) : vec3(0.5);

	vec3 c_1 = layer_1_tint.rgb * ((use_textures || use_layer_1_texture) ? c_1_tex : vec3(1.0));
	vec3 c_2 = layer_2_tint.rgb * (use_textures ? c_2_tex : vec3(1.0));
	vec3 c_3 = layer_3_tint.rgb * grass_noise * (use_textures ? c_3_tex : vec3(1.0));
	vec3 c_4 = layer_4_tint.rgb * (use_textures ? c_4_tex : vec3(1.0));

	if (micro_variation_strength > 0.001) {
		float mv_raw = _tri_organic_noise(v_world_pos.xz * max(micro_variation_scale, 0.05));
		float mv_steps = max(micro_variation_steps, 2.0);
		float mv_q = floor(mv_raw * mv_steps + 0.5) / mv_steps;
		float mv_factor = 1.0 + (mv_q - 0.5) * 2.0 * micro_variation_strength;
		c_base *= mv_factor;
		c_1 *= mv_factor;
	}

	if (abs(global_hue_shift) > 0.0001) {
		c_base = _gnd_shift_hue(c_base, global_hue_shift);
		c_3 = _gnd_shift_hue(c_3, global_hue_shift);
	}
	if (abs(global_saturation - 1.0) > 0.0001) {
		float luma = dot(c_base, vec3(0.299, 0.587, 0.114));
		c_base = clamp(mix(vec3(luma), c_base, global_saturation), 0.0, 1.0);
		float luma3 = dot(c_3, vec3(0.299, 0.587, 0.114));
		c_3 = clamp(mix(vec3(luma3), c_3, global_saturation), 0.0, 1.0);
	}

	vec4 splat = sample_chunk_splat(v_world_pos);
	float bleed = _tri_bleed_field(v_world_pos.xz);
	float w1 = _filter_splat_blend(splat.r, bleed, dot(c_1_tex, vec3(0.299, 0.587, 0.114)));
	float w2 = _filter_splat_blend(splat.g, bleed, dot(c_2_tex, vec3(0.299, 0.587, 0.114)));
	float w3 = _filter_splat_blend(clamp(splat.b * dry_influence_strength, 0.0, 1.0), bleed, dot(c_3_tex, vec3(0.299, 0.587, 0.114)));
	float w4 = _filter_splat_blend(splat.a, bleed, dot(c_4_tex, vec3(0.299, 0.587, 0.114)));

	vec3 final_col = c_base;
	final_col = mix(final_col, c_1, w1);
	final_col = mix(final_col, c_2, w2);
	final_col = mix(final_col, c_3, w3);
	final_col = mix(final_col, c_4, w4);

	ALBEDO = final_col;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}
