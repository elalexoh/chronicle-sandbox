shader_type spatial;
render_mode specular_disabled;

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
uniform float edge_noise_scale = 0.08;
uniform float edge_noise_strength = 0.22;
uniform float edge_softness = 0.18;
uniform float nds_pixel_steps = 0.0;

// Proyección Triplanar World-Space y Texturas
uniform float triplanar_scale = 0.5;
uniform float triplanar_sharpness : hint_range(1.0, 16.0, 0.5) = 4.0;
uniform bool use_textures = false;
uniform sampler2D base_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_1_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_2_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_3_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D layer_4_texture : source_color, filter_nearest, repeat_enable;

uniform vec4 base_tint : source_color = vec4(0.102, 0.690, 0.212, 1.0);
uniform vec4 layer_1_tint : source_color = vec4(0.49, 0.36, 0.22, 1.0);
uniform vec4 layer_2_tint : source_color = vec4(0.48, 0.50, 0.54, 1.0);
uniform vec4 layer_3_tint : source_color = vec4(0.68, 0.60, 0.24, 1.0);
uniform vec4 layer_4_tint : source_color = vec4(0.80, 0.72, 0.48, 1.0);

// Variación Voronoi compartida con el follaje en la capa base
uniform bool voronoi_enabled = true;
uniform float voronoi_scale = 0.22;
uniform float voronoi_strength : hint_range(0.0, 1.0, 0.01) = 0.38;
uniform float voronoi_smoothness : hint_range(0.0, 1.0, 0.02) = 0.65;
uniform vec4 voronoi_tint_a : source_color = vec4(0.075, 0.56, 0.16, 1.0);
uniform vec4 voronoi_tint_b : source_color = vec4(0.17, 0.77, 0.22, 1.0);
uniform float voronoi_quantize_steps = 0.0;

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

float _shape_channel(float raw_val, float noise_offset) {
	if (raw_val <= 0.001) {
		return 0.0;
	}
	float edge_presence = smoothstep(0.0, 0.20, raw_val) * (1.0 - smoothstep(0.85, 1.0, raw_val));
	float perturbed = clamp(raw_val + noise_offset * edge_presence, 0.0, 1.0);
	float half_soft = max(edge_softness, 0.01);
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
	float n = (_tri_value_noise(w_pos.xz * max(edge_noise_scale, 0.001)) - 0.5) * edge_noise_strength;
	return vec4(
		_shape_channel(raw.r, n),
		_shape_channel(raw.g, n),
		_shape_channel(raw.b, n),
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

	vec3 c_base = base_tint.rgb * (use_textures ? sample_triplanar(base_texture, v_world_pos, blend_w) : vec3(1.0));
	if (voronoi_enabled && voronoi_strength > 0.001) {
		float v_cell = _gnd_sample_voronoi(v_world_pos.xz * max(voronoi_scale, 0.005));
		vec3 v_tint = mix(voronoi_tint_a.rgb, voronoi_tint_b.rgb, v_cell);
		c_base = mix(c_base, v_tint * (use_textures ? sample_triplanar(base_texture, v_world_pos, blend_w) : vec3(1.0)), voronoi_strength);
	}
	vec3 c_1 = layer_1_tint.rgb * (use_textures ? sample_triplanar(layer_1_texture, v_world_pos, blend_w) : vec3(1.0));
	vec3 c_2 = layer_2_tint.rgb * (use_textures ? sample_triplanar(layer_2_texture, v_world_pos, blend_w) : vec3(1.0));
	vec3 c_3 = layer_3_tint.rgb * (use_textures ? sample_triplanar(layer_3_texture, v_world_pos, blend_w) : vec3(1.0));
	vec3 c_4 = layer_4_tint.rgb * (use_textures ? sample_triplanar(layer_4_texture, v_world_pos, blend_w) : vec3(1.0));

	vec4 splat = sample_chunk_splat(v_world_pos);
	vec3 final_col = c_base;
	final_col = mix(final_col, c_1, splat.r);
	final_col = mix(final_col, c_2, splat.g);
	final_col = mix(final_col, c_3, splat.b);
	final_col = mix(final_col, c_4, splat.a);

	ALBEDO = final_col;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}
