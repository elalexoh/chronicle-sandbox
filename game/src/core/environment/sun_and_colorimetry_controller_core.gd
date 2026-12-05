class_name SunAndColorimetryControllerCore
extends RefCounted

## Controlador puro (Clean Core) para mover la orientación del sol en el firmamento
## y ciclar presets de colorimetría de ForestColorimetryCore sin acoplarse a nodos.

const DEFAULT_DEADZONE: float = 0.20
const MIN_PITCH_DEG: float = -85.0
const MAX_PITCH_DEG: float = -5.0
const DEFAULT_YAW_SPEED_DEG_PER_SEC: float = 90.0
const DEFAULT_PITCH_SPEED_DEG_PER_SEC: float = 60.0

var deadzone: float = DEFAULT_DEADZONE
var yaw_speed_deg_per_sec: float = DEFAULT_YAW_SPEED_DEG_PER_SEC
var pitch_speed_deg_per_sec: float = DEFAULT_PITCH_SPEED_DEG_PER_SEC

var _colorimetry_core: ForestColorimetryCore = ForestColorimetryCore.new()
var _current_preset_index: int = 0
var _yaw_deg: float = -35.0
var _pitch_deg: float = -50.0
var _has_manual_sun_override: bool = false


func _init(initial_preset_index: int = 0) -> void:
	apply_preset(initial_preset_index)


func step_right_stick(axis_x: float, axis_y: float, delta: float) -> bool:
	if delta <= 0.0:
		return false
	var dx: float = _apply_radial_axis(axis_x)
	var dy: float = _apply_radial_axis(axis_y)
	if absf(dx) <= 0.0001 and absf(dy) <= 0.0001:
		return false
	_yaw_deg = wrapf(_yaw_deg + dx * yaw_speed_deg_per_sec * delta, -180.0, 180.0)
	_pitch_deg = clampf(_pitch_deg + dy * pitch_speed_deg_per_sec * delta, MIN_PITCH_DEG, MAX_PITCH_DEG)
	_has_manual_sun_override = true
	return true


func apply_preset(index: int) -> Dictionary:
	var count: int = _colorimetry_core.get_preset_count()
	if count <= 0:
		return {}
	_current_preset_index = posmod(index, count)
	var preset: Dictionary = _colorimetry_core.get_preset_by_index(_current_preset_index)
	if not _has_manual_sun_override and not preset.is_empty():
		_pitch_deg = clampf(float(preset.get("sun_pitch_degrees", _pitch_deg)), MIN_PITCH_DEG, MAX_PITCH_DEG)
		_yaw_deg = wrapf(float(preset.get("sun_yaw_degrees", _yaw_deg)), -180.0, 180.0)
	return preset


func cycle_preset(dir: int = 1) -> Dictionary:
	var step_dir: int = 1 if dir >= 0 else -1
	return apply_preset(_current_preset_index + step_dir)


func reset_manual_sun_override() -> void:
	_has_manual_sun_override = false
	apply_preset(_current_preset_index)


func get_current_preset_index() -> int:
	return _current_preset_index


func get_active_preset() -> Dictionary:
	return _colorimetry_core.get_preset_by_index(_current_preset_index)


func get_sun_rotation_degrees() -> Vector3:
	return Vector3(_pitch_deg, _yaw_deg, 0.0)


func has_manual_sun_override() -> bool:
	return _has_manual_sun_override


func _apply_radial_axis(raw_val: float) -> float:
	var clamped: float = clampf(raw_val, -1.0, 1.0)
	var mag: float = absf(clamped)
	if mag < deadzone:
		return 0.0
	var normalized: float = (mag - deadzone) / maxf(1.0 - deadzone, 0.0001)
	return signf(clamped) * normalized
