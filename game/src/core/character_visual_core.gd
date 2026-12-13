class_name CharacterVisualCore
extends RefCounted
## Núcleo puro de presentación visual para personajes estilo Nintendo DS.
## Resuelve:
## 1) Máquina de estados de animación (`CASTING_STANCE > JUMP_FALL > RUN > IDLE`).
## 2) Cuantización de tiempo de pose a 15 FPS (stepped) manteniendo físicas a 60 Hz.
## 3) Proyección matemática de la sombra circular (Blob Shadow) sobre el suelo.

const STATE_IDLE: String = CharacterVisualConfig.STATE_IDLE
const STATE_RUN: String = CharacterVisualConfig.STATE_RUN
const STATE_JUMP_FALL: String = CharacterVisualConfig.STATE_JUMP_FALL
const STATE_LANDING: String = CharacterVisualConfig.STATE_LANDING
const STATE_CASTING_STANCE: String = CharacterVisualConfig.STATE_CASTING_STANCE
const STATE_PUSH: String = CharacterVisualConfig.STATE_PUSH
const STATE_PULL: String = CharacterVisualConfig.STATE_PULL

var _config: CharacterVisualConfig
var _visual_port: CharacterVisualPort
var _current_state: String = STATE_IDLE
var _raw_time_accumulator: float = 0.0
var _stepped_time: float = 0.0
var _initialized: bool = false
var _is_recovering_to_idle: bool = false
var _is_landing: bool = false
var _landing_timer: float = 0.0
var _cast_release_timer: float = 0.0
var _lift_throw_timer: float = 0.0
var _death_solo_timer: float = 0.0
var _death_persistent: bool = false

var _shadow_world_y: float = 0.0
var _shadow_scale: float = 1.0
var _shadow_alpha: float = 0.65
var _combat_stance_enabled: bool = true
var _combat_stance_initialized: bool = false


func _init(config: CharacterVisualConfig = null, visual_port: CharacterVisualPort = null) -> void:
	_config = config if config != null else CharacterVisualConfig.new()
	_visual_port = visual_port
	_shadow_scale = _config.max_shadow_scale
	_shadow_alpha = _config.max_shadow_alpha


func update_visuals(
	is_on_floor: bool,
	horizontal_speed: float,
	is_holding_stance: bool,
	player_y: float,
	ground_y: float,
	delta: float,
	combat_state: String = STATE_IDLE,
	is_hitstopped: bool = false,
	is_hurt: bool = false,
	is_defeated: bool = false,
	is_carrying: bool = false
) -> void:
	var dt: float = maxf(0.0, delta)
	if dt > 0.0 and not is_hitstopped:
		_cast_release_timer = maxf(0.0, _cast_release_timer - dt)
		_lift_throw_timer = maxf(0.0, _lift_throw_timer - dt)
		_death_solo_timer = maxf(0.0, _death_solo_timer - dt)
	if not is_defeated and _death_persistent:
		_death_persistent = false
	if is_combat_state(combat_state) or not is_on_floor or is_holding_stance or horizontal_speed > _config.walk_speed_threshold:
		_cast_release_timer = 0.0
		_lift_throw_timer = 0.0

	var raw_target := _resolve_target_state(
		is_on_floor,
		horizontal_speed,
		is_holding_stance,
		combat_state,
		is_hurt,
		is_defeated,
		is_carrying
	)
	var target_state := raw_target
	var step_duration := _config.get_step_duration()

	# Spec 92: Transición de aterrizaje cancelable (JUMP_FALL -> LANDING -> IDLE).
	# Solo se activa tras caída normal (nunca tras JUMP_ATTACK) cuando aterriza en reposo.
	# Cualquier input de movimiento, salto, magia o combate cancela STATE_LANDING de inmediato.
	if _initialized:
		if _current_state == STATE_JUMP_FALL and raw_target == STATE_IDLE and _config.landing_duration_sec > 0.0:
			_is_landing = true
			_landing_timer = 0.0
			target_state = STATE_LANDING
		elif _is_landing:
			if raw_target != STATE_IDLE:
				# Cancelación inmediata ante movimiento, salto, magia o ataque
				_is_landing = false
				_landing_timer = 0.0
				target_state = raw_target
			else:
				_landing_timer += dt
				if _landing_timer >= _config.landing_duration_sec:
					_is_landing = false
					_landing_timer = 0.0
					target_state = STATE_IDLE
				else:
					target_state = STATE_LANDING

	if not _initialized or target_state != _current_state:
		if _initialized and is_combat_state(_current_state) and target_state == STATE_IDLE:
			_is_recovering_to_idle = true
		else:
			_is_recovering_to_idle = false
		_current_state = target_state
		_raw_time_accumulator = 0.0
		_stepped_time = 0.0
		_initialized = true
		if _visual_port != null:
			_visual_port.apply_animation_state(_current_state, _stepped_time)
	elif dt > 0.0 and not is_hitstopped:
		_raw_time_accumulator += dt
		if is_combat_state(_current_state) or is_transient_action_state(_current_state) or _is_recovering_to_idle or _current_state == STATE_LANDING:
			# En combate, reacciones/transitorias, recuperación hacia IDLE y aterrizaje, actualizar a 60 Hz continuos
			_stepped_time = _raw_time_accumulator
			if _visual_port != null:
				_visual_port.apply_animation_state(_current_state, _stepped_time)
			if _is_recovering_to_idle and _raw_time_accumulator >= 0.0833:
				_is_recovering_to_idle = false
		else:
			# En locomoción (IDLE, RUN, JUMP_FALL, CARRY_IDLE), mantener cuantización discreta a 15 FPS estilo NDS
			var stepped_index: int = int(floor(_raw_time_accumulator / step_duration))
			var quantized_time: float = float(stepped_index) * step_duration
			if not is_equal_approx(quantized_time, _stepped_time):
				_stepped_time = quantized_time
				if _visual_port != null:
					_visual_port.apply_animation_state(_current_state, _stepped_time)

	_update_blob_shadow(player_y, ground_y)


func is_recovering_to_idle() -> bool:
	return _is_recovering_to_idle


func is_landing() -> bool:
	return _is_landing


func reset_state() -> void:
	_initialized = false
	_is_recovering_to_idle = false
	_is_landing = false
	_landing_timer = 0.0
	_cast_release_timer = 0.0
	_lift_throw_timer = 0.0
	_death_solo_timer = 0.0
	_death_persistent = false
	_raw_time_accumulator = 0.0
	_stepped_time = 0.0
	_combat_stance_initialized = false


func trigger_cast_release() -> void:
	_cast_release_timer = maxf(0.0, _config.cast_release_duration_sec)


func trigger_lift_throw() -> void:
	_lift_throw_timer = maxf(0.0, _config.lift_throw_duration_sec)


func trigger_death_sequence(persistent: bool = false) -> void:
	_death_persistent = persistent
	_death_solo_timer = 0.0 if persistent else maxf(0.0, _config.death_solo_sequence_sec)
	_cast_release_timer = 0.0
	_lift_throw_timer = 0.0


func clear_death_sequence() -> void:
	_death_persistent = false
	_death_solo_timer = 0.0


func set_combat_stance_enabled(enabled: bool) -> void:
	if _combat_stance_initialized and _combat_stance_enabled == enabled:
		return
	_combat_stance_enabled = enabled
	_combat_stance_initialized = true
	if _visual_port != null:
		_visual_port.apply_combat_stance_mode(enabled)


func is_combat_stance_enabled() -> bool:
	return _combat_stance_enabled



static func is_combat_state(state_name: String) -> bool:
	return (
		state_name == CharacterVisualConfig.STATE_ATTACK_1
		or state_name == CharacterVisualConfig.STATE_ATTACK_2
		or state_name == CharacterVisualConfig.STATE_ATTACK_3
		or state_name == CharacterVisualConfig.STATE_CHARGE_ATTACK
		or state_name == CharacterVisualConfig.STATE_JUMP_ATTACK
		or state_name == CharacterVisualConfig.STATE_DASH
	)


static func is_transient_action_state(state_name: String) -> bool:
	return (
		state_name == CharacterVisualConfig.STATE_CAST_RELEASE
		or state_name == CharacterVisualConfig.STATE_LIFT_THROW
		or state_name == CharacterVisualConfig.STATE_HURT
		or state_name == CharacterVisualConfig.STATE_DEATH
	)


func get_current_state() -> String:
	return _current_state


func get_stepped_time() -> float:
	return _stepped_time


func get_shadow_world_y() -> float:
	return _shadow_world_y


func get_shadow_scale() -> float:
	return _shadow_scale


func get_shadow_alpha() -> float:
	return _shadow_alpha


func _resolve_target_state(
	is_on_floor: bool,
	horizontal_speed: float,
	is_holding_stance: bool,
	combat_state: String = STATE_IDLE,
	is_hurt: bool = false,
	is_defeated: bool = false,
	is_carrying: bool = false
) -> String:
	if is_defeated or _death_persistent or _death_solo_timer > 0.0:
		return CharacterVisualConfig.STATE_DEATH
	if is_hurt:
		return CharacterVisualConfig.STATE_HURT
	if is_on_floor and is_holding_stance:
		return STATE_CASTING_STANCE
	if combat_state != "" and combat_state != STATE_IDLE:
		if combat_state == CharacterVisualConfig.STATE_CHARGING or combat_state == CharacterVisualConfig.STATE_CHARGE_READY:
			if horizontal_speed > _config.run_speed_threshold:
				return combat_state
		return combat_state
	if _lift_throw_timer > 0.0:
		return CharacterVisualConfig.STATE_LIFT_THROW
	if _cast_release_timer > 0.0:
		return CharacterVisualConfig.STATE_CAST_RELEASE
	if not is_on_floor:
		return STATE_JUMP_FALL
	if is_carrying:
		if horizontal_speed > _config.walk_speed_threshold:
			return CharacterVisualConfig.STATE_CARRY_WALK
		return CharacterVisualConfig.STATE_CARRY_IDLE
	if horizontal_speed > _config.run_speed_threshold:
		return STATE_RUN
	elif horizontal_speed > _config.walk_speed_threshold:
		return CharacterVisualConfig.STATE_WALK
	return STATE_IDLE


func _update_blob_shadow(player_y: float, ground_y: float) -> void:
	_shadow_world_y = ground_y + _config.shadow_ground_offset
	var height_above_ground: float = maxf(0.0, player_y - ground_y)
	var normalized_height: float = 0.0
	if _config.max_shadow_height > 0.0:
		normalized_height = clampf(height_above_ground / _config.max_shadow_height, 0.0, 1.0)

	_shadow_scale = lerpf(_config.max_shadow_scale, _config.min_shadow_scale, normalized_height)
	_shadow_alpha = lerpf(_config.max_shadow_alpha, _config.min_shadow_alpha, normalized_height)

	if _visual_port != null:
		_visual_port.apply_blob_shadow(_shadow_world_y, _shadow_scale, _shadow_alpha)
