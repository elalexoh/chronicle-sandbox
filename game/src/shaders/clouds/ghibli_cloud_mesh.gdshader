shader_type spatial;
render_mode unshaded, cull_back;
// ==============================================================================
// SHADER DE MALLAS DE CÚMULOS ESTILO GHIBLI / ANIME (Opción B)
// Inspirado en la técnica estándar de Lightning Boy Studio & Kristof Dedene:
// Normales radiales unificadas + Rampa Cel-Shading de 3 tonos + Rim Light perimetral
// ==============================================================================

uniform vec3 u_cloud_center = vec3(0.0, 22.0, -85.0);
uniform float u_unify_normals : hint_range(0.0, 1.0) = 0.92;

uniform vec3 u_color_highlight : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 u_color_mid : source_color = vec3(0.92, 0.95, 0.99);
uniform vec3 u_color_shadow : source_color = vec3(0.65, 0.72, 0.85);
uniform vec3 u_color_rim : source_color = vec3(1.0, 1.0, 0.98);

uniform vec3 u_sun_dir = vec3(0.4, 0.75, -0.5);

varying vec3 v_world_pos;
varying vec3 v_normal;


void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}


void fragment() {
	// Normal radial unificada apuntando desde el centro de gravedad del cúmulo
	vec3 radial_norm = normalize(v_world_pos - u_cloud_center);
	vec3 N = normalize(mix(v_normal, radial_norm, u_unify_normals));
	vec3 L = normalize(u_sun_dir);
	vec3 V = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	float ndotl = dot(N, L);

	// Rampa Cel-Shading de 3 bandas nítidas
	float mid_step = smoothstep(-0.15, -0.05, ndotl);
	float lit_step = smoothstep(0.12, 0.22, ndotl);

	vec3 base_col = mix(u_color_shadow, u_color_mid, mid_step);
	base_col = mix(base_col, u_color_highlight, lit_step);

	// Rim light en la silueta global del racimo (usando radial_norm para evitar artefactos en costuras internas)
	float rim = 1.0 - max(dot(radial_norm, V), 0.0);
	float rim_lit = smoothstep(0.68, 0.92, rim) * smoothstep(-0.2, 0.4, dot(L, -V) + 0.3);
	base_col += u_color_rim * rim_lit * 0.25;

	ALBEDO = base_col;
}
