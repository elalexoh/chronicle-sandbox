shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

// Shader de copas de árboles pictóricas (Painted Valley Trees):
// Esferiza las normales hacia afuera desde el centro de la copa para unificar
// la iluminación en volúmenes suaves como manchas de pintura gouache.

uniform vec3 u_leaf_lit : source_color = vec3(0.58, 0.76, 0.28);
uniform vec3 u_leaf_shade : source_color = vec3(0.18, 0.35, 0.29);
uniform vec3 u_crown_center = vec3(0.0, 1.2, 0.0);
uniform float u_spherical_strength : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_direction = vec3(0.45, 0.8, 0.38);

varying vec3 v_world_normal;
varying vec3 v_spherical_normal;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_center = (MODEL_MATRIX * vec4(u_crown_center, 1.0)).xyz;
	vec3 sphere_dir = normalize(world_pos - world_center);

	vec3 mesh_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_spherical_normal = normalize(mix(mesh_norm, sphere_dir, u_spherical_strength));
	v_world_normal = mesh_norm;
}

void fragment() {
	vec3 N = normalize(v_spherical_normal);
	if (!FRONT_FACING) {
		N = -N;
	}

	vec3 L = normalize(u_sun_direction);
	float lit = smoothstep(-0.05, 0.15, dot(N, L));

	vec3 color = mix(u_leaf_shade, u_leaf_lit, lit);

	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
	ALPHA = 1.0;
}
