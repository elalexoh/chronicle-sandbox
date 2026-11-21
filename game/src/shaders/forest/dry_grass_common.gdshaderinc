// Funciones y uniforms compartidos para parches explícitos de pasto seco en espacio mundial (XZ).
// Incluido por ground_shader.gdshader y grass_billboard.gdshader para garantizar coherencia 1:1.

uniform bool u_dry_enabled = true;
uniform float u_dry_quantize_steps : hint_range(0.0, 16.0, 1.0) = 0.0;

uniform int u_dry_patches_count = 0;
uniform vec4 u_dry_patches[16];       // xy = posición mundo XZ, z = radio, w = intensidad
uniform float u_dry_patch_softness[16];

float compute_dryness(vec2 world_xz) {
	if (!u_dry_enabled || u_dry_patches_count <= 0) {
		return 0.0;
	}

	float dryness = 0.0;
	int count = clamp(u_dry_patches_count, 0, 16);
	for (int i = 0; i < 16; i++) {
		if (i >= count) {
			break;
		}
		float radius = u_dry_patches[i].z;
		float intensity = u_dry_patches[i].w;
		if (radius > 0.001 && intensity > 0.001) {
			float dist = distance(world_xz, u_dry_patches[i].xy);
			if (dist < radius) {
				float soft_width = max(clamp(u_dry_patch_softness[i], 0.001, 1.0) * radius, 0.001);
				float inner_edge = clamp(radius - soft_width, 0.0, radius - 0.001);
				float linear_t = clamp((dist - inner_edge) / max(radius - inner_edge, 0.001), 0.0, 1.0);
				float smooth_t = linear_t * linear_t * (3.0 - 2.0 * linear_t);
				float patch_factor = (1.0 - smooth_t) * (1.0 - smooth_t * 0.25) * clamp(intensity, 0.0, 1.0);
				dryness = max(dryness, clamp(patch_factor, 0.0, 1.0));
			}
		}
	}

	// Cuantización opcional estilo retro NDS
	if (u_dry_quantize_steps >= 2.0) {
		dryness = floor(dryness * u_dry_quantize_steps + 0.5) / u_dry_quantize_steps;
	}

	return clamp(dryness, 0.0, 1.0);
}
