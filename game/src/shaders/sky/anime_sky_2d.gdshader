shader_type sky;
// ==============================================================================
// SHADER DE CIELO ANIME 2D ESTILIZADO (Opción A)
// Inspirado en GDQuest Stylized Sky y ProfesorShader (GodotShaders)
// ==============================================================================

uniform vec3 u_zenith_color : source_color = vec3(0.12, 0.42, 0.85);
uniform vec3 u_horizon_color : source_color = vec3(0.55, 0.78, 0.95);
uniform vec3 u_sun_color : source_color = vec3(2.5, 2.3, 1.8);
uniform vec3 u_sun_dir = vec3(0.4, 0.75, -0.5);

uniform vec3 u_cloud_lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 u_cloud_shade : source_color = vec3(0.68, 0.76, 0.88);
uniform float u_cloud_coverage : hint_range(0.1, 0.9) = 0.52;
uniform float u_cloud_scale : hint_range(0.2, 3.0) = 0.8;
uniform vec2 u_cloud_offset = vec2(0.0, 0.0);
uniform sampler2D t_cloud_noise : filter_linear_mipmap, repeat_enable;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float procedural_noise(vec2 x) {
	vec2 p = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(p);
	float b = hash21(p + vec2(1.0, 0.0));
	float c = hash21(p + vec2(0.0, 1.0));
	float d = hash21(p + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * procedural_noise(p);
		p = rot * p * 2.05 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);

	// 1. Gradiente de cúpula celeste limpio estilo anime
	vec3 sky_col = mix(u_horizon_color, u_zenith_color, pow(h, 0.75));

	// 2. Disco solar nítido y corona
	float sd = max(dot(d, normalize(u_sun_dir)), 0.0);
	sky_col += u_sun_color * smoothstep(0.9998, 0.99996, sd) * 4.0;
	sky_col += u_sun_color * 0.18 * pow(sd, 18.0);

	// 3. Capa de cúmulos anime cel-shaded
	if (d.y > 0.02) {
		vec2 plane_uv = (d.xz / (d.y + 0.18)) * u_cloud_scale * 0.45 + u_cloud_offset;
		
		// Muestra de ruido procedural de base
		float n1 = fbm(plane_uv * 3.2);
		float n2 = fbm(plane_uv * 6.8 + vec2(4.2, 1.5));
		float cloud_dens = n1 * 0.65 + n2 * 0.35;

		// Corte de borde cel-shading nítido
		float threshold = 1.0 - u_cloud_coverage;
		float cloud_mask = smoothstep(threshold - 0.02, threshold + 0.03, cloud_dens);

		if (cloud_mask > 0.01) {
			// Sombreado de dos bandas con borde duro (anime cel-shaded)
			float shade_threshold = threshold + 0.09;
			float lit_factor = smoothstep(shade_threshold - 0.02, shade_threshold + 0.03, cloud_dens);
			vec3 c_col = mix(u_cloud_shade, u_cloud_lit, lit_factor);

			// Atenuación suave hacia el horizonte
			float alpha = cloud_mask * smoothstep(0.02, 0.14, d.y);
			sky_col = mix(sky_col, c_col, alpha);
		}
	}

	// 4. Suelo inferior si la cámara mira hacia abajo
	if (d.y < 0.0) {
		sky_col = mix(u_horizon_color * 0.7, vec3(0.18, 0.45, 0.18), smoothstep(0.0, -0.4, d.y));
	}

	COLOR = sky_col;
}
