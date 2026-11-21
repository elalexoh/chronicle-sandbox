shader_type spatial;
render_mode cull_back;

global uniform float wind_scale;
global uniform float wind_speed;
global uniform float wind_strength;
global uniform vec3 wind_direction;
global uniform sampler2D wind_noise : filter_linear_mipmap;

uniform vec4 grass_color : source_color;
uniform vec4 dry_grass_color : source_color = vec4(0.66, 0.58, 0.21, 1.0);
uniform sampler2D grass_alpha : source_color;

#include "res://src/shaders/forest/dry_grass_common.gdshaderinc"
#include "res://src/shaders/forest/terrain_splat_common.gdshaderinc"
uniform float grass_bend_amount = 1.0;
uniform float sway_back : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float light_steps = 3.0;

uniform vec3 u_flatten_ring_pos = vec3(9999.0);
uniform float u_flatten_ring_radius = 2.0;
uniform float u_flatten_strength = 0.0;

// Parámetros de interacción mágica multianillo (Activo + Fijados)
uniform int u_magic_rings_count = 0;
uniform vec4 u_magic_rings_pos[4];   // xyz = posición mundo, w = radio
uniform vec4 u_magic_rings_color[4]; // rgb = color elemental, a = intensidad de resplandor

// Onda de choque de viento por detonación mágica
uniform vec3 u_shockwave_pos = vec3(9999.0);
uniform float u_shockwave_radius = 0.0;
uniform float u_shockwave_strength = 0.0;

varying vec3 node_pos_view;
varying vec3 node_pos_world;
varying vec3 v_world_pos;

vec4 CalculateWind(vec4 uv, float speed, vec3 rotate_direction, float uv_scale, float mip_level){

	// Scrolling Wind Noise
	vec3 noise_texture = textureLod(wind_noise, (uv.xz * uv_scale) - (speed * wind_direction.xz), mip_level).rgb;
	noise_texture = noise_texture * (1. + sway_back) - sway_back;

	// Vertex Displacement
	vec4 displace = vec4((noise_texture * rotate_direction) , 0.0);
	return displace;
}

void vertex() {
	// Varyings
	node_pos_view = NODE_POSITION_VIEW;
	node_pos_world = NODE_POSITION_WORLD;

	// Wind Animation
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float speed = TIME * wind_speed;
	float displace_ammount = wind_strength * grass_bend_amount;
	
	vec4 direction = normalize(VIEW_MATRIX * vec4(wind_direction, 0.0)); //rotate the billboard in the direction of the wind
	//vec3 direction = vec3(1.0, 0.0, 0.0); //rotate the billboard sideways to the camera

	vec4 displace = CalculateWind(world_pos, speed, direction.xyz, wind_scale, 2.0);
	float uv_mask = 1. - UV.y;
	displace *= displace_ammount * uv_mask;

	// Billboard
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
			vec4(0.0, 1.0, 0.0, 0.0),
			vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
			MODEL_MATRIX[3]);

	// Billboard Keep Scale: Enabled
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	VERTEX += displace.rgb;
	v_world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 v_splat = sample_terrain_splat(v_world_pos.xz);
	float splat_grass_scale = compute_splat_grass_scale(v_splat);
	if (splat_grass_scale <= 0.01) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX *= splat_grass_scale;
	}

	// Interacción mágica multianillo sutil (Activo + Fijados)
	if (u_magic_rings_count > 0) {
		for (int i = 0; i < 4; i++) {
			if (i >= u_magic_rings_count) {
				break;
			}
			float r_dist = distance(world_pos.xz, u_magic_rings_pos[i].xz);
			float r_rad = u_magic_rings_pos[i].w;
			if (r_rad > 0.01 && r_dist < r_rad) {
				float factor = (1.0 - (r_dist / r_rad)) * uv_mask;
				vec2 push_dir = (r_dist > 0.001) ? normalize(world_pos.xz - u_magic_rings_pos[i].xz) : vec2(0.0, 1.0);
				VERTEX.y -= factor * 0.18;
				VERTEX.xz += push_dir * factor * 0.15;
			}
		}
	} else if (u_flatten_strength > 0.0 && u_flatten_ring_radius > 0.0) {
		float dist = distance(world_pos.xz, u_flatten_ring_pos.xz);
		if (dist < u_flatten_ring_radius) {
			float factor = (1.0 - (dist / u_flatten_ring_radius)) * uv_mask;
			vec2 push_dir = (dist > 0.001) ? normalize(world_pos.xz - u_flatten_ring_pos.xz) : vec2(0.0, 1.0);
			VERTEX.y -= factor * 0.18 * u_flatten_strength;
			VERTEX.xz += push_dir * factor * 0.15 * u_flatten_strength;
		}
	}

	// Onda de choque de viento expansiva tras detonación mágica
	if (u_shockwave_strength > 0.0) {
		float sw_dist = distance(world_pos.xz, u_shockwave_pos.xz);
		float sw_edge = abs(sw_dist - u_shockwave_radius);
		if (sw_edge < 1.4) {
			float sw_factor = (1.0 - (sw_edge / 1.4)) * uv_mask * u_shockwave_strength;
			vec2 sw_push = (sw_dist > 0.001) ? normalize(world_pos.xz - u_shockwave_pos.xz) : vec2(0.0, 1.0);
			VERTEX.y -= sw_factor * 0.40;
			VERTEX.xz += sw_push * sw_factor * 0.60;
		}
	}
}

void fragment() {
	// Color Variation
	float noise = texture(wind_noise, node_pos_world.xz * 0.04).r;
	noise = (noise + 2.5) / 3.5;
	noise = ceil(noise * 5.0) / 5.0;

	vec4 f_splat = sample_terrain_splat(v_world_pos.xz);
	if (compute_splat_grass_scale(f_splat) <= 0.01) {
		discard;
	}
	float dryness = max(compute_dryness(v_world_pos.xz), f_splat.b);
	vec3 tinted_grass = mix(grass_color.rgb, dry_grass_color.rgb, dryness);
	vec3 base_color = tinted_grass * noise;

	// Resplandor y tinte elemental en las puntas de la hierba + Anillo perimetral luminoso
	vec3 ring_glow_accum = vec3(0.0);
	float ring_blend_strength = 0.0;
	if (u_magic_rings_count > 0) {
		float tip_mask = 1.0 - UV.y;
		for (int i = 0; i < 4; i++) {
			if (i >= u_magic_rings_count) {
				break;
			}
			float r_dist = distance(v_world_pos.xz, u_magic_rings_pos[i].xz);
			float r_rad = u_magic_rings_pos[i].w;
			if (r_rad > 0.01 && r_dist < (r_rad + 0.35)) {
				float intensity = u_magic_rings_color[i].a;
				vec3 elem_color = u_magic_rings_color[i].rgb;

				// 1. Anillo Perimetral de Delimitación (borde nítido y brillante)
				float edge_dist = abs(r_dist - r_rad);
				float ring_edge = smoothstep(0.24, 0.02, edge_dist);

				// 2. Coloración interior del área de impacto
				float inner_factor = (r_dist < r_rad) ? (1.0 - (r_dist / r_rad) * 0.35) : 0.0;

				// Contribución de color: resplandor en el borde + tinte intenso en el cuerpo/puntas
				float edge_contrib = ring_edge * 2.2 * (0.5 + tip_mask * 0.5);
				float inner_contrib = inner_factor * (0.65 + tip_mask * 0.75);
				float total_blend = clamp((edge_contrib + inner_contrib) * intensity, 0.0, 1.5);

				ring_glow_accum += elem_color * total_blend;
				ring_blend_strength = max(ring_blend_strength, clamp((ring_edge * 1.2 + inner_factor * 0.90) * intensity, 0.0, 1.0));
			}
		}
	}

	ALBEDO = mix(base_color, ring_glow_accum, clamp(ring_blend_strength * 0.92, 0.0, 0.95));
	EMISSION = ring_glow_accum * 0.65;
	ALPHA = texture(grass_alpha, UV).r;
	ALPHA_SCISSOR_THRESHOLD = 0.75;

	SPECULAR = 0.0;
	ROUGHNESS = 0.0; // roughness is being u	sed as a mask for the outline
	LIGHT_VERTEX = node_pos_view; // shade the entire mesh based on the object position(pivot) instead of the pixel position
}

void light(){
	//Diffuse lighting
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}