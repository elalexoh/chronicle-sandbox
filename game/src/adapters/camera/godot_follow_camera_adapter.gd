@tool
class_name GodotFollowCameraAdapter
extends Node3D
## Adaptador universal y desacoplado de cámara seguidora 3D para Godot 4.x.
## Encapsula Camera3D y delega la cinemática e inercia orgánica en FollowCameraCore.
## Soporta selección reactiva de presets en el Inspector (@tool / Live Preview) y en tiempo de ejecución.

@export var camera_node: Camera3D:
	set(value):
		camera_node = value
		_sync_camera_settings()

@export var target_node: Node3D

@export var preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT:
	set(value):
		preset = value
		_apply_active_preset(false)

@export_group("Custom Preset Tuning")
@export_range(15.0, 90.0, 1.0) var custom_fov: float = 32.0:
	set(value):
		custom_fov = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(2.0, 40.0, 0.5) var custom_distance: float = 9.8:
	set(value):
		custom_distance = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(20.0, 75.0, 1.0) var custom_pitch_deg: float = 45.0:
	set(value):
		custom_pitch_deg = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(-180.0, 180.0, 5.0) var custom_yaw_deg: float = -35.0:
	set(value):
		custom_yaw_deg = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(0.0, 3.0, 0.05) var custom_look_offset_y: float = 0.70:
	set(value):
		custom_look_offset_y = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(1.0, 20.0, 0.1) var custom_smooth_speed_xz: float = 6.2:
	set(value):
		custom_smooth_speed_xz = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(1.0, 20.0, 0.1) var custom_smooth_speed_y: float = 4.8:
	set(value):
		custom_smooth_speed_y = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

@export_range(0.0, 1.5, 0.05) var custom_height_lift_ratio: float = 0.55:
	set(value):
		custom_height_lift_ratio = value
		if preset == FollowCameraConfig.Preset.CUSTOM:
			_apply_active_preset(true)

var _core: FollowCameraCore
var _current_target_pos: Vector3 = Vector3.ZERO


func _init() -> void:
	_core = FollowCameraCore.new()
	_apply_active_preset(true)


func _ready() -> void:
	_ensure_camera()
	_apply_active_preset(true)
	if target_node != null and is_inside_tree():
		snap_to_target(target_node.global_position)


func setup(p_target: Node3D = null, p_camera: Camera3D = null) -> void:
	if p_target != null:
		target_node = p_target
	if p_camera != null:
		camera_node = p_camera
	_ensure_camera()
	_apply_active_preset(true)
	if target_node != null and is_inside_tree():
		snap_to_target(target_node.global_position)


func set_target_node(p_target: Node3D) -> void:
	target_node = p_target


func get_camera_core() -> FollowCameraCore:
	if _core == null:
		_core = FollowCameraCore.new()
	return _core


func get_camera() -> Camera3D:
	_ensure_camera()
	return camera_node


func apply_preset(p: FollowCameraConfig.Preset, immediate: bool = false) -> void:
	preset = p
	_apply_active_preset(immediate)


func step(delta: float, explicit_target_pos: Vector3 = Vector3.INF) -> Vector3:
	var t_pos: Vector3 = _resolve_target_pos(explicit_target_pos)
	_current_target_pos = t_pos

	_ensure_camera()
	if camera_node == null or _core == null:
		return Vector3.ZERO

	var current_pos: Vector3 = camera_node.global_position if camera_node.is_inside_tree() else camera_node.position
	if delta <= 0.0:
		return current_pos

	var next_cam_pos: Vector3 = _core.step_camera(current_pos, t_pos, delta)
	var look_target: Vector3 = _core.get_look_target_from_camera(next_cam_pos)

	if camera_node.is_inside_tree():
		camera_node.look_at_from_position(next_cam_pos, look_target, Vector3.UP)
	else:
		camera_node.position = next_cam_pos
	camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera_node.fov = _core.fov
	return next_cam_pos


func snap_to_target(explicit_target_pos: Vector3 = Vector3.INF) -> void:
	var t_pos: Vector3 = _resolve_target_pos(explicit_target_pos)
	_current_target_pos = t_pos

	_ensure_camera()
	if camera_node == null or _core == null:
		return

	var snapped_cam_pos: Vector3 = _core.snap_to_target(t_pos)
	var look_target: Vector3 = _core.get_look_target_from_camera(snapped_cam_pos)

	if camera_node.is_inside_tree():
		camera_node.look_at_from_position(snapped_cam_pos, look_target, Vector3.UP)
	else:
		camera_node.position = snapped_cam_pos
	camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera_node.fov = _core.fov


func _resolve_target_pos(explicit_target_pos: Vector3) -> Vector3:
	if explicit_target_pos != Vector3.INF:
		return explicit_target_pos
	if target_node != null:
		return target_node.global_position if target_node.is_inside_tree() else target_node.position
	return _current_target_pos


func _ensure_camera() -> void:
	if camera_node != null:
		return
	camera_node = get_node_or_null("Camera3D") as Camera3D
	if camera_node == null and is_inside_tree():
		camera_node = find_child("Camera3D", true, false) as Camera3D


func _sync_camera_settings() -> void:
	if camera_node != null and _core != null:
		camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera_node.fov = _core.fov


func _apply_active_preset(immediate: bool = false) -> void:
	if _core == null:
		_core = FollowCameraCore.new()

	var cfg: FollowCameraConfig
	if preset == FollowCameraConfig.Preset.CUSTOM:
		cfg = FollowCameraConfig.new()
		cfg.apply_custom(custom_fov, custom_distance, custom_pitch_deg, custom_yaw_deg, custom_look_offset_y)
		cfg.smooth_speed_xz = custom_smooth_speed_xz
		cfg.smooth_speed_y = custom_smooth_speed_y
		cfg.height_lift_ratio = custom_height_lift_ratio
	else:
		cfg = FollowCameraConfig.for_preset(preset)

	_core.apply_config(cfg, immediate)
	_sync_camera_settings()

	if Engine.is_editor_hint() and camera_node != null:
		var preview_target := target_node.position if target_node != null else Vector3.ZERO
		snap_to_target(preview_target)
