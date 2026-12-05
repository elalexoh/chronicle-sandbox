shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform vec4 ground_color : source_color;
uniform vec4 dry_ground_color : source_color = vec4(0.56, 0.50, 0.19, 1.0);
uniform vec4 dirt_road_color : source_color = vec4(0.49, 0.36, 0.22, 1.0);
uniform vec4 stone_path_color : source_color = vec4(0.48, 0.50, 0.54, 1.0);
uniform vec4 sand_shore_color : source_color = vec4(0.80, 0.72, 0.48, 1.0);
uniform float outline_mask = 1.0;

#include "res://src/shaders/forest/dry_grass_common.gdshaderinc"
#include "res://src/shaders/forest/terrain_splat_common.gdshaderinc"

// Parámetros de interacción mágica multianillo
uniform int u_magic_rings_count = 0;
uniform vec4 u_magic_rings_pos[4];   // xyz = posición mundo, w = radio
uniform vec4 u_magic_rings_color[4]; // rgb = color elemental, a = intensidad

varying vec4 world_pos;

void vertex() {
	world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec4 splat = sample_terrain_splat(world_pos.xz);
	float dryness = max(compute_dryness(world_pos.xz), splat.b);
	vec3 base_color = mix(ground_color.rgb, dry_ground_color.rgb, dryness);
	base_color = mix(base_color, dirt_road_color.rgb, splat.r);
	base_color = mix(base_color, stone_path_color.rgb, splat.g);
	base_color = mix(base_color, sand_shore_color.rgb, splat.a);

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

	vec3 world_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (world_n.y < 0.0) {
		NORMAL = -NORMAL;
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
