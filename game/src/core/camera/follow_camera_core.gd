class_name FollowCameraCore
extends RefCounted
## Lógica pura de cámara isométrica 3/4 en diamante estilo FFCC: Ring of Fates (Nintendo DS).
## Permite ajustar por pasos discretos (Snap de 5°) tanto el giro horizontal (Yaw) como la
## inclinación vertical (Pitch), recalculando automáticamente el offset 3D y el ángulo de los controles.
## Incorpora inercia orgánica sutil (human-like follow delay), elevación dinámica por altura del personaje
## y transiciones continuas suaves entre tipos de presets canónicos (FollowCameraConfig).

const SNAP_STEP_DEG: float = 5.0
const MIN_PITCH_DEG: float = 20.0
const MAX_PITCH_DEG: float = 75.0

var yaw_deg: float = -35.0
var pitch_deg: float = 45.0
var distance: float = 9.8
var offset: Vector3 = Vector3.ZERO
var look_offset: Vector3 = Vector3(0.0, 0.70, 0.0)
var fov: float = 32.0

## Parámetros de seguimiento suave con retardo inercial sutil (Human-like delay)
var smooth_speed: float = 6.5
var smooth_speed_xz: float = 6.2
var smooth_speed_y: float = 4.8

## Factor de elevación dinámica: a mayor altura del personaje (piso alto),
## la cámara eleva suavemente su posición para mantener el encuadre óptimo NDS.
var height_lift_ratio: float = 0.55

## Velocidad de transición entre configuraciones/presets en tiempo real
var config_transition_speed: float = 4.5

var _active_config: FollowCameraConfig
var _target_distance: float = 9.8
var _target_fov: float = 32.0
var _target_pitch_deg: float = 45.0
var _target_yaw_deg: float = -35.0
var _target_look_offset: Vector3 = Vector3(0.0, 0.70, 0.0)

var _shake_intensity: float = 0.0
var _shake_time_remaining: float = 0.0
var _shake_duration_total: float = 0.0
var _shake_phase: float = 0.0


func _init(initial_config: FollowCameraConfig = null) -> void:
	if initial_config != null:
		apply_config(initial_config, true)
	else:
		_active_config = FollowCameraConfig.create_default()
		_recompute_offset_from_angles()


func apply_config(cfg: FollowCameraConfig, immediate: bool = false) -> void:
	if cfg == null:
		return
	_active_config = cfg.clone()
	smooth_speed_xz = cfg.smooth_speed_xz
	smooth_speed_y = cfg.smooth_speed_y
	height_lift_ratio = cfg.height_lift_ratio

	_target_distance = cfg.distance
	_target_fov = cfg.fov
	_target_pitch_deg = cfg.pitch_deg
	_target_yaw_deg = cfg.yaw_deg
	_target_look_offset = cfg.look_offset

	if immediate:
		distance = _target_distance
		fov = _target_fov
		pitch_deg = _target_pitch_deg
		yaw_deg = _target_yaw_deg
		look_offset = _target_look_offset
		_recompute_offset_from_angles()


func apply_preset(p: FollowCameraConfig.Preset, immediate: bool = false) -> void:
	apply_config(FollowCameraConfig.for_preset(p), immediate)


func get_config() -> FollowCameraConfig:
	if _active_config == null:
		_active_config = FollowCameraConfig.create_default()
	return _active_config


func is_transitioning() -> bool:
	return (
		absf(distance - _target_distance) > 0.01
		or absf(fov - _target_fov) > 0.01
		or absf(pitch_deg - _target_pitch_deg) > 0.05
		or absf(wrapf(yaw_deg - _target_yaw_deg, -180.0, 180.0)) > 0.05
		or look_offset.distance_squared_to(_target_look_offset) > 0.0001
	)


func set_spherical_angles_deg(new_yaw_deg: float, new_pitch_deg: float, new_distance: float = -1.0) -> void:
	yaw_deg = wrapf(roundf(new_yaw_deg / SNAP_STEP_DEG) * SNAP_STEP_DEG, -180.0, 180.0)
	pitch_deg = clampf(roundf(new_pitch_deg / SNAP_STEP_DEG) * SNAP_STEP_DEG, MIN_PITCH_DEG, MAX_PITCH_DEG)
	_target_yaw_deg = yaw_deg
	_target_pitch_deg = pitch_deg
	if new_distance > 1.0:
		distance = new_distance
		_target_distance = distance
	_recompute_offset_from_angles()


func snap_yaw_by_steps(steps: int) -> void:
	set_spherical_angles_deg(yaw_deg + (float(steps) * SNAP_STEP_DEG), pitch_deg)


func snap_pitch_by_steps(steps: int) -> void:
	set_spherical_angles_deg(yaw_deg, pitch_deg + (float(steps) * SNAP_STEP_DEG))


## Orbita la cámara de forma continua y suave (ideal para mantener presionadas las flechas).
func orbit_continuous(yaw_delta_deg: float, pitch_delta_deg: float) -> void:
	_target_yaw_deg = wrapf(_target_yaw_deg + yaw_delta_deg, -180.0, 180.0)
	_target_pitch_deg = clampf(_target_pitch_deg + pitch_delta_deg, MIN_PITCH_DEG, MAX_PITCH_DEG)


func get_yaw_deg() -> float:
	return yaw_deg


func get_pitch_deg() -> float:
	return pitch_deg


func get_movement_yaw_offset_rad() -> float:
	return atan2(-offset.x, offset.z)


func _recompute_offset_from_angles() -> void:
	var pitch_rad: float = deg_to_rad(pitch_deg)
	var yaw_rad: float = deg_to_rad(yaw_deg)
	var horiz_radius: float = distance * cos(pitch_rad)
	offset = Vector3(
		horiz_radius * sin(yaw_rad),
		look_offset.y + (distance * sin(pitch_rad)),
		horiz_radius * cos(yaw_rad)
	)


## Calcula el offset relativo dinámico considerando la elevación del suelo o personaje.
func compute_dynamic_offset(target_y: float) -> Vector3:
	var extra_lift: float = maxf(0.0, target_y) * height_lift_ratio
	return Vector3(offset.x, offset.y + extra_lift, offset.z)


func snap_to_target(target_pos: Vector3) -> Vector3:
	return target_pos + offset


## Paso de seguimiento con retardo inercial desacoplado (horizontal vs vertical),
## elevación dinámica por altura del target y transición elástica entre configuraciones.
func step_camera(current_cam_pos: Vector3, target_pos: Vector3, delta: float) -> Vector3:
	if delta <= 0.0:
		return current_cam_pos

	if is_transitioning():
		var t_weight: float = clampf(1.0 - exp(-config_transition_speed * delta), 0.0, 1.0)
		distance = lerpf(distance, _target_distance, t_weight)
		fov = lerpf(fov, _target_fov, t_weight)
		pitch_deg = lerpf(pitch_deg, _target_pitch_deg, t_weight)
		var yaw_diff: float = wrapf(_target_yaw_deg - yaw_deg, -180.0, 180.0)
		yaw_deg = wrapf(yaw_deg + yaw_diff * t_weight, -180.0, 180.0)
		look_offset = look_offset.lerp(_target_look_offset, t_weight)
		_recompute_offset_from_angles()

	var dyn_offset: Vector3 = compute_dynamic_offset(target_pos.y)
	var desired_pos: Vector3 = target_pos + dyn_offset

	var weight_xz: float = clampf(1.0 - exp(-smooth_speed_xz * delta), 0.0, 1.0)
	var weight_y: float = clampf(1.0 - exp(-smooth_speed_y * delta), 0.0, 1.0)

	return Vector3(
		lerpf(current_cam_pos.x, desired_pos.x, weight_xz),
		lerpf(current_cam_pos.y, desired_pos.y, weight_y),
		lerpf(current_cam_pos.z, desired_pos.z, weight_xz)
	)


func get_look_target_from_camera(cam_pos: Vector3) -> Vector3:
	return cam_pos - offset + look_offset


func trigger_shake(intensity: float = 0.22, duration_sec: float = 0.24) -> void:
	_shake_intensity = maxf(_shake_intensity, maxf(0.0, intensity))
	_shake_duration_total = maxf(0.01, duration_sec)
	_shake_time_remaining = maxf(_shake_time_remaining, _shake_duration_total)


func step_shake(delta: float) -> Vector3:
	if _shake_time_remaining <= 0.0 or delta <= 0.0:
		_shake_intensity = 0.0
		_shake_time_remaining = 0.0
		return Vector3.ZERO
	_shake_time_remaining = maxf(0.0, _shake_time_remaining - delta)
	_shake_phase += delta * 48.0
	var decay: float = _shake_time_remaining / maxf(0.01, _shake_duration_total)
	var amp: float = _shake_intensity * decay
	return Vector3(sin(_shake_phase) * amp, cos(_shake_phase * 1.35) * amp * 0.65, cos(_shake_phase * 0.9) * amp * 0.45)
