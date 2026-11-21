shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, cull_back;

// Shader de Oclusión / Silueta X-Ray para Personaje (Spec 56)
// Proyecta una silueta tintada translúcida o sólida cuando el personaje queda oculto detrás de obstáculos opacos.

uniform vec4 silhouette_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float occlusion_bias : hint_range(0.0, 2.0, 0.05) = 0.85;
uniform float min_silhouette_height : hint_range(0.0, 2.0, 0.05) = 0.35;
uniform float character_root_y = 0.0;
uniform bool silhouette_enabled = false;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (!silhouette_enabled) {
		discard;
	}

	// Filtro de altura local: descarta fragmentos de pies/tobillos para evitar que el pasto
	// y la vegetación baja del suelo activen la silueta en campo abierto.
	if (v_world_y - character_root_y < min_silhouette_height) {
		discard;
	}

	float raw_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	float linear_scene_depth = -view.z;
	float linear_frag_depth = -VERTEX.z;

	// Si el fragmento actual está por delante de la escena o es su propio pase frontal
	// (con margen de tolerancia occlusion_bias), no está ocluido y se descarta.
	if (linear_frag_depth <= linear_scene_depth + occlusion_bias) {
		discard;
	}

	ALBEDO = silhouette_color.rgb;
	ALPHA = silhouette_color.a;
}
