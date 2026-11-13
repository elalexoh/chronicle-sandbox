shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

// Shader de Cel Shading estilo animación tradicional (Painted Valley Wanderer):
// 2-3 tonos planos de color (luz, sombra y pliegues), con salida de ID en Alpha
// para que el pase de post-proceso dibuje el trazo de tinta (ink line).

uniform vec3 u_lit_color : source_color = vec3(0.85, 0.72, 0.58);
uniform vec3 u_shade_color : source_color = vec3(0.42, 0.38, 0.48);
uniform vec3 u_fold_color : source_color = vec3(0.28, 0.24, 0.35);

uniform float u_ink_id : hint_range(0.01, 0.22) = 0.18; // ID asignado al material
uniform float u_shadow_threshold : hint_range(-0.5, 0.5) = 0.02;
uniform float u_shadow_softness : hint_range(0.001, 0.1) = 0.035;

uniform vec3 u_sun_direction = vec3(0.45, 0.8, 0.38);

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying vec3 v_model_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_model_pos = VERTEX;
}

void fragment() {
	vec3 N = normalize(v_world_normal);
	vec3 L = normalize(u_sun_direction);

	// Producto punto con escalón nítido para iluminación cel de dibujo animado
	float n_dot_l = dot(N, L);
	float lit = smoothstep(u_shadow_threshold, u_shadow_threshold + u_shadow_softness, n_dot_l);

	// Pliegues procedurales en la tela basados en altura y ondulación
	float fold_wave = sin(v_model_pos.y * 18.0 + v_model_pos.x * 6.0);
	float fold_mask = smoothstep(0.75, 0.95, fold_wave) * (1.0 - lit);

	vec3 base_tone = mix(u_shade_color, u_lit_color, lit);
	vec3 final_color = mix(base_tone, u_fold_color, fold_mask * 0.45);

	ALBEDO = final_color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
	// Canal Alpha codifica el ID numérico que lee el pase de Inking
	ALPHA = u_ink_id;
}
