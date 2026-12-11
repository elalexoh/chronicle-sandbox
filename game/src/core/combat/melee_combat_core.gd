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
const STATE_DASH: String = "DASH"

const PHASE_STANDBY: String = "STANDBY"
const PHASE_LEAD_IN: String = "LEAD_IN"
const PHASE_ATTACK: String = "ATTACK"
const PHASE_FOLLOW_THROUGH: String = "FOLLOW_THROUGH"

var _config: MeleeCombatConfig
var _input: PlayerInputPort
var _state: String = STATE_IDLE
var _state_frame: int = 0
var _swing_id: int = 0
var _buffered_next_combo: bool = false
var _a_hold_frames: int = 0
var _air_attack_used: bool = false
var _is_landing_recovery: bool = false
var _landing_recovery_frame: int = 0
var _hitstop_frames_remaining: int = 0
var _last_hitstop_swing_id: int = -1
var _jump_buffer_frames_remaining: int = 0
var _jump_cancel_ready: bool = false
var _dash_cooldown_frames_remaining: int = 0
var _pending_attack_3_jump_impulse: float = 0.0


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
	var just_pressed_dash: bool = _input.is_dash_just_pressed()

	if is_on_floor and _state != STATE_JUMP_ATTACK:
		_air_attack_used = false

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
	if (_state == STATE_ATTACK_1 or _state == STATE_ATTACK_2 or _state == STATE_ATTACK_3) and _input.is_button_b_just_pressed():
		notify_jump_pressed_during_combat()

	var total_ticks: int = maxi(1, int(roundf(delta * MeleeCombatConfig.NDS_TICK_RATE)))
	for _tick in range(total_ticks):
		if _hitstop_frames_remaining > 0:
			_hitstop_frames_remaining -= 1
			continue

		next_facing_rad = _step_single_tick(
			is_on_floor,
			just_pressed_a,
			held_a,
			just_pressed_dash,
			next_facing_rad,
			dpad_deadzone,
			quantize_8_dir,
			camera_relative,
			camera_yaw_rad
		)
		just_pressed_a = false
		just_pressed_dash = false

	return next_facing_rad


func get_state() -> String:
	return _state


func get_state_frame() -> int:
	return _state_frame


func get_swing_id() -> int:
	return _swing_id


func get_hitstop_frames_remaining() -> int:
	return _hitstop_frames_remaining


func get_attack_phase() -> String:
	match _state:
		STATE_ATTACK_1:
			if _state_frame < _config.attack_1_active_start:
				return PHASE_LEAD_IN
			elif _state_frame <= _config.attack_1_active_end:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		STATE_ATTACK_2:
			if _state_frame < _config.attack_2_active_start:
				return PHASE_LEAD_IN
			elif _state_frame <= _config.attack_2_active_end:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		STATE_ATTACK_3:
			if _state_frame < _config.attack_3_active_start:
				return PHASE_LEAD_IN
			elif _state_frame <= _config.attack_3_active_end:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		STATE_CHARGE_ATTACK:
			if _state_frame < _config.charge_attack_active_start:
				return PHASE_LEAD_IN
			elif _state_frame <= _config.charge_attack_active_end:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		STATE_JUMP_ATTACK:
			if _is_landing_recovery:
				return PHASE_FOLLOW_THROUGH
			if _state_frame < _config.jump_attack_active_start:
				return PHASE_LEAD_IN
			elif _state_frame <= _config.jump_attack_active_end:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		STATE_DASH:
			if _state_frame <= _config.dash_active_frames:
				return PHASE_ATTACK
			return PHASE_FOLLOW_THROUGH
		_:
			return PHASE_STANDBY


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
			if _is_landing_recovery:
				return _landing_recovery_frame <= 2
			return _state_frame >= _config.jump_attack_active_start and _state_frame <= _config.jump_attack_active_end
		_:
			return false


func is_in_attack_lock() -> bool:
	return (
		_state == STATE_ATTACK_1
		or _state == STATE_ATTACK_2
		or _state == STATE_ATTACK_3
		or _state == STATE_CHARGE_ATTACK
		or _state == STATE_DASH
		or (_state == STATE_JUMP_ATTACK and _is_landing_recovery)
	)


func is_dashing() -> bool:
	return _state == STATE_DASH


func is_dash_invulnerable() -> bool:
	return _state == STATE_DASH and _state_frame <= _config.dash_iframes_end_frame


func get_dash_cooldown_frames() -> int:
	return _dash_cooldown_frames_remaining


func consume_attack_3_jump_impulse() -> float:
	var imp: float = _pending_attack_3_jump_impulse
	_pending_attack_3_jump_impulse = 0.0
	return imp


func is_charging() -> bool:
	return _state == STATE_CHARGING or _state == STATE_CHARGE_READY


## Retorna el progreso normalizado [0.0, 1.0] de la carga actual del ataque.
func get_charge_progress() -> float:
	if _state == STATE_CHARGE_READY:
		return 1.0
	if _state != STATE_CHARGING:
		return 0.0
	var denom: int = _config.charge_ready_frames - _config.charge_threshold_frames
	if denom <= 0:
		return 1.0
	var elapsed: int = _a_hold_frames - _config.charge_threshold_frames
	return clampf(float(elapsed) / float(denom), 0.0, 1.0)


func get_move_speed_multiplier() -> float:
	if is_in_attack_lock():
		return 0.0
	if is_charging():
		return _config.charge_move_speed_multiplier
	return 1.0


func should_brake_step_for_targets(
	player_pos: Vector3,
	facing_rad: float,
	target_positions: Array[Vector3]
) -> bool:
	var is_charge_thrust: bool = (_state == STATE_CHARGE_ATTACK and not _config.charge_attack_is_spin)
	if _state != STATE_ATTACK_1 and _state != STATE_ATTACK_2 and _state != STATE_ATTACK_3 and not is_charge_thrust:
		return false
	if target_positions.is_empty():
		return false
	var stop_range: float = maxf(0.2, _config.anti_overshoot_stop_range)
	var min_dot: float = clampf(_config.anti_overshoot_cone_dot, -1.0, 1.0)
	var forward_xz := Vector2(sin(facing_rad), cos(facing_rad)).normalized()
	var player_xz := Vector2(player_pos.x, player_pos.z)
	for t_pos in target_positions:
		var delta_xz := Vector2(t_pos.x, t_pos.z) - player_xz
		var dist: float = delta_xz.length()
		if dist > stop_range:
			continue
		if dist <= 0.65:
			return true
		if forward_xz.dot(delta_xz / dist) >= min_dot:
			return true
	return false


func get_step_forward_velocity(facing_rad: float, brake_for_target: bool = false) -> Vector3:
	if _hitstop_frames_remaining > 0 or brake_for_target:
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
		STATE_CHARGE_ATTACK:
			if not _config.charge_attack_is_spin and _state_frame <= _config.charge_attack_step_frames:
				fx32_step = _config.charge_attack_step_fx32
		STATE_DASH:
			if _state_frame <= _config.dash_active_frames:
				fx32_step = _config.dash_speed_fx32
		STATE_JUMP_ATTACK:
			if not _is_landing_recovery and _state_frame > _config.jump_attack_hangtime_frames:
				fx32_step = _config.jump_attack_forward_step_fx32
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
	return _state == STATE_CHARGE_ATTACK and _config.charge_attack_is_spin


func is_heavy_attack() -> bool:
	return _state == STATE_ATTACK_3 or _state == STATE_CHARGE_ATTACK


func apply_attacker_hitstop(frames: int) -> void:
	if frames <= 0:
		return
	if _last_hitstop_swing_id == _swing_id:
		return
	_last_hitstop_swing_id = _swing_id
	_hitstop_frames_remaining = frames


func reset() -> void:
	_state = STATE_IDLE
	_state_frame = 0
	_buffered_next_combo = false
	_a_hold_frames = 0
	_air_attack_used = false
	_is_landing_recovery = false
	_landing_recovery_frame = 0
	_hitstop_frames_remaining = 0
	_jump_buffer_frames_remaining = 0
	_jump_cancel_ready = false
	_dash_cooldown_frames_remaining = 0
	_pending_attack_3_jump_impulse = 0.0


func notify_jump_pressed_during_combat() -> void:
	_jump_buffer_frames_remaining = maxi(1, _config.jump_buffer_frames)


func consume_jump_cancel_request() -> bool:
	var ready: bool = _jump_cancel_ready
	_jump_cancel_ready = false
	return ready


func _try_cancel_follow_through(faf_frame: int, dpad_deadzone: float) -> bool:
	if _state_frame < faf_frame:
		return false
	if _jump_buffer_frames_remaining > 0:
		_buffered_next_combo = false
		_jump_buffer_frames_remaining = 0
		_jump_cancel_ready = true
		_state = STATE_IDLE
		_state_frame = 0
		return true
	var move_vec: Vector2 = _input.get_dpad_vector() if _input != null else Vector2.ZERO
	if move_vec.length() > dpad_deadzone:
		_buffered_next_combo = false
		_state = STATE_IDLE
		_state_frame = 0
		return true
	return false


func _step_single_tick(
	is_on_floor: bool,
	just_pressed_a: bool,
	held_a: bool,
	just_pressed_dash: bool,
	current_facing_rad: float,
	dpad_deadzone: float,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
	var next_facing_rad: float = current_facing_rad

	if _jump_buffer_frames_remaining > 0:
		_jump_buffer_frames_remaining -= 1

	if _state != STATE_DASH and _dash_cooldown_frames_remaining > 0:
		_dash_cooldown_frames_remaining -= 1

	if _can_start_dash(is_on_floor, just_pressed_dash):
		return _enter_dash_state(next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)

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
			elif _buffered_next_combo and _state_frame >= _config.attack_1_combo_cancel_frame:
				_buffered_next_combo = false
				return _enter_attack_state(STATE_ATTACK_2, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
			elif _try_cancel_follow_through(_config.attack_1_faf_frame, dpad_deadzone):
				return next_facing_rad
			elif _state_frame >= _config.attack_1_total_frames:
				_buffered_next_combo = false
				_state = STATE_IDLE
				_state_frame = 0

		STATE_ATTACK_2:
			_state_frame += 1
			if _buffered_next_combo and _state_frame >= _config.attack_2_combo_cancel_frame:
				_buffered_next_combo = false
				return _enter_attack_state(STATE_ATTACK_3, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
			elif _try_cancel_follow_through(_config.attack_2_faf_frame, dpad_deadzone):
				return next_facing_rad
			elif _state_frame >= _config.attack_2_total_frames:
				_buffered_next_combo = false
				_state = STATE_IDLE
				_state_frame = 0

		STATE_ATTACK_3:
			_state_frame += 1
			if _state_frame >= _config.attack_3_faf_frame and just_pressed_a:
				return _enter_attack_state(STATE_ATTACK_1, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
			elif _try_cancel_follow_through(mini(_config.attack_3_faf_frame, _config.attack_3_jump_cancel_frame), dpad_deadzone):
				return next_facing_rad
			elif _state_frame >= _config.attack_3_total_frames:
				_buffered_next_combo = false
				_state = STATE_IDLE
				_state_frame = 0

		STATE_CHARGE_ATTACK:
			_state_frame += 1
			if _try_cancel_follow_through(_config.charge_attack_faf_frame, dpad_deadzone):
				return next_facing_rad
			elif _state_frame >= _config.charge_attack_total_frames:
				_state = STATE_IDLE
				_state_frame = 0

		STATE_DASH:
			_state_frame += 1
			if _state_frame >= _config.dash_total_frames:
				_state = STATE_IDLE
				_state_frame = 0
				_dash_cooldown_frames_remaining = maxi(0, _config.dash_cooldown_frames)

		STATE_JUMP_ATTACK:
			if not _is_landing_recovery:
				if is_on_floor:
					_is_landing_recovery = true
					_landing_recovery_frame = 1
					_air_attack_used = false
					_swing_id += 1
				else:
					_state_frame += 1
					if _state_frame >= _config.jump_attack_max_air_frames:
						_state = STATE_IDLE
						_state_frame = 0
			else:
				_landing_recovery_frame += 1
				if _landing_recovery_frame >= _config.jump_attack_landing_cancel_frame:
					if just_pressed_a:
						return _enter_attack_state(STATE_ATTACK_1, next_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)
					var move_vec: Vector2 = _input.get_dpad_vector() if _input != null else Vector2.ZERO
					if move_vec.length() > dpad_deadzone:
						_is_landing_recovery = false
						_landing_recovery_frame = 0
						_state = STATE_IDLE
						_state_frame = 0
						return next_facing_rad
				if _landing_recovery_frame >= _config.jump_attack_landing_recovery_frames:
					_is_landing_recovery = false
					_landing_recovery_frame = 0
					_state = STATE_IDLE
					_state_frame = 0

	return next_facing_rad


func _can_start_dash(is_on_floor: bool, just_pressed_dash: bool) -> bool:
	if not is_on_floor or not just_pressed_dash or _dash_cooldown_frames_remaining > 0:
		return false
	match _state:
		STATE_IDLE, STATE_CHARGING, STATE_CHARGE_READY:
			return true
		STATE_ATTACK_1:
			return _state_frame > _config.attack_1_active_end
		STATE_ATTACK_2:
			return _state_frame > _config.attack_2_active_end
		STATE_ATTACK_3:
			return _state_frame > _config.attack_3_active_end
		STATE_CHARGE_ATTACK:
			return _state_frame > _config.charge_attack_active_end
		STATE_JUMP_ATTACK:
			return _is_landing_recovery
		_:
			return false


func _enter_dash_state(
	current_facing_rad: float,
	dpad_deadzone: float,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
	_state = STATE_DASH
	_state_frame = 1
	_a_hold_frames = 0
	_buffered_next_combo = false
	_jump_buffer_frames_remaining = 0
	_jump_cancel_ready = false
	_is_landing_recovery = false
	_landing_recovery_frame = 0
	return _resolve_facing_from_input(current_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)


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
	_is_landing_recovery = false
	_landing_recovery_frame = 0
	if target_state == STATE_ATTACK_3:
		_pending_attack_3_jump_impulse = maxf(0.0, _config.attack_3_jump_velocity)

	return _resolve_facing_from_input(current_facing_rad, dpad_deadzone, quantize_8_dir, camera_relative, camera_yaw_rad)


func _resolve_facing_from_input(
	current_facing_rad: float,
	dpad_deadzone: float,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> float:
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


func is_jump_attack_hangtime() -> bool:
	return _state == STATE_JUMP_ATTACK and not _is_landing_recovery and _state_frame <= _config.jump_attack_hangtime_frames


func is_jump_attack_plunging() -> bool:
	return _state == STATE_JUMP_ATTACK and not _is_landing_recovery and _state_frame > _config.jump_attack_hangtime_frames


func is_jump_attack_landing() -> bool:
	return _state == STATE_JUMP_ATTACK and _is_landing_recovery


func get_landing_recovery_frame() -> int:
	return _landing_recovery_frame


func get_jump_attack_plunge_speed() -> float:
	return MeleeCombatConfig.fx32_per_frame_to_mps(_config.jump_attack_plunge_speed_fx32)
