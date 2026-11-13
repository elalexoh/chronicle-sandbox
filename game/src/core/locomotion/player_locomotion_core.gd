class_name PlayerLocomotionCore
extends RefCounted
## Motor puro de locomoción de FFCC: Ring of Fates (Nintendo DS).
## Calcula movimiento en 8 direcciones discretas, postura estática al mantener Y (Target Ring),
## orientación en múltiplos de 45 grados, salto con botón B y gravedad.

var _config: PlayerLocomotionConfig
var _input: PlayerInputPort
var _facing_angle_rad: float = 0.0
var _is_moving: bool = false
var _is_target_ring_stance: bool = false


func _init(config: PlayerLocomotionConfig, input_port: PlayerInputPort) -> void:
	_config = config
	_input = input_port


func compute_velocity(
	current_velocity: Vector3,
	is_on_floor: bool,
	delta: float,
	move_speed_multiplier: float = 1.0,
	override_horizontal_velocity: Vector3 = Vector3.ZERO,
	use_override_horizontal: bool = false,
	lock_facing: bool = false
) -> Vector3:
	if _config == null or _input == null or delta <= 0.0:
		return current_velocity

	var resolved_dir: Vector2 = PlayerLocomotionConfig.resolve_direction_vector(
		_input.get_dpad_vector(),
		_config.dpad_deadzone,
		_config.quantize_8_directions,
		_config.camera_relative_axes,
		_config.camera_yaw_offset_rad
	)

	if not lock_facing and resolved_dir.length_squared() > 0.0001:
		_facing_angle_rad = atan2(resolved_dir.x, resolved_dir.y)

	_is_target_ring_stance = is_on_floor and _input.is_button_y_held()

	var next_velocity := Vector3.ZERO
	if _is_target_ring_stance:
		next_velocity.x = 0.0
		next_velocity.z = 0.0
		_is_moving = false
	elif use_override_horizontal:
		next_velocity.x = override_horizontal_velocity.x
		next_velocity.z = override_horizontal_velocity.z
		_is_moving = Vector2(next_velocity.x, next_velocity.z).length_squared() > 0.0001
	else:
		var effective_speed: float = _config.move_speed * clampf(move_speed_multiplier, 0.0, 2.0)
		next_velocity.x = resolved_dir.x * effective_speed
		next_velocity.z = resolved_dir.y * effective_speed
		_is_moving = resolved_dir.length_squared() > 0.0001 and effective_speed > 0.0001

	if is_on_floor:
		if _input.is_button_b_just_pressed() and not _is_target_ring_stance and not use_override_horizontal:
			next_velocity.y = _config.jump_velocity
		else:
			next_velocity.y = 0.0
	else:
		next_velocity.y = maxf(
			current_velocity.y - (_config.gravity * delta),
			-_config.max_fall_speed
		)

	return next_velocity


func set_facing_angle_rad(angle_rad: float) -> void:
	_facing_angle_rad = angle_rad


func get_facing_angle_rad() -> float:
	return _facing_angle_rad


func is_moving() -> bool:
	return _is_moving


func is_target_ring_stance() -> bool:
	return _is_target_ring_stance


func get_max_jump_height() -> float:
	if _config == null or _config.gravity <= 0.0:
		return 0.0
	return (_config.jump_velocity * _config.jump_velocity) / (2.0 * _config.gravity)
