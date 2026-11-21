shader_type canvas_item;
// Shader original de Modular Transitions (Binbun) optimizado para Godot 4.x.
// Permite transiciones impulsadas por texturas de gradiente, máscaras de forma y ruido.

uniform vec4 base_color : source_color = vec4(0.04, 0.05, 0.08, 1.0);
uniform vec2 node_resolution = vec2(1280.0, 720.0);

uniform float factor : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float width : hint_range(0.01, 1.0, 0.01) = 0.4;

group_uniforms gradient;
uniform sampler2D gradient_texture : hint_default_white;
uniform bool gradient_fixed = false;

group_uniforms shape;
uniform sampler2D shape_texture : hint_default_black;
uniform bool use_shape_texture = false;
uniform float shape_tiling = 24.0;
uniform float shape_rotation = 0.0;
uniform vec2 shape_scroll = vec2(0.0);
uniform float shape_feathering : hint_range(0.0, 1.0, 0.01) = 0.00;
uniform float shape_threshold : hint_range(0.0, 2.0, 0.01) = 1.0;

float sample_gradient(vec2 uv, vec2 fixed_uv, bool fixed) {
	if (fixed) {
		return texture(gradient_texture, fixed_uv).r;
	}
	return texture(gradient_texture, uv).r;
}

vec2 rotate_uv(vec2 uv, vec2 pivot, float angle_rad) {
	mat2 rot = mat2(vec2(sin(angle_rad), -cos(angle_rad)), vec2(cos(angle_rad), sin(angle_rad)));
	return (uv - pivot) * rot + pivot;
}

void fragment() {
	if (factor <= 0.0001) {
		COLOR = vec4(0.0);
	} else if (factor >= 0.9999) {
		COLOR = base_color;
	} else {
		float progress = mix(-width, 1.0, factor);
		float aspect = node_resolution.y / max(node_resolution.x, 1.0);
		vec2 aspect_uv = ((UV - vec2(0.0, 0.5)) * vec2(1.0, aspect)) + vec2(0.0, 0.5);

		float value = clamp((sample_gradient(UV, aspect_uv, gradient_fixed) - progress) / max(width, 0.001), 0.0, 1.0);

		if (!use_shape_texture) {
			COLOR = vec4(base_color.rgb, (1.0 - value) * base_color.a);
		} else {
			vec2 tiled_uv = rotate_uv(mod((aspect_uv + vec2(TIME) * shape_scroll) * shape_tiling, 1.0), vec2(0.5), radians(shape_rotation));
			float shape_value = 1.0 - texture(shape_texture, tiled_uv).r;
			shape_value = mix(shape_feathering * 0.5, 1.0 - shape_feathering * 0.5, shape_value);
			float shaped_gradient = smoothstep(value - (shape_feathering * 0.5), value + (shape_feathering * 0.5), shape_threshold - shape_value);
			COLOR = vec4(base_color.rgb, shaped_gradient * base_color.a);
		}
	}
}
