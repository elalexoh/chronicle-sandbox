class_name ToonHatchingSandboxCore
extends RefCounted
## Lógica pura para la sala de pruebas del Toon Hatching Shader.
## Controla determinísticamente la rotación del cubo mediante el Stick Izquierdo
## y la rotación orbital de la fuente de iluminación mediante el Stick Derecho.

const DEFAULT_DEADZONE: float = 0.12
const MIN_LIGHT_PITCH_RAD: float = deg_to_rad(-82.0)
const MAX_LIGHT_PITCH_RAD: float = deg_to_rad(82.0)

const DEFAULT_CUBE_ROTATION := Vector3(deg_to_rad(18.0), deg_to_rad(-32.0), 0.0)
const DEFAULT_LIGHT_YAW_RAD: float = deg_to_rad(38.0)
const DEFAULT_LIGHT_PITCH_RAD: float = deg_to_rad(35.0)
const DEFAULT_ORBIT_RADIUS: float = 2.6

var _cube_rotation: Vector3 = DEFAULT_CUBE_ROTATION
var _light_yaw_rad: float = DEFAULT_LIGHT_YAW_RAD
var _light_pitch_rad: float = DEFAULT_LIGHT_PITCH_RAD
var _light_orbit_radius: float = DEFAULT_ORBIT_RADIUS
var _cube_rotation_speed: float = 2.2
var _light_rotation_speed: float = 2.0
var _deadzone: float = DEFAULT_DEADZONE


func _init(
	initial_cube_rotation: Vector3 = DEFAULT_CUBE_ROTATION,
	initial_light_yaw_rad: float = DEFAULT_LIGHT_YAW_RAD,
	initial_light_pitch_rad: float = DEFAULT_LIGHT_PITCH_RAD,
	orbit_radius: float = DEFAULT_ORBIT_RADIUS
) -> void:
	_cube_rotation = initial_cube_rotation
	_light_yaw_rad = initial_light_yaw_rad
	_light_pitch_rad = clampf(initial_light_pitch_rad, MIN_LIGHT_PITCH_RAD, MAX_LIGHT_PITCH_RAD)
	_light_orbit_radius = maxf(0.5, orbit_radius)


func set_speeds(cube_speed: float, light_speed: float) -> void:
	_cube_rotation_speed = maxf(0.0, cube_speed)
	_light_rotation_speed = maxf(0.0, light_speed)


func set_orbit_radius(radius: float) -> void:
	_light_orbit_radius = maxf(0.5, radius)


func get_orbit_radius() -> float:
	return _light_orbit_radius


func set_cube_rotation(rot: Vector3) -> void:
	_cube_rotation = rot


func get_cube_rotation() -> Vector3:
	return _cube_rotation


func set_light_angles(yaw_rad: float, pitch_rad: float) -> void:
	_light_yaw_rad = wrapf(yaw_rad, -PI, PI)
	_light_pitch_rad = clampf(pitch_rad, MIN_LIGHT_PITCH_RAD, MAX_LIGHT_PITCH_RAD)


func get_light_yaw_rad() -> float:
	return _light_yaw_rad


func get_light_pitch_rad() -> float:
	return _light_pitch_rad


func reset() -> void:
	_cube_rotation = DEFAULT_CUBE_ROTATION
	_light_yaw_rad = DEFAULT_LIGHT_YAW_RAD
	_light_pitch_rad = DEFAULT_LIGHT_PITCH_RAD


func step_rotation(left_stick: Vector2, right_stick: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return

	var clean_left := _apply_deadzone(left_stick)
	var clean_right := _apply_deadzone(right_stick)

	if clean_left != Vector2.ZERO:
		_cube_rotation.y = wrapf(_cube_rotation.y + clean_left.x * _cube_rotation_speed * dt, -PI, PI)
		_cube_rotation.x = wrapf(_cube_rotation.x + clean_left.y * _cube_rotation_speed * dt, -PI, PI)

	if clean_right != Vector2.ZERO:
		_light_yaw_rad = wrapf(_light_yaw_rad + clean_right.x * _light_rotation_speed * dt, -PI, PI)
		_light_pitch_rad = clampf(
			_light_pitch_rad + clean_right.y * _light_rotation_speed * dt,
			MIN_LIGHT_PITCH_RAD,
			MAX_LIGHT_PITCH_RAD
		)


func get_light_position() -> Vector3:
	var cos_pitch: float = cos(_light_pitch_rad)
	var x: float = _light_orbit_radius * cos_pitch * sin(_light_yaw_rad)
	var y: float = _light_orbit_radius * sin(_light_pitch_rad)
	var z: float = _light_orbit_radius * cos_pitch * cos(_light_yaw_rad)
	return Vector3(x, y, z)


func get_light_direction() -> Vector3:
	var pos := get_light_position()
	if pos.length_squared() < 0.0001:
		return Vector3(0.0, -1.0, 0.0)
	return (-pos).normalized()


func _apply_deadzone(input_vec: Vector2) -> Vector2:
	if input_vec.length() < _deadzone:
		return Vector2.ZERO
	return Vector2(clampf(input_vec.x, -1.0, 1.0), clampf(input_vec.y, -1.0, 1.0))
