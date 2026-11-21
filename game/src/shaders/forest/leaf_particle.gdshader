shader_type spatial;
render_mode blend_mix, cull_disabled, specular_disabled, depth_draw_never;

uniform vec4 albedo : source_color = vec4(0.365, 0.659, 0.176, 1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform float specular : hint_range(0.0, 1.0, 0.01) = 0.0;

uniform vec3 uv1_scale = vec3(1.0, 1.0, 1.0);
uniform vec3 uv1_offset = vec3(0.0, 0.0, 0.0);

varying vec4 world_pos;

void vertex() {
	world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	UV = UV * uv1_scale.xy + uv1_offset.xy;

	// Rotate on X axis
	VERTEX = mix(VERTEX, VERTEX * sin(TIME * COLOR.b * 10.0) * 1.5, vec3(0.0, 0.0, 1.0));

	// Vortex
	VERTEX += (sin(TIME * 0.25) + cos(TIME * 0.5)) * COLOR.b;
}

void fragment() {
	vec2 base_uv = UV;
	vec4 albedo_tex = texture(texture_albedo, base_uv);
	albedo_tex *= COLOR;
	ALBEDO = albedo.rgb * albedo_tex.rgb;
	SPECULAR = specular;
	ROUGHNESS = 0.0;
	ALPHA *= albedo.a * albedo_tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
}

void light() {
	float light = clamp(dot(NORMAL, LIGHT), 0.5, 1.0);
	DIFFUSE_LIGHT += light * LIGHT_COLOR * ATTENUATION;
}
