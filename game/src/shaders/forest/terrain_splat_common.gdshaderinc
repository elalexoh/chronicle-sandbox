// Funciones y uniforms globales compartidos para el Splatmap de terreno (Estilo Tiny Glade / NDS).
// Incluido por ground_shader.gdshader y grass_billboard.gdshader.

global uniform sampler2D terrain_splatmap : filter_linear, repeat_disable;
global uniform vec4 terrain_splat_bounds;         // xy = origen XZ, zw = tamaño XZ
global uniform float terrain_splat_enabled;       // 0.0 = desactivado, 1.0 = activo
global uniform float terrain_splat_noise_scale;
global uniform float terrain_splat_noise_strength;
global uniform float terrain_splat_edge_softness;
global uniform float terrain_splat_pixel_steps;   // 0.0 = orgánico suave, >= 2.0 = cuantizado NDS

float _splat_hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float _splat_value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = _splat_hash21(i);
	float b = _splat_hash21(i + vec2(1.0, 0.0));
	float c = _splat_hash21(i + vec2(0.0, 1.0));
	float d = _splat_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _shape_splat_channel(float raw_val, float noise_offset) {
	if (raw_val <= 0.001) {
		return 0.0;
	}
	float edge_presence = smoothstep(0.0, 0.20, raw_val) * (1.0 - smoothstep(0.85, 1.0, raw_val));
	float perturbed = clamp(raw_val + noise_offset * edge_presence, 0.0, 1.0);
	float half_soft = max(terrain_splat_edge_softness, 0.01);
	float shaped = smoothstep(0.5 - half_soft, 0.5 + half_soft, perturbed);
	if (terrain_splat_pixel_steps >= 2.0) {
		shaped = floor(shaped * terrain_splat_pixel_steps + 0.5) / terrain_splat_pixel_steps;
	}
	return clamp(shaped, 0.0, 1.0);
}

vec4 sample_terrain_splat(vec2 world_xz) {
	if (terrain_splat_enabled < 0.5 || terrain_splat_bounds.z <= 0.001 || terrain_splat_bounds.w <= 0.001) {
		return vec4(0.0);
	}
	vec2 uv = (world_xz - terrain_splat_bounds.xy) / terrain_splat_bounds.zw;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	vec4 raw = textureLod(terrain_splatmap, uv, 0.0);
	float n = (_splat_value_noise(world_xz * max(terrain_splat_noise_scale, 0.001)) - 0.5) * terrain_splat_noise_strength;
	return vec4(
		_shape_splat_channel(raw.r, n),
		_shape_splat_channel(raw.g, n),
		_shape_splat_channel(raw.b, n),
		_shape_splat_channel(raw.a, n)
	);
}

float compute_splat_grass_scale(vec4 splat) {
	float suppress = clamp(splat.r + splat.g + splat.a, 0.0, 1.0);
	return 1.0 - smoothstep(0.10, 0.62, suppress);
}
