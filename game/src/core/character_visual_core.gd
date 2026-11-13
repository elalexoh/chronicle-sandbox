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
const STATE_CASTING_STANCE: String = CharacterVisualConfig.STATE_CASTING_STANCE

var _config: CharacterVisualConfig
var _visual_port: CharacterVisualPort
var _current_state: String = STATE_IDLE
var _raw_time_accumulator: float = 0.0
var _stepped_time: float = 0.0
var _initialized: bool = false

var _shadow_world_y: float = 0.0
var _shadow_scale: float = 1.0
var _shadow_alpha: float = 0.65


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
	is_hitstopped: bool = false
) -> void:
	var target_state := _resolve_target_state(is_on_floor, horizontal_speed, is_holding_stance, combat_state)
	var step_duration := _config.get_step_duration()

	if not _initialized or target_state != _current_state:
		_current_state = target_state
		_raw_time_accumulator = 0.0
		_stepped_time = 0.0
		_initialized = true
		if _visual_port != null:
			_visual_port.apply_animation_state(_current_state, _stepped_time)
	elif delta > 0.0 and not is_hitstopped:
		_raw_time_accumulator += delta
		var stepped_index: int = int(floor(_raw_time_accumulator / step_duration))
		var quantized_time: float = float(stepped_index) * step_duration
		if not is_equal_approx(quantized_time, _stepped_time):
			_stepped_time = quantized_time
			if _visual_port != null:
				_visual_port.apply_animation_state(_current_state, _stepped_time)

	_update_blob_shadow(player_y, ground_y)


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
	combat_state: String = STATE_IDLE
) -> String:
	if is_on_floor and is_holding_stance:
		return STATE_CASTING_STANCE
	if combat_state != "" and combat_state != STATE_IDLE:
		if combat_state == CharacterVisualConfig.STATE_CHARGING or combat_state == CharacterVisualConfig.STATE_CHARGE_READY:
			if horizontal_speed > _config.run_speed_threshold:
				return combat_state
		return combat_state
	if not is_on_floor:
		return STATE_JUMP_FALL
	if horizontal_speed > _config.run_speed_threshold:
		return STATE_RUN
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
