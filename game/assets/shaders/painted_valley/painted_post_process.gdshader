shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

// Shader de Post-Proceso Pictórico 3D (Painted Valley):
// En Godot 4, 'spatial' tiene acceso simultáneo a 'hint_screen_texture' y 'hint_depth_texture'.
// Se proyecta mediante un Quad de pantalla completa frente a la cámara o en el pipeline de render.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

uniform bool u_enabled = true;
uniform float u_paint_strength : hint_range(0.0, 2.0) = 2.0;
uniform float u_ink_strength : hint_range(0.0, 1.0) = 0.92;
uniform vec3 u_ink_tint : source_color = vec3(0.2, 0.14, 0.15);
uniform float u_vignette : hint_range(0.0, 1.0) = 0.14;
uniform float u_exposure : hint_range(0.2, 2.5) = 1.05;

void vertex() {
	// Fullscreen quad en espacio de corte (clip space)
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 sample_hdr(vec2 uv) {
	return texture(screen_texture, uv).rgb;
}

vec3 painted_kuwahara(vec2 uv, vec2 texel) {
	float raw_depth = texture(depth_texture, uv).r;
	// Profundidad aproximada (Godot reverse-Z / NDC)
	float away = 0.12 / max(1.0 - raw_depth, 1e-5);

	int r = int(u_paint_strength);
	if (r < 1) {
		return sample_hdr(uv);
	}
	// Radio adaptable: más fino cerca para preservar briznas, más ancho a media distancia
	if (away < 16.0 || away > 140.0) {
		r = 1;
	}

	vec3 m[4];
	vec3 s[4];
	for (int k = 0; k < 4; k++) {
		m[k] = vec3(0.0);
		s[k] = vec3(0.0);
	}

	for (int j = -r; j <= r; j++) {
		for (int i = -r; i <= r; i++) {
			vec2 offset = vec2(float(i), float(j)) * texel;
			vec3 c = sample_hdr(uv + offset);
			// Normalización perceptual temporal para estabilidad de varianza
			c = c / (1.0 + c);
			vec3 cc = c * c;

			if (i <= 0 && j <= 0) { m[0] += c; s[0] += cc; }
			if (i >= 0 && j <= 0) { m[1] += c; s[1] += cc; }
			if (i <= 0 && j >= 0) { m[2] += c; s[2] += cc; }
			if (i >= 0 && j >= 0) { m[3] += c; s[3] += cc; }
		}
	}

	float n = float((r + 1) * (r + 1));
	vec3 sum = vec3(0.0);
	float total = 0.0;

	for (int k = 0; k < 4; k++) {
		vec3 mean = m[k] / n;
		vec3 variance = abs(s[k] / n - mean * mean);
		float v = variance.r + variance.g + variance.b;
		// Ponderación de varianza mínima (el sector más tranquilo domina suavemente)
		float w = 1.0 / (1e-7 + v * v * v * v * 1e12);
		sum += mean * w;
		total += w;
	}

	vec3 out_col = sum / max(total, 1e-6);
	return out_col / max(vec3(1.0) - min(out_col, vec3(0.985)), vec3(0.001));
}

float ink_at(vec2 uv, vec2 texel) {
	float a = texture(screen_texture, uv).a;
	float da = texture(depth_texture, uv).r;
	vec2 w = texel * max(1.0, 1.0 / (texel.y * 1080.0));
	float edge = 0.0;

	for (int k = 0; k < 4; k++) {
		vec2 offset = (k == 0) ? vec2(1.0, 0.0) : ((k == 1) ? vec2(-1.0, 0.0) : ((k == 2) ? vec2(0.0, 1.0) : vec2(0.0, -1.0)));
		vec2 neighbor_uv = uv + offset * w;
		float b = texture(screen_texture, neighbor_uv).a;

		// Si ambos pixeles pertenecen al fondo inanimado (alpha >= 0.23), no hay tinta
		if (min(a, b) >= 0.23) {
			continue;
		}

		// Respetar el Depth Buffer: si una brizna de hierba (b >= 0.23) está delante del personaje, no dibujar borde
		float db = texture(depth_texture, neighbor_uv).r;
		if (max(a, b) >= 0.23 && (a < b ? db < da : da < db)) {
			continue;
		}

		edge = max(edge, abs(a - b));
	}

	return smoothstep(0.008, 0.025, edge);
}

void fragment() {
	if (!u_enabled) {
		ALBEDO = texture(screen_texture, SCREEN_UV).rgb;
	} else {
		vec2 uv = SCREEN_UV;
		vec2 texel = (VIEWPORT_SIZE.x > 0.0 && VIEWPORT_SIZE.y > 0.0) ? (vec2(1.0) / VIEWPORT_SIZE) : vec2(0.001);

		// 1. Base pintada Kuwahara
		vec3 c = (u_paint_strength > 0.0) ? painted_kuwahara(uv, texel) : sample_hdr(uv);

		// 2. Trazo de entintado orgánico (ink line)
		float ink = ink_at(uv, texel) * u_ink_strength;
		c = mix(c, min(c, vec3(1.2)) * u_ink_tint, ink);

		// 3. Viñeteado suave
		vec2 d = uv - vec2(0.5);
		c *= 1.0 - u_vignette * dot(d, d) * 1.6;

		// 4. Exposición y curva tonal de pintor
		c *= u_exposure;
		vec3 hi = max(c - vec3(0.62), vec3(0.0));
		c = min(c, vec3(0.62)) + vec3(0.38) * (vec3(1.0) - exp(-hi / 0.38));

		// Realce sutil de saturación gouache
		float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c = max(mix(vec3(luma), c, 1.06), vec3(0.0));

		// 5. Micro-dithering para evitar bandas en gradientes suaves
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		c += (dither - 0.5) / 255.0;

		ALBEDO = c;
	}
}
