shader_type spatial;
render_mode specular_disabled;

uniform vec4 ground_color : source_color;
uniform float outline_mask = 1.0;

// Parámetros de interacción mágica multianillo
uniform int u_magic_rings_count = 0;
uniform vec4 u_magic_rings_pos[4];   // xyz = posición mundo, w = radio
uniform vec4 u_magic_rings_color[4]; // rgb = color elemental, a = intensidad

varying vec4 world_pos;

void vertex() {
	world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 base_color = ground_color.rgb;

	// Anillo perimetral e iluminación en la superficie del suelo
	vec3 ring_glow_accum = vec3(0.0);
	float ring_blend_strength = 0.0;
	if (u_magic_rings_count > 0) {
		for (int i = 0; i < 4; i++) {
			if (i >= u_magic_rings_count) {
				break;
			}
			float r_dist = distance(world_pos.xz, u_magic_rings_pos[i].xz);
			float r_rad = u_magic_rings_pos[i].w;
			if (r_rad > 0.01 && r_dist < (r_rad + 0.35)) {
				float intensity = u_magic_rings_color[i].a;
				vec3 elem_color = u_magic_rings_color[i].rgb;

				// Borde del anillo en el suelo
				float edge_dist = abs(r_dist - r_rad);
				float ring_edge = smoothstep(0.24, 0.02, edge_dist);

				// Tinte sutil en el suelo interior
				float inner_factor = (r_dist < r_rad) ? (1.0 - (r_dist / r_rad) * 0.4) : 0.0;

				float total_blend = clamp((ring_edge * 1.8 + inner_factor * 0.5) * intensity, 0.0, 1.5);
				ring_glow_accum += elem_color * total_blend;
				ring_blend_strength = max(ring_blend_strength, clamp((ring_edge * 1.0 + inner_factor * 0.6) * intensity, 0.0, 1.0));
			}
		}
	}

	ALBEDO = mix(base_color, ring_glow_accum, clamp(ring_blend_strength * 0.85, 0.0, 0.90));
	EMISSION = ring_glow_accum * 0.50;
	SPECULAR = 0.0;
	ROUGHNESS = outline_mask;
}

void light() {
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}
