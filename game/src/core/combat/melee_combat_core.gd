class_name MeleeCombatCore
extends RefCounted
## Máquina de estados pura de combate cuerpo a cuerpo para el Clavat (FFCC: Ring of Fates).
## Gestiona combo de 3 golpes en suelo ([A]->[A]->[A]), micro-impulso frontal FX32,
## reorientación a 8 direcciones entre golpes, Ataque Cargado (Spin Slash 360° al mantener [A]),
## Ataque Aéreo ([B]->[A] Jump Attack) y congelamiento por Hitstop a 60 Hz.

const STATE_IDLE: String = "IDLE"
const STATE_ATTACK_1: String = "ATTACK_1"
const STATE_ATTACK_2: String = "ATTACK_2"
const STATE_ATTACK_3: String = "ATTACK_3"
const STATE_CHARGING: String = "CHARGING"
const STATE_CHARGE_READY: String = "CHARGE_READY"
const STATE_CHARGE_ATTACK: String = "CHARGE_ATTACK"
const STATE_JUMP_ATTACK: String = "JUMP_ATTACK"

var _config: MeleeCombatConfig
var _input: PlayerInputPort
var _state: String = STATE_IDLE
var _state_frame: int = 0
var _swing_id: int = 0
var _buffered_next_combo: bool = false
var _a_hold_frames: int = 0
var _air_attack_used: bool = false
var _hitstop_frames_remaining: int = 0
var _last_hitstop_swing_id: int = -1


func _init(config: MeleeCombatConfig = null, input_port: PlayerInputPort = null) -> void:
	_config = config if config != null else MeleeCombatConfig.new()
	_input = input_port


func step_combat(
	is_on_floor: bool,
	is_holding_y_stance: bool,
	current_facing_rad: float,
	dpad_deadzone: float = 0.2,
	delta: float = 1.0 / 60.0,
	is_carrying_object: bool = false,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
	if _config == null or _input == null or delta <= 0.0:
		return current_facing_rad

	var next_facing_rad: float = current_facing_rad
	var just_pressed_a: bool = _input.is_button_a_just_pressed()
	var held_a: bool = _input.is_button_a_held()

	if is_on_floor:
		_air_attack_used = false
		if _state == STATE_JUMP_ATTACK:
			_state = STATE_IDLE
			_state_frame = 0

	if is_holding_y_stance or is_carrying_object:
		_a_hold_frames = 0
		_buffered_next_combo = false
		if _state == STATE_CHARGING or _state == STATE_CHARGE_READY:
			_state = STATE_IDLE
			_state_frame = 0
		return next_facing_rad

	## Capturar input buffer incluso durante hitstop
	if (_state == STATE_ATTACK_1 or _state == STATE_ATTACK_2) and just_pressed_a and _state_frame > 1:
		_buffered_next_combo = true

	var total_ticks: int = maxi(1, int(roundf(delta * MeleeCombatConfig.NDS_TICK_RATE)))
	for _tick in range(total_ticks):
		if _hitstop_frames_remaining > 0:
			_hitstop_frames_remaining -= 1
			continue

		next_facing_rad = _step_single_tick(
			is_on_floor,
			just_pressed_a,
			held_a,
			next_facing_rad,
			dpad_deadzone,
			quantize_8_dir,
			camera_relative,
			camera_yaw_rad
		)
		just_pressed_a = false

	return next_facing_rad


func get_state() -> String:
	return _state


func get_state_frame() -> int:
	return _state_frame


func get_swing_id() -> int:
	return _swing_id


func get_hitstop_frames_remaining() -> int:
	return _hitstop_frames_remaining


func is_hitbox_active() -> bool:
	match _state:
		STATE_ATTACK_1:
			return _state_frame >= _config.attack_1_active_start and _state_frame <= _config.attack_1_active_end
		STATE_ATTACK_2:
			return _state_frame >= _config.attack_2_active_start and _state_frame <= _config.attack_2_active_end
		STATE_ATTACK_3:
			return _state_frame >= _config.attack_3_active_start and _state_frame <= _config.attack_3_active_end
		STATE_CHARGE_ATTACK:
			return _state_frame >= _config.charge_attack_active_start and _state_frame <= _config.charge_attack_active_end
		STATE_JUMP_ATTACK:
			return _state_frame >= _config.jump_attack_active_start and _state_frame <= _config.jump_attack_active_end
		_:
			return false


func is_in_attack_lock() -> bool:
	return (
		_state == STATE_ATTACK_1
		or _state == STATE_ATTACK_2
		or _state == STATE_ATTACK_3
		or _state == STATE_CHARGE_ATTACK
	)


func is_charging() -> bool:
	return _state == STATE_CHARGING or _state == STATE_CHARGE_READY


func get_move_speed_multiplier() -> float:
	if is_in_attack_lock():
		return 0.0
	if is_charging():
		return _config.charge_move_speed_multiplier
	return 1.0


func get_step_forward_velocity(facing_rad: float) -> Vector3:
	if _hitstop_frames_remaining > 0:
		return Vector3.ZERO

	var fx32_step: int = 0
	match _state:
		STATE_ATTACK_1:
			if _state_frame <= _config.attack_1_step_frames:
				fx32_step = _config.attack_1_step_fx32
		STATE_ATTACK_2:
			if _state_frame <= _config.attack_2_step_frames:
				fx32_step = _config.attack_2_step_fx32
		STATE_ATTACK_3:
			if _state_frame <= _config.attack_3_step_frames:
				fx32_step = _config.attack_3_step_fx32
		_:
			fx32_step = 0

	if fx32_step <= 0:
		return Vector3.ZERO

	var speed_mps: float = MeleeCombatConfig.fx32_per_frame_to_mps(fx32_step)
	return Vector3(sin(facing_rad) * speed_mps, 0.0, cos(facing_rad) * speed_mps)


func get_current_attack_damage() -> int:
	match _state:
		STATE_ATTACK_1:
			return _config.attack_1_damage
		STATE_ATTACK_2:
			return _config.attack_2_damage
		STATE_ATTACK_3:
			return _config.attack_3_damage
		STATE_CHARGE_ATTACK:
			return _config.charge_attack_damage
		STATE_JUMP_ATTACK:
			return _config.jump_attack_damage
		_:
			return 0


func get_current_attack_knockback_fx32() -> int:
	match _state:
		STATE_ATTACK_1:
			return _config.attack_1_knockback_fx32
		STATE_ATTACK_2:
			return _config.attack_2_knockback_fx32
		STATE_ATTACK_3:
			return _config.attack_3_knockback_fx32
		STATE_CHARGE_ATTACK:
			return _config.charge_attack_knockback_fx32
		STATE_JUMP_ATTACK:
			return _config.jump_attack_knockback_fx32
		_:
			return 0


func get_current_attack_hitstop_frames() -> int:
	match _state:
		STATE_ATTACK_1:
			return _config.attack_1_hitstop_frames
		STATE_ATTACK_2:
			return _config.attack_2_hitstop_frames
		STATE_ATTACK_3:
			return _config.attack_3_hitstop_frames
		STATE_CHARGE_ATTACK:
			return _config.charge_attack_hitstop_frames
		STATE_JUMP_ATTACK:
			return _config.jump_attack_hitstop_frames
		_:
			return 0


func is_spin_attack() -> bool:
	return _state == STATE_CHARGE_ATTACK


func is_heavy_attack() -> bool:
	return _state == STATE_ATTACK_3 or _state == STATE_CHARGE_ATTACK


func apply_attacker_hitstop(frames: int) -> void:
	if frames <= 0:
		return
	if _last_hitstop_swing_id == _swing_id:
		return
	_last_hitstop_swing_id = _swing_id
	_hitstop_frames_remaining = frames


func _step_single_tick(
	is_on_floor: bool,
	just_pressed_a: bool,
	held_a: bool,
	current_facing_rad: float,
	dpad_deadzone: float,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
	var next_facing_rad: float = current_facing_rad

	if is_on_floor and held_a:
		_a_hold_frames += 1
	elif not held_a:
		if _state == STATE_CHARGE_READY:
			_a_hold_frames = 0
			return _enter_attack_state(STATE_CHARGE_ATTACK, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
		if _state == STATE_CHARGING:
			_a_hold_frames = 0
			_state = STATE_IDLE
			_state_frame = 0
			return next_facing_rad
		_a_hold_frames = 0

	match _state:
		STATE_IDLE:
			if not is_on_floor:
				if just_pressed_a and not _air_attack_used:
					_air_attack_used = true
					return _enter_attack_state(STATE_JUMP_ATTACK, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
			else:
				if just_pressed_a:
					return _enter_attack_state(STATE_ATTACK_1, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
				if held_a and _a_hold_frames >= _config.charge_ready_frames:
					_state = STATE_CHARGE_READY
				elif held_a and _a_hold_frames >= _config.charge_threshold_frames:
					_state = STATE_CHARGING

		STATE_CHARGING, STATE_CHARGE_READY:
			var resolved_dir: Vector2 = PlayerLocomotionConfig.resolve_direction_vector(
				_input.get_dpad_vector(),
				dpad_deadzone,
				quantize_8_dir,
				camera_relative,
				camera_yaw_rad
			)
			if resolved_dir.length_squared() > 0.0001:
				next_facing_rad = atan2(resolved_dir.x, resolved_dir.y)
			if held_a and _a_hold_frames >= _config.charge_ready_frames:
				_state = STATE_CHARGE_READY

		STATE_ATTACK_1:
			_state_frame += 1
			if held_a and not _buffered_next_combo and _a_hold_frames >= _config.charge_threshold_frames and _state_frame > _config.attack_1_active_end:
				_state = STATE_CHARGING
				_state_frame = 0
			elif _state_frame >= _config.attack_1_total_frames:
				if _buffered_next_combo:
					_buffered_next_combo = false
					return _enter_attack_state(STATE_ATTACK_2, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
				_state = STATE_IDLE
				_state_frame = 0

		STATE_ATTACK_2:
			_state_frame += 1
			if _state_frame >= _config.attack_2_total_frames:
				if _buffered_next_combo:
					_buffered_next_combo = false
					return _enter_attack_state(STATE_ATTACK_3, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
				_state = STATE_IDLE
				_state_frame = 0

		STATE_ATTACK_3:
			_state_frame += 1
			if _state_frame >= _config.attack_3_total_frames:
				_buffered_next_combo = false
				_state = STATE_IDLE
				_state_frame = 0

		STATE_CHARGE_ATTACK:
			_state_frame += 1
			if _state_frame >= _config.charge_attack_total_frames:
				_state = STATE_IDLE
				_state_frame = 0

		STATE_JUMP_ATTACK:
			_state_frame += 1
			if is_on_floor or _state_frame >= _config.jump_attack_total_frames:
				_state = STATE_IDLE
				_state_frame = 0

	return next_facing_rad


func _enter_attack_state(
	target_state: String,
	current_facing_rad: float,
	dpad_deadzone: float,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
	_state = target_state
	_state_frame = 1
	_swing_id += 1
	_buffered_next_combo = false

	var resolved_dir: Vector2 = PlayerLocomotionConfig.resolve_direction_vector(
		_input.get_dpad_vector(),
		dpad_deadzone,
		quantize_8_dir,
		camera_relative,
		camera_yaw_rad
	)
	if resolved_dir.length_squared() > 0.0001:
		return atan2(resolved_dir.x, resolved_dir.y)
	return current_facing_rad
