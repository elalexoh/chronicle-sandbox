shader_type spatial;
render_mode cull_back;

// Shader de Pasto Billboard con Viento y Sombreado Cel/Pixel Art
// Basado fielmente en el estándar de 3D Pixel Art Vegetation Tutorial (Godot 4.5/4.7)

uniform float wind_scale = 0.025;
uniform float wind_speed = 0.075;
uniform float wind_strength = 0.4;
uniform vec3 wind_direction = vec3(0.0, 0.0, 1.0);
uniform sampler2D wind_noise : filter_linear_mipmap, repeat_enable;

uniform vec4 grass_color : source_color = vec4(0.12, 0.58, 0.18, 1.0);
uniform sampler2D grass_alpha : source_color;
uniform float grass_bend_amount = 1.0;
uniform float sway_back : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float light_steps = 3.0;

varying vec3 node_pos_view;
varying vec3 node_pos_world;

vec4 calculate_wind(vec4 uv, float speed, vec3 rotate_direction, float uv_scale, float mip_level) {
	// Desplazamiento por scrolling de ruido
	vec3 noise_texture = textureLod(wind_noise, (uv.xz * uv_scale) - (speed * wind_direction.xz), mip_level).rgb;
	noise_texture = noise_texture * (1.0 + sway_back) - sway_back;

	return vec4((noise_texture * rotate_direction), 0.0);
}

void vertex() {
	node_pos_view = NODE_POSITION_VIEW;
	node_pos_world = NODE_POSITION_WORLD;

	// Animación de Viento
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float speed = TIME * wind_speed;
	float displace_amount = wind_strength * grass_bend_amount;

	vec4 direction = normalize(VIEW_MATRIX * vec4(wind_direction, 0.0));
	vec4 displace = calculate_wind(world_pos, speed, direction.xyz, wind_scale, 2.0);
	float uv_mask = 1.0 - UV.y;
	displace *= displace_amount * uv_mask;

	// Billboard cilíndrico / en Y hacia la cámara
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
			vec4(0.0, 1.0, 0.0, 0.0),
			vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
			MODEL_MATRIX[3]);

	// Mantener escala del modelo
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	VERTEX += displace.rgb;
}

void fragment() {
	// Variación sutil de color por posición en mundo
	float noise = texture(wind_noise, node_pos_world.xz * 0.04).r;
	noise = (noise + 2.5) / 3.5;
	noise = ceil(noise * 5.0) / 5.0;

	ALBEDO = grass_color.rgb * noise;
	ALPHA = texture(grass_alpha, UV).r;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	SPECULAR = 0.0;
	ROUGHNESS = 0.0;
	LIGHT_VERTEX = node_pos_view;
}

void light() {
	// Difusa escalonada suave
	float light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += light * (LIGHT_COLOR / PI) * ATTENUATION;
}
