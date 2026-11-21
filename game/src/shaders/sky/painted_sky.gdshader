shader_type sky;
// ==============================================================================
// SHADER DE CIELO, NUBES CÚMULO Y HORIZONTE DE PAINTED VALLEY
// Traducido fielmente de sky.js, clouds.js y backdrop.js (Three.js GLSL)
// Alineado con el eje frontal estándar de Godot (-Z)
// ==============================================================================

// Paleta celeste y solar (sky.js)
uniform vec3 u_zenith : source_color = vec3(0.035, 0.25, 0.62);
uniform vec3 u_mid : source_color = vec3(0.08, 0.39, 0.72);
uniform vec3 u_horizon : source_color = vec3(0.38, 0.7, 0.84);
uniform vec3 u_glow : source_color = vec3(0.5, 0.5, 0.45);
uniform vec3 u_sun_color : source_color = vec3(2.7, 2.55, 2.2);
uniform vec3 u_sun_dir = vec3(0.35, 0.75, -0.55);

// Paleta pictórica de nubes cúmulo (clouds.js)
uniform vec3 u_cloud_lit : source_color = vec3(1.24, 1.22, 1.16);
uniform vec3 u_cloud_mid : source_color = vec3(0.62, 0.74, 0.86);
uniform vec3 u_cloud_shade : source_color = vec3(0.37, 0.51, 0.70);
uniform vec3 u_cloud_under : source_color = vec3(0.30, 0.44, 0.64);
uniform vec3 u_cloud_haze : source_color = vec3(0.40, 0.67, 0.85);

// Parámetros de control de nubes
uniform float u_cloud_coverage : hint_range(0.0, 1.5) = 1.0;
uniform float u_cloud_scale : hint_range(0.5, 2.0) = 1.0;

// Paleta del horizonte de montañas (backdrop.js)
uniform bool u_show_mountains = false;
uniform vec3 u_mountain_rock : source_color = vec3(0.25, 0.35, 0.45);
uniform vec3 u_mountain_snow : source_color = vec3(1.10, 1.12, 1.18);
uniform vec3 u_foothills_green : source_color = vec3(0.18, 0.42, 0.18);

// ==============================================================================
// FUNCIONES DE RUIDO Y GEOMETRÍA ANALÍTICA
// ==============================================================================

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 x) {
	vec2 p = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(p);
	float b = hash21(p + vec2(1.0, 0.0));
	float c = hash21(p + vec2(0.0, 1.0));
	float d = hash21(p + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Proyección de Voronoi redondeado para protuberancias celulares (Lumps de clouds.js)
float voronoi_lump(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash21(i + g), hash21(i + g + 17.3));
			vec2 delta = g + o - f;
			float d = dot(delta, delta);
			if (d < best) {
				best = d;
			}
		}
	}
	return sqrt(max(0.0, 1.0 - best * 1.5));
}

// Cordilleras escarpadas (Ridged multifractal de backdrop.js)
float ridged(vec2 p) {
	float a = 0.0;
	float amp = 0.5;
	float w = 1.0;
	for (int i = 0; i < 5; i++) {
		float r = 1.0 - abs(2.0 * noise2(p) - 1.0);
		r *= r;
		a += r * amp * w;
		w = clamp(r * 1.7, 0.0, 1.0);
		amp *= 0.5;
		p = p * 2.08 + 3.7;
	}
	return a;
}

// Suavizado polinomial de mínimo (smin de clouds.js)
float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// ==============================================================================
// MAPA SDF DE NUBES CÚMULO (Cumulus layout de clouds.js)
// ==============================================================================

// Forma macroscópica de los cúmulos
float cumulus_base_sdf(vec2 p) {
	float d = 10.0;

	// 1. LA GRAN TORRE CÚMULO (Cumulus Tower principal detrás del Matterhorn)
	// Base en el = 0.10, elevándose hasta el = 0.85
	d = smin(d, length(p - vec2(0.12, 0.22)) - 0.24, 0.10);
	d = smin(d, length(p - vec2(0.08, 0.38)) - 0.26, 0.11);
	d = smin(d, length(p - vec2(0.04, 0.54)) - 0.24, 0.11);
	d = smin(d, length(p - vec2(-0.02, 0.68)) - 0.20, 0.10);
	d = smin(d, length(p - vec2(-0.04, 0.78)) - 0.14, 0.08);

	// Hombros y cabezas laterales de la torre
	d = smin(d, length(p - vec2(-0.16, 0.32)) - 0.20, 0.10);
	d = smin(d, length(p - vec2(-0.12, 0.48)) - 0.18, 0.10);
	d = smin(d, length(p - vec2(0.28, 0.32)) - 0.21, 0.10);
	d = smin(d, length(p - vec2(0.22, 0.48)) - 0.18, 0.10);

	// 2. CÚMULO MASIVO FLANCO IZQUIERDO (Oeste a az = -0.58)
	d = smin(d, length(p - vec2(-0.55, 0.24)) - 0.22, 0.10);
	d = smin(d, length(p - vec2(-0.64, 0.38)) - 0.21, 0.10);
	d = smin(d, length(p - vec2(-0.48, 0.36)) - 0.19, 0.10);
	d = smin(d, length(p - vec2(-0.58, 0.52)) - 0.16, 0.09);

	// 3. CÚMULO MASIVO FLANCO DERECHO (Este a az = +0.80)
	d = smin(d, length(p - vec2(0.78, 0.24)) - 0.22, 0.10);
	d = smin(d, length(p - vec2(0.86, 0.38)) - 0.21, 0.10);
	d = smin(d, length(p - vec2(0.70, 0.36)) - 0.19, 0.10);
	d = smin(d, length(p - vec2(0.80, 0.52)) - 0.16, 0.09);

	// 4. CÚMULOS DE BUEN TIEMPO DISPERSOS
	d = smin(d, length(p - vec2(-0.30, 0.18)) - 0.13, 0.08);
	d = smin(d, length(p - vec2(0.48, 0.19)) - 0.14, 0.08);

	// Base plana horizontal a el = 0.10 con ondulación suave
	float under = 0.10 - p.y + 0.006 * sin(p.x * 16.0);
	d = max(d, under);

	return d;
}

// Forma detallada con protuberancias cauliflower (billows de clouds.js)
float cumulus_detailed_sdf(vec2 p) {
	float d = cumulus_base_sdf(p);

	// Proyección de billows con tamaño orgánico de protuberancia
	vec2 b_uv = p * 6.5 * u_cloud_scale;
	float b1 = voronoi_lump(b_uv);
	float b2 = voronoi_lump(b_uv * 2.2 + 2.1);
	float billow = (0.55 - b1) * 0.045 + (0.55 - b2) * 0.020;
	d += billow;

	// Ajuste por cobertura global
	d += (1.0 - u_cloud_coverage) * 0.06;

	return d;
}

// ==============================================================================
// HORIZONTE DE MONTAÑAS Y BANCO DE NUBES BAJAS (backdrop.js)
// ==============================================================================

float mountain_profile(float az, out float is_matterhorn, out float is_lit) {
	// 1. Matterhorn Central alpino a az = -0.14 (-8°)
	float az_mat = -0.14;
	float d_mat = abs(az - az_mat);
	// Cumbre piramidal escarpada hasta el = 0.22
	float h_mat = max(0.0, 0.215 - d_mat * 1.15);
	// Aristas secundarias del macizo central
	h_mat += 0.015 * max(0.0, 1.0 - d_mat * 6.0) * (ridged(vec2(az * 20.0, 1.2)) - 0.5);

	// 2. Segundo gran pico alpino a la derecha a az = 0.40 (+23°)
	float az_p2 = 0.40;
	float d_p2 = abs(az - az_p2);
	float h_p2 = max(0.0, 0.155 - d_p2 * 0.95);

	// 3. Crestas alpinas secundarias (cordillera de fondo)
	float h_ridge = 0.068 + 0.042 * ridged(vec2(az * 6.5 + 3.0, 2.0));

	// 4. Colinas onduladas del primer plano (foothills)
	float h_hills = 0.045 + 0.015 * sin(az * 8.0 + 0.5) + 0.008 * sin(az * 22.0 + 2.1);

	float total_h = max(h_hills, max(h_ridge, max(h_mat, h_p2)));
	is_matterhorn = clamp(h_mat / max(total_h, 0.001), 0.0, 1.0);

	// Arista central que separa la ladera iluminada de la sombreada
	float side = az - az_mat;
	float sun_sign = u_sun_dir.x >= 0.0 ? 1.0 : -1.0;
	is_lit = smoothstep(-0.012, 0.012, -side * sun_sign);

	return total_h;
}

// Banco de nubes bajas a los pies de las montañas (bankAt de backdrop.js)
float mountain_cloud_bank(float az, float el) {
	// Se extiende entre el = 0.06 y 0.10 envolviendo el Matterhorn
	float dist = abs(el - 0.082);
	if (dist > 0.030) return 0.0;

	float in_bank = smoothstep(0.030, 0.010, dist);

	// Protuberancias redondeadas tipo billow
	float billow = voronoi_lump(vec2(az * 20.0, el * 35.0));
	in_bank *= smoothstep(0.30, 0.65, billow + 0.35);

	// Se concentra alrededor de los pies del macizo central
	float s = az - (-0.14);
	float spread = 1.0 - smoothstep(0.22, 0.48, abs(s));
	return in_bank * spread;
}

// ==============================================================================
// FUNCIÓN PRINCIPAL DEL SHADER
// ==============================================================================

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);

	// 1. GRADIENTE CELESTE ANALÍTICO (sky.js)
	vec3 sky_col = mix(u_horizon, u_mid, smoothstep(0.0, 0.28, pow(h, 0.75)));
	sky_col = mix(sky_col, u_zenith, smoothstep(0.15, 0.82, h));

	// Resplandor solar triple y disco solar nítido
	float sd = max(dot(d, normalize(u_sun_dir)), 0.0);
	vec3 sun_glow = u_glow * (pow(sd, 6.0) * 0.06 + pow(sd, 80.0) * 0.35 + pow(sd, 1200.0) * 1.5);
	vec3 sun_disk = u_sun_color * smoothstep(0.99988, 0.99996, sd) * 8.0;
	sky_col += sun_glow + sun_disk;

	// Ángulos esféricos alineados con -Z frontal de Godot
	float az = atan(d.x, -d.z); // 0 es directamente al frente (-Z)
	float el = asin(clamp(d.y, -1.0, 1.0)); // elevación vertical en radianes

	// 2. CÚMULOS DE NUBES VOLUMÉTRICAS ESTILIZADAS (clouds.js)
	if (el >= 0.09 && el <= 0.88) {
		vec2 ang = vec2(az, el);
		float c_dist = cumulus_detailed_sdf(ang);

		if (c_dist < 0.018) {
			// Normal convexa de esfera tridimensional (Puff 3D)
			float eps = 0.012;
			float d_dx = cumulus_base_sdf(ang + vec2(eps, 0.0));
			float d_dy = cumulus_base_sdf(ang + vec2(0.0, eps));
			vec2 grad = vec2(d_dx - cumulus_base_sdf(ang), d_dy - cumulus_base_sdf(ang)) / eps;

			// Profundidad dentro de la nube: 0 en el borde, 1 en el interior
			float depth = clamp(-c_dist / 0.18, 0.0, 1.0);
			float nz = sqrt(depth);
			vec2 nxy = normalize(grad + vec2(1e-5)) * sqrt(max(0.0, 1.0 - nz * nz));
			vec3 N = normalize(vec3(nxy.x, nxy.y, nz * 1.2));

			// Dirección hacia la luz solar con elevación pictórica
			vec3 L = normalize(vec3(u_sun_dir.x, u_sun_dir.y + 0.35, 0.60));
			float ndotl = dot(N, L);
			float light = ndotl * 0.5 + 0.5;

			// Sombreado pictórico cel-shaded limpio (clouds.js paint)
			vec3 in_shade = mix(u_cloud_shade, u_cloud_mid, smoothstep(0.20, 0.65, light));
			vec3 c_col = mix(in_shade, u_cloud_lit, smoothstep(0.50, 0.55, light));

			// Base horizontal plana más oscura (cloud_under)
			c_col = mix(u_cloud_under, c_col, smoothstep(0.10, 0.16, el));

			// Resplandor translúcido en el borde apuntando al sol
			float edge_glow = pow(sd, 30.0) * 0.35 * smoothstep(0.018, -0.01, c_dist);
			c_col += u_glow * edge_glow;

			// Mezcla suave con el cielo (anti-aliasing)
			float alpha = smoothstep(0.009, -0.005, c_dist);
			sky_col = mix(sky_col, c_col, alpha);
		}
	}

	// 3. CORDILLERA DE MONTAÑAS Y COLINAS DEL HORIZONTE (backdrop.js)
	if (u_show_mountains && el >= -0.01 && el <= 0.26) {
		float is_mat = 0.0;
		float is_lit = 0.0;
		float m_height = mountain_profile(az, is_mat, is_lit);

		if (el < m_height) {
			// Estrías y canalizos rocosos de montaña alpina
			float crags = abs(noise2(vec2(az * 32.0, el * 22.0)) - 0.5) * 2.0;
			float gully = noise2(vec2(az * 38.0 + el * 8.0, el * 14.0));

			// Paleta de roca en ladera iluminada y ladera sombreada
			vec3 rock_lit = u_mountain_rock * 1.35 + vec3(0.09, 0.06, 0.0);
			vec3 rock_shade = u_mountain_rock * 0.58 + vec3(0.0, 0.02, 0.08);
			vec3 rock_col = mix(rock_shade, rock_lit, is_lit);
			rock_col *= (0.85 + 0.30 * crags);

			// Paleta de nieve en cumbres y canalizos
			float snow_altitude = smoothstep(0.125, 0.195, el);
			float snow_gully = smoothstep(0.42, 0.68, gully) * smoothstep(0.070, 0.14, el);
			float has_snow = clamp((snow_altitude + snow_gully * 0.80) * (0.40 + 0.60 * is_mat), 0.0, 1.0);

			vec3 snow_lit = u_mountain_snow * 1.10;
			vec3 snow_shade = mix(u_mountain_snow * 0.60, u_cloud_shade, 0.52);
			vec3 snow_col = mix(snow_shade, snow_lit, is_lit);

			vec3 m_col = mix(rock_col, snow_col, has_snow);

			// Colinas verdes en la parte baja (foothills)
			float foot_t = 1.0 - smoothstep(0.015, 0.052, el);
			m_col = mix(m_col, u_foothills_green, foot_t * 0.92);

			// Bruma atmosférica con la distancia (perspectiva aérea)
			vec3 haze_col = mix(u_horizon, u_cloud_haze, 0.35);
			float haze_factor = clamp(exp(-el * 14.0) * 0.36, 0.0, 0.70);
			m_col = mix(m_col, haze_col, haze_factor);

			// Borde superior nítido de la cordillera
			float m_alpha = smoothstep(m_height, m_height - 0.002, el);
			sky_col = mix(sky_col, m_col, m_alpha);
		}

		// 4. BANCO DE NUBES BAJAS A LOS PIES DE LA CORDILLERA (bankAt de backdrop.js)
		float bank = mountain_cloud_bank(az, el);
		if (bank > 0.02) {
			vec3 bank_col = mix(u_cloud_shade, u_cloud_lit, smoothstep(0.065, 0.095, el));
			float b_alpha = bank * 0.94;
			sky_col = mix(sky_col, bank_col, b_alpha);
		}
	}

	// 5. PRADERA VERDE DEL VALLE BAJO EL HORIZONTE
	if (d.y < 0.0) {
		vec3 meadow_col = mix(u_foothills_green, vec3(0.22, 0.52, 0.18), smoothstep(0.0, -0.45, d.y));
		meadow_col *= 0.94 + 0.12 * sin(az * 3.5 + d.y * 5.0);
		sky_col = mix(sky_col, meadow_col, smoothstep(0.0, -0.015, d.y));
	}

	COLOR = sky_col;
}
