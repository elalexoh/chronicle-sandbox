shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_disabled;

// Shader Painterly para Personajes (estilo Gouache / Acuarela con Normal Map de Pinceladas)
// Perturba las normales mediante un mapa de pinceladas tileable y aplica bandas cel-shaded
// con hue-shifting cálido entre sombra y luz.

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_texture = false;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D brush_normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_brush_normal = true;
uniform float brush_scale : hint_range(0.1, 16.0, 0.1) = 2.4;
uniform float normal_strength : hint_range(0.0, 5.0, 0.05) = 2.4;
uniform float paint_variation : hint_range(0.0, 1.0, 0.02) = 0.25;

uniform vec4 shadow_tint : source_color = vec4(0.58, 0.48, 0.70, 1.0);
uniform vec4 lit_tint : source_color = vec4(1.06, 1.02, 0.95, 1.0);

varying float v_brush_var;

void fragment() {
	vec4 base = albedo_color * tint_color;
	if (use_albedo_texture) {
		base *= texture(albedo_texture, UV);
	}

	v_brush_var = 0.0;
	if (use_brush_normal) {
		vec3 brush = texture(brush_normal_map, UV * brush_scale).rgb;
		NORMAL_MAP = brush;
		NORMAL_MAP_DEPTH = normal_strength;
		v_brush_var = clamp((brush.g - 0.5) * 4.0 * paint_variation, -0.35, 0.35);
	}

	ALBEDO = clamp(base.rgb * (1.0 + v_brush_var), vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.95;
	EMISSION = vec3(1.0) * damage_flash;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel_band = smoothstep(-0.12, 0.58, ndotl + v_brush_var * 0.35);
	vec3 tone_tint = mix(shadow_tint.rgb, lit_tint.rgb, cel_band);
	DIFFUSE_LIGHT += ALBEDO * tone_tint * LIGHT_COLOR * ATTENUATION;
}
