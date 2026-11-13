class_name FollowCameraCore
extends RefCounted
## Lógica pura de cámara isométrica 3/4 en diamante estilo FFCC: Ring of Fates (Nintendo DS).
## Permite ajustar por pasos discretos (Snap de 5°) tanto el giro horizontal (Yaw) como la
## inclinación vertical (Pitch), recalculando automáticamente el offset 3D y el ángulo de los controles.

const SNAP_STEP_DEG: float = 5.0
const MIN_PITCH_DEG: float = 20.0
const MAX_PITCH_DEG: float = 75.0

var yaw_deg: float = -35.0
var pitch_deg: float = 45.0
var distance: float = 9.8
var offset: Vector3 = Vector3.ZERO
var look_offset: Vector3 = Vector3(0.0, 0.70, 0.0)
var fov: float = 32.0
var smooth_speed: float = 11.0


func _init() -> void:
	_recompute_offset_from_angles()


func set_spherical_angles_deg(new_yaw_deg: float, new_pitch_deg: float, new_distance: float = -1.0) -> void:
	yaw_deg = wrapf(roundf(new_yaw_deg / SNAP_STEP_DEG) * SNAP_STEP_DEG, -180.0, 180.0)
	pitch_deg = clampf(roundf(new_pitch_deg / SNAP_STEP_DEG) * SNAP_STEP_DEG, MIN_PITCH_DEG, MAX_PITCH_DEG)
	if new_distance > 1.0:
		distance = new_distance
	_recompute_offset_from_angles()


func snap_yaw_by_steps(steps: int) -> void:
	set_spherical_angles_deg(yaw_deg + (float(steps) * SNAP_STEP_DEG), pitch_deg)


func snap_pitch_by_steps(steps: int) -> void:
	set_spherical_angles_deg(yaw_deg, pitch_deg + (float(steps) * SNAP_STEP_DEG))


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


func snap_to_target(target_pos: Vector3) -> Vector3:
	return target_pos + offset


func step_camera(current_cam_pos: Vector3, target_pos: Vector3, delta: float) -> Vector3:
	if delta <= 0.0:
		return current_cam_pos
	var desired_pos: Vector3 = target_pos + offset
	var weight: float = clampf(1.0 - exp(-smooth_speed * delta), 0.0, 1.0)
	return current_cam_pos.lerp(desired_pos, weight)


func get_look_target_from_camera(cam_pos: Vector3) -> Vector3:
	return cam_pos - offset + look_offset


