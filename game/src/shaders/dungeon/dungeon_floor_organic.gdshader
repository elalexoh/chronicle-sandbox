shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;

uniform float uv_scale : hint_range(0.05, 2.0) = 0.65;
uniform float grass_uv_scale : hint_range(0.05, 2.0) = 0.45;
uniform float dirt_uv_scale : hint_range(0.05, 2.0) = 0.48;
uniform float stochastic_blend : hint_range(0.05, 0.49) = 0.44;

group_uniforms Top_Grass_Layers;
uniform float grass_edge_distance : hint_range(1.5, 10.0) = 4.1;
uniform float grass_edge_softness : hint_range(0.3, 4.0) = 1.5;
uniform float grass_noise_scale : hint_range(0.05, 1.5) = 0.35;
uniform float grass_patch_amount : hint_range(0.0, 1.0) = 0.32;
uniform float grass_joint_bleed : hint_range(0.0, 1.0) = 0.55;

group_uniforms Diorama_Cut_Sides;
uniform float top_surface_y = 0.0;
uniform float top_crust_thickness : hint_range(0.04, 0.45) = 0.16;
uniform float crust_blend_softness : hint_range(0.01, 0.15) = 0.045;
uniform float deep_strata_darkening : hint_range(0.0, 0.6) = 0.25;

group_uniforms Macro_Variation;
uniform float macro_scale : hint_range(0.05, 1.0) = 0.22;
uniform float macro_variation_strength : hint_range(0.0, 0.5) = 0.14;
uniform vec3 warm_tint : source_color = vec3(1.06, 1.01, 0.91);
uniform vec3 cool_damp_tint : source_color = vec3(0.85, 0.88, 0.86);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.65 * value_noise(p);
	v += 0.35 * value_noise(p * 2.13 + vec2(11.3, 7.1));
	return v;
}

vec2 transform_cell_uv(vec2 uv, vec2 cell_id) {
	vec2 h = hash22(cell_id);
	vec2 local = uv - cell_id - 0.5;
	float r = floor(h.x * 4.0);
	if (r == 1.0) {
		local = vec2(-local.y, local.x);
	} else if (r == 2.0) {
		local = vec2(-local.x, -local.y);
	} else if (r == 3.0) {
		local = vec2(local.y, -local.x);
	}
	if (h.y > 0.5) {
		local.x = -local.x;
	}
	if (fract(h.x * 7.31) > 0.5) {
		local.y = -local.y;
	}
	return local + 0.5 + h * 2.71;
}

vec3 sample_stochastic(sampler2D tex, vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	float b = clamp(stochastic_blend, 0.05, 0.49);
	vec2 w = smoothstep(0.5 - b, 0.5 + b, f);
	// Usar dFdx/dFdy continuos sobre uv elimina los artifacts de mipmap en los bordes de celda
	vec2 ddx = dFdx(uv);
	vec2 ddy = dFdy(uv);

	vec3 c00 = textureGrad(tex, transform_cell_uv(uv, i + vec2(0.0, 0.0)), ddx, ddy).rgb;
	vec3 c10 = textureGrad(tex, transform_cell_uv(uv, i + vec2(1.0, 0.0)), ddx, ddy).rgb;
	vec3 c01 = textureGrad(tex, transform_cell_uv(uv, i + vec2(0.0, 1.0)), ddx, ddy).rgb;
	vec3 c11 = textureGrad(tex, transform_cell_uv(uv, i + vec2(1.0, 1.0)), ddx, ddy).rgb;

	return mix(mix(c00, c10, w.x), mix(c01, c11, w.x), w.y);
}

float compute_top_grass_mask(vec2 xz, vec3 stone_col) {
	float edge_dist = max(abs(xz.x), abs(xz.y));
	float edge_noise = (fbm2(xz * grass_noise_scale) - 0.5) * 2.4;
	float border_mask = smoothstep(grass_edge_distance - grass_edge_softness, grass_edge_distance + grass_edge_softness, edge_dist + edge_noise);

	float patch_noise = fbm2(xz * (grass_noise_scale * 0.85) + vec2(17.1, 9.4));
	float patch_mask = smoothstep(0.56 - grass_patch_amount * 0.25, 0.82, patch_noise) * grass_patch_amount;

	float raw_grass = clamp(max(border_mask, patch_mask), 0.0, 1.0);
	float stone_luma = dot(stone_col, vec3(0.299, 0.587, 0.114));
	float height_factor = clamp((0.62 - stone_luma) * grass_joint_bleed * 2.2, 0.0, 0.45);
	return smoothstep(0.28, 0.72, raw_grass + height_factor * raw_grass * 1.4);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(v_world_normal);
	vec2 side_uv;
	if (n.x >= n.z) {
		side_uv = v_world_pos.zy;
	} else {
		side_uv = v_world_pos.xy;
	}

	vec3 stone_top_col = sample_stochastic(albedo_tex, v_world_pos.xz * uv_scale);
	vec3 grass_top_col = sample_stochastic(grass_tex, v_world_pos.xz * grass_uv_scale + vec2(2.1, 5.4));
	float grass_mask = compute_top_grass_mask(v_world_pos.xz, stone_top_col);

	vec3 final_col;
	if (v_world_normal.y > 0.5) {
		// Cara superior: baldosas de piedra + pasto en bordes/parches
		final_col = mix(stone_top_col, grass_top_col, grass_mask);
		float macro_n = fbm2(v_world_pos.xz * macro_scale);
		vec3 macro_col = mix(cool_damp_tint, warm_tint, macro_n);
		final_col *= mix(vec3(1.0), macro_col, macro_variation_strength * 2.5);
	} else {
		// Caras laterales del corte de diorama: franja superior (pasto o baldosa según el borde) + tierra profunda
		float depth = max(0.0, top_surface_y - v_world_pos.y);
		float lip_noise = (fbm2(side_uv * 1.8) - 0.5) * 0.07;
		float crust_mask = 1.0 - smoothstep(top_crust_thickness - crust_blend_softness, top_crust_thickness + crust_blend_softness, depth + lip_noise);

		vec3 side_stone = sample_stochastic(albedo_tex, side_uv * uv_scale);
		vec3 side_grass = sample_stochastic(grass_tex, side_uv * grass_uv_scale) * vec3(0.90, 0.94, 0.88);
		vec3 crust_col = mix(side_stone, side_grass, grass_mask);

		vec3 deep_dirt = sample_stochastic(dirt_tex, side_uv * dirt_uv_scale + vec2(3.7, 1.4));
		// Estratos sutiles y oscurecimiento hacia el fondo del corte
		float strata_wave = 0.92 + 0.08 * sin(depth * 14.0 + fbm2(side_uv * 1.2) * 3.0);
		float depth_shade = mix(1.0, 1.0 - deep_strata_darkening, clamp(depth / 1.0, 0.0, 1.0));
		deep_dirt *= strata_wave * depth_shade;

		final_col = mix(deep_dirt, crust_col, crust_mask);
	}

	ALBEDO = final_col;
	ROUGHNESS = 0.94;
}
