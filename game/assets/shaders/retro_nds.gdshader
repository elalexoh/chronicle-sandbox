shader_type spatial;
render_mode vertex_lighting, cull_back, specular_disabled;

// Shader Retro Nintendo DS (FFCC: Ring of Fates / Echoes of Time)
// Iluminación por vértices (Gouraud), filtrado Nearest estricto y cuantización RGB555.
// Sin vertex jitter de PS1 para conservar la estabilidad geométrica de la DS.

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform bool use_albedo_texture = false;
uniform float color_steps : hint_range(8.0, 64.0, 1.0) = 32.0; // 32 niveles por canal = RGB555 (15-bit NDS)
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 base = albedo_color;
	if (use_albedo_texture) {
		base *= texture(albedo_texture, UV);
	}
	vec3 quantized = clamp(floor(base.rgb * color_steps + 0.5) / color_steps, vec3(0.0), vec3(1.0));
	ALBEDO = mix(quantized, vec3(1.0), damage_flash);
	EMISSION = vec3(1.0) * damage_flash * 0.75;
	ROUGHNESS = roughness_value;
}
