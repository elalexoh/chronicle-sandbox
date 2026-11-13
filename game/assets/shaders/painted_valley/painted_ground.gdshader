shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// =============================================================================
// Shader de Suelo Pictórico de Painted Valley (Port Fiel 1:1 de ground.js / glsl.js)
// Emula el humus/tierra profunda en primer plano y se funde con 'meadowGreen' en la distancia
// para que la hierba y el terreno sean idénticos en tono y pincelada.
// =============================================================================

uniform sampler2D t_strokes : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec3 u_sun_direction = vec3(0.5, 0.65, 0.4);
uniform vec3 u_sun_color = vec3(1.4, 1.25, 0.95);
uniform vec3 u_sky_color = vec3(0.35, 0.52, 0.85);

varying vec3 v_world_pos;

// Paleta de 3 verdes gouache (glsl.js meadowGreen)
vec3 meadow_green(float tone) {
	vec3 deep_shade = vec3(0.05, 0.25, 0.07);
	vec3 mid_body = vec3(0.15, 0.46, 0.085);
	vec3 sunny_gold = vec3(0.30, 0.57, 0.12);
	vec3 c = mix(deep_shade, mid_body, smoothstep(0.2, 0.5, tone));
	return mix(c, sunny_gold, smoothstep(0.56, 0.9, tone));
}

// Luz en la pradera (glsl.js meadowLight)
vec3 meadow_light(float shade) {
	vec3 sun = u_sun_color * 0.45 + u_sky_color * 0.35;
	float lum = dot(u_sky_color, vec3(0.333));
	vec3 sky = mix(vec3(0.4, 0.74, 0.95), u_sky_color / max(lum, 0.01) * 0.62, 0.35) * (lum * 1.9 + 0.06);
	return mix(sky * 0.85, sun, smoothstep(0.25, 0.95, shade));
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float dist = distance(v_world_pos, cam_pos);

	// 1. Muestreo de pinceladas a dos escalas (fiel a ground.js y blades.js)
	float dab = (texture(t_strokes, xz / 6.0).r - 0.5) * 0.5;
	float patch_t = (texture(t_strokes, xz / 27.0).r - 0.5) * 0.7;
	float tone = clamp(0.58 + (dab + patch_t) * 0.7, 0.0, 1.0);

	// 2. Color de pradera distante (meadowGreen)
	vec3 grass_col = meadow_green(tone);

	// 3. Suelo de humus y mantillo bajo la hierba cercana (ground.js litter)
	vec3 humus_col = vec3(0.035, 0.10, 0.042) * (0.8 + 0.4 * texture(t_strokes, xz / 1.5).r);

	// 4. A corta distancia se ve el humus bajo los tallos, a media distancia se funde con meadowGreen
	float far_k = smoothstep(2.5, 12.0, dist);
	vec3 base_col = mix(humus_col, grass_col, far_k);

	// 5. Iluminación atmosférica consistente con el pasto
	vec3 L = normalize((VIEW_MATRIX * vec4(u_sun_direction, 0.0)).xyz);
	vec3 N = normalize(NORMAL);
	float n_dot_l = clamp(dot(N, L), 0.0, 1.0);
	float light_factor = mix(0.45, 1.0, n_dot_l);

	ALBEDO = base_col * meadow_light(light_factor);
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
	// Alpha 1.0 para que el inking de post-proceso respete el suelo
	ALPHA = 1.0;
}
