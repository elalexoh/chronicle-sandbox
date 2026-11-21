class_name CloudShadowCore
extends RefCounted

## Lógica pura de desplazamiento y envoltorio toroidal en el plano XZ para sombras de nubes.
## Cero dependencias de SceneTree o Node3D para ejecución rápida en tests headless.


## Resuelve el vector unitario de dirección en el plano XZ.
## Si follow_wind es true y wind_dir_3d tiene proyección XZ válida, usa la dirección del viento;
## en caso contrario usa manual_degrees (en grados sobre XZ) con fallback seguro a (1, 0).
static func resolve_direction_xz(
	follow_wind: bool,
	wind_dir_3d: Vector3,
	manual_degrees: float
) -> Vector2:
	if follow_wind:
		var wind_xz := Vector2(wind_dir_3d.x, wind_dir_3d.z)
		if wind_xz.length_squared() > 0.0001:
			return wind_xz.normalized()

	var rad: float = deg_to_rad(manual_degrees)
	var manual_dir := Vector2(cos(rad), sin(rad))
	if manual_dir.length_squared() > 0.0001:
		return manual_dir.normalized()
	return Vector2(1.0, 0.0)


## Avanza la posición XZ en dirección normalizada y aplica wrap toroidal en [-wrap_extent, +wrap_extent].
## Protege contra velocidad 0, delta <= 0, vector nulo y wrap_extent <= 0.
static func step_position_xz(
	current_xz: Vector2,
	direction_xz: Vector2,
	speed: float,
	delta: float,
	wrap_extent: float
) -> Vector2:
	if delta <= 0.0 or is_zero_approx(speed) or direction_xz.length_squared() <= 0.0001:
		return current_xz

	var dir_norm: Vector2 = direction_xz.normalized()
	var next_pos: Vector2 = current_xz + dir_norm * speed * delta
	if wrap_extent > 0.001:
		next_pos.x = wrapf(next_pos.x, -wrap_extent, wrap_extent)
		next_pos.y = wrapf(next_pos.y, -wrap_extent, wrap_extent)
	return next_pos


## Calcula una velocidad lateral perpendicular suave (oscilación senoidal) para dar
## naturalidad a la trayectoria de cada nube sin formar líneas rectas rígidas.
static func compute_sway_velocity_xz(
	direction_xz: Vector2,
	elapsed_sec: float,
	phase_offset: float,
	amplitude: float,
	frequency: float
) -> Vector2:
	if is_zero_approx(amplitude) or is_zero_approx(frequency) or direction_xz.length_squared() <= 0.0001:
		return Vector2.ZERO
	var dir_norm: Vector2 = direction_xz.normalized()
	var perp := Vector2(-dir_norm.y, dir_norm.x)
	var sway: float = sin(elapsed_sec * frequency + phase_offset) * amplitude
	return perp * sway
