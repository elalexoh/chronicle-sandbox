shader_type spatial;
render_mode ambient_light_disabled, cull_back;

// ============================================================================
// Toon Hatching Shader (Blanco y Negro)
// Basado en Toon Hatching Shader / Flexible Toon Shader (CaptainProton42)
// Combina cuantización Toon por bandas (cuts) con proyección triplanar de
// trazos de pluma / cross-hatching para lograr un acabado de ilustración B/N.
// ============================================================================

group_uniforms PaletteBW;
uniform vec4 paper_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.06, 0.07, 1.0);
uniform bool use_albedo_texture = false;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;

group_uniforms ToonShading;
uniform int cuts : hint_range(1, 8, 1) = 4;
uniform float wrap : hint_range(-1.0, 1.0, 0.01) = 0.05;
uniform float steepness : hint_range(0.5, 8.0, 0.05) = 1.0;
uniform bool use_attenuation = true;

group_uniforms HatchingPattern;
uniform float hatch_scale : hint_range(1.0, 40.0, 0.25) = 8.0;
uniform float hatch_thickness : hint_range(0.05, 0.90, 0.01) = 0.32;
uniform float hatch_angle_deg : hint_range(0.0, 180.0, 1.0) = 45.0;
uniform bool darkest_solid_ink = true;
uniform bool use_local_triplanar = true;
uniform float triplanar_sharpness : hint_range(1.0, 16.0, 0.5) = 6.0;
uniform bool use_hatch_texture = false;
uniform sampler2D hatch_texture : hint_default_white, filter_linear_mipmap, repeat_enable;

group_uniforms RimAndSpecular;
uniform bool use_specular = false;
uniform float specular_strength : hint_range(0.0, 1.0, 0.05) = 0.5;
uniform float specular_shininess : hint_range(1.0, 64.0, 1.0) = 16.0;
uniform bool use_rim = false;
uniform float rim_width : hint_range(0.5, 16.0, 0.25) = 4.0;
uniform float rim_threshold : hint_range(0.0, 1.0, 0.05) = 0.65;

varying vec3 v_triplanar_pos;
varying vec3 v_triplanar_weights;


void vertex() {
	vec3 base_pos = VERTEX;
	vec3 base_norm = NORMAL;
	if (!use_local_triplanar) {
		base_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		base_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
	v_triplanar_pos = base_pos * hatch_scale;
	vec3 w = pow(abs(base_norm), vec3(triplanar_sharpness));
	v_triplanar_weights = w / max(w.x + w.y + w.z, 0.00001);
}


vec4 sample_triplanar_texture(sampler2D tex, vec3 weights, vec3 pos) {
	vec4 samp = vec4(0.0);
	samp += texture(tex, pos.xy) * weights.z;
	samp += texture(tex, pos.xz) * weights.y;
	samp += texture(tex, pos.zy * vec2(-1.0, 1.0)) * weights.x;
	return samp;
}


float stroke_line_2d(vec2 uv, float angle_rad, float thickness) {
	vec2 dir = vec2(cos(angle_rad), sin(angle_rad));
	float coord = dot(uv, dir);
	float wave = abs(fract(coord) * 2.0 - 1.0);
	float aa = fwidth(coord) * 1.25;
	return smoothstep(thickness - aa, thickness + aa, wave);
}


float evaluate_procedural_hatch_plane(vec2 uv, float shadow_tier, float base_angle_rad, float thickness) {
	// shadow_tier: 0.0 = totalmente iluminado, 1.0 = sombra más profunda
	if (shadow_tier <= 0.01) {
		return 1.0;
	}
	if (darkest_solid_ink && shadow_tier >= 0.99) {
		return 0.0;
	}

	// Capa 1: trazos diagonales principales (aparecen desde el primer corte de sombra)
	float layer_1 = stroke_line_2d(uv, base_angle_rad, thickness);
	if (shadow_tier < 0.38) {
		return layer_1;
	}

	// Capa 2: cross-hatching perpendicular (sombra media)
	float layer_2 = stroke_line_2d(uv, base_angle_rad + 1.5707963, thickness);
	float cross_12 = min(layer_1, layer_2);
	if (shadow_tier < 0.72) {
		return cross_12;
	}

	// Capa 3: trazo denso horizontal/adicional para penumbra profunda
	float layer_3 = stroke_line_2d(uv * 1.35, base_angle_rad + 0.7853981, thickness * 1.12);
	return min(cross_12, layer_3);
}


float evaluate_triplanar_hatching(vec3 pos, vec3 weights, float shadow_tier) {
	if (shadow_tier <= 0.01) {
		return 1.0;
	}
	if (darkest_solid_ink && shadow_tier >= 0.99) {
		return 0.0;
	}

	if (use_hatch_texture) {
		float tex_val = sample_triplanar_texture(hatch_texture, weights, pos * 0.25).r;
		float stepped_light = 1.0 - shadow_tier;
		// Comportamiento clásico de Toon Hatching: multiplica/umbraliza la textura con el corte Toon
		return step(1.0 - stepped_light, tex_val + stepped_light * (1.0 - hatch_thickness));
	}

	float angle_rad = radians(hatch_angle_deg);
	float h_xy = evaluate_procedural_hatch_plane(pos.xy, shadow_tier, angle_rad, hatch_thickness);
	float h_xz = evaluate_procedural_hatch_plane(pos.xz, shadow_tier, angle_rad, hatch_thickness);
	float h_zy = evaluate_procedural_hatch_plane(pos.zy * vec2(-1.0, 1.0), shadow_tier, angle_rad, hatch_thickness);

	float blended = h_xy * weights.z + h_xz * weights.y + h_zy * weights.x;
	return step(0.5, blended);
}


void fragment() {
	vec3 base_col = vec3(1.0);
	if (use_albedo_texture) {
		vec4 tex = texture(albedo_texture, UV);
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		base_col = vec3(luma);
	}
	ALBEDO = base_col;
}


void light() {
	float attenuation = use_attenuation ? ATTENUATION : 1.0;
	float n_dot_l = dot(NORMAL, LIGHT);
	float diffuse_amount = (n_dot_l + wrap) / max(1.0 + wrap, 0.001);
	diffuse_amount *= attenuation;
	diffuse_amount = clamp(diffuse_amount, 0.0, 1.0);

	// Aplicar steepness y cuantizar en bandas (cuts)
	float n_cuts = float(max(cuts, 1));
	float shaped = clamp(diffuse_amount * steepness, 0.0, 1.0);
	float band_index = floor(clamp(shaped, 0.0, 0.9999) * (n_cuts + 1.0));
	float stepped_light = clamp(band_index / n_cuts, 0.0, 1.0);
	float shadow_tier = 1.0 - stepped_light;

	// Evaluar patrón de hatching según el escalón de sombra
	float hatch_mask = evaluate_triplanar_hatching(v_triplanar_pos, v_triplanar_weights, shadow_tier);

	// Especular opcional en blanco puro
	if (use_specular) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float n_dot_h = max(0.0, dot(NORMAL, half_vec));
		float spec_val = pow(n_dot_h, specular_shininess) * attenuation;
		if (spec_val > (1.0 - specular_strength)) {
			hatch_mask = 1.0;
		}
	}

	// Rim light opcional en blanco puro
	if (use_rim) {
		float n_dot_v = 1.0 - max(0.0, dot(NORMAL, VIEW));
		float rim_val = pow(n_dot_v, rim_width);
		if (rim_val > rim_threshold) {
			hatch_mask = 1.0;
		}
	}

	vec3 final_bw = mix(ink_color.rgb, paper_color.rgb, hatch_mask);
	DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, final_bw);
}
