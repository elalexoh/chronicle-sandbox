shader_type sky;

// Shader de Cielo Pictórico (Painted Valley Sky):
// - Gradiente vertical de gouache (cenit a horizonte)
// - Disco solar con halo suave estilo ilustración tradicional
// - Bancos de nubes estilizadas en el tercio inferior del domo celeste

uniform vec3 u_zenith_color : source_color = vec3(0.24, 0.48, 0.78);
uniform vec3 u_horizon_color : source_color = vec3(0.84, 0.89, 0.86);
uniform vec3 u_ground_color : source_color = vec3(0.28, 0.38, 0.22);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.95, 0.82);
uniform vec3 u_cloud_lit : source_color = vec3(0.96, 0.96, 0.94);
uniform vec3 u_cloud_shade : source_color = vec3(0.54, 0.58, 0.68);

uniform vec3 u_sun_direction = vec3(0.45, 0.8, 0.38);

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_dir = normalize(u_sun_direction);

	// Gradiente vertical de atmósfera
	float elevation = dir.y;
	vec3 sky_color;
	if (elevation >= 0.0) {
		float h = pow(1.0 - elevation, 1.8);
		sky_color = mix(u_zenith_color, u_horizon_color, h);

		// Bancos de nubes pictóricas procedimentales en el horizonte
		float cloud_layer = smoothstep(0.04, 0.32, elevation) * (1.0 - smoothstep(0.32, 0.55, elevation));
		if (cloud_layer > 0.01) {
			float n1 = sin(dir.x * 12.0 + TIME * 0.03) * cos(dir.z * 12.0);
			float n2 = sin(dir.x * 24.0 - TIME * 0.05) * sin(dir.z * 24.0);
			float cloud_shape = smoothstep(0.25, 0.75, (n1 * 0.6 + n2 * 0.4) + 0.5);
			vec3 cloud_tone = mix(u_cloud_shade, u_cloud_lit, clamp(dot(dir, sun_dir) * 0.5 + 0.5, 0.0, 1.0));
			sky_color = mix(sky_color, cloud_tone, cloud_shape * cloud_layer * 0.85);
		}
	} else {
		sky_color = mix(u_horizon_color, u_ground_color, clamp(-elevation * 2.0, 0.0, 1.0));
	}

	// Sol con halo suave pictórico
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float sun_disc = smoothstep(0.994, 0.998, sun_dot);
	float sun_halo = pow(sun_dot, 8.0) * 0.35;
	sky_color += u_sun_color * (sun_disc * 1.5 + sun_halo);

	COLOR = sky_color;
}
