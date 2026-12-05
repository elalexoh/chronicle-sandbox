@tool
class_name GodotFollowCameraAdapter
extends Node3D
## Adaptador universal y desacoplado de cámara seguidora 3D para Godot 4.x.
## Encapsula Camera3D y delega la cinemática e inercia orgánica en FollowCameraCore.
## Soporta selección reactiva de presets en el Inspector (@tool / Live Preview) y en tiempo de ejecución.

const DEFAULT_GLOBAL_PROFILE_PATH: String = "res://assets/resources/camera/global_camera_profile.tres"

@export var camera_profile: GlobalCameraProfile = null:
	set(value):
		if camera_profile != null and camera_profile.changed.is_connected(_on_camera_profile_changed):
			camera_profile.changed.disconnect(_on_camera_profile_changed)
		camera_profile = value
		if camera_profile != null and not camera_profile.changed.is_connected(_on_camera_profile_changed):
			camera_profile.changed.connect(_on_camera_profile_changed)
		_apply_active_preset(true)

@export var camera_node: Camera3D:
	set(value):
		camera_node = value
		_sync_camera_settings()

@export var target_node: Node3D

@export var preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT:
	set(value):
		preset = value
		_apply_active_preset(false)

@export_group("Contextual Camera")
@export var auto_contextual_camera: bool = true
@export_range(-1.0, 3.0, 0.05) var npc_focus_height_offset: float = 0.75
@export_range(0.0, 1.0, 0.05) var npc_focus_player_blend: float = 0.25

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
	_ensure_profile()
	_apply_active_preset(true)


func _ready() -> void:
	_ensure_profile()
	_ensure_camera()
	_apply_active_preset(true)
	if target_node != null and is_inside_tree() and target_node.is_inside_tree():
		snap_to_target(target_node.global_position)


func setup(p_target: Node3D = null, p_camera: Camera3D = null) -> void:
	if p_target != null:
		target_node = p_target
	if p_camera != null:
		camera_node = p_camera
	_ensure_camera()
	_apply_active_preset(true)
	if target_node != null and is_inside_tree() and target_node.is_inside_tree():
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

	if not Engine.is_editor_hint() and auto_contextual_camera and is_inside_tree():
		_evaluate_contextual_camera()

	var next_cam_pos: Vector3 = _core.step_camera(current_pos, t_pos, delta)
	var look_target: Vector3 = _core.get_look_target_from_camera(next_cam_pos)

	if camera_node.is_inside_tree():
		if not is_in_group("follow_camera") and not Engine.is_editor_hint():
			add_to_group("follow_camera")
		var shake_offset: Vector3 = _core.step_shake(delta)
		camera_node.look_at_from_position(next_cam_pos + shake_offset, look_target + (shake_offset * 0.5), Vector3.UP)
	else:
		camera_node.position = next_cam_pos
	camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera_node.fov = _core.fov
	return next_cam_pos


func trigger_shake(intensity: float = 0.22, duration_sec: float = 0.24) -> void:
	if _core != null:
		_core.trigger_shake(intensity, duration_sec)


var _contextual_core := ContextualCameraCore.new()
var _active_npc_focus_node: Node3D = null


func _evaluate_contextual_camera() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var in_boss: bool = false
	for b in tree.get_nodes_in_group("wyvern_boss"):
		if b != null and b.has_method("get_boss_core"):
			var core: WyvernBossCore = b.get_boss_core()
			if core != null and core.is_alive():
				var st: int = core.get_ai_state()
				if st != EnemyAICore.AIState.IDLE and st != EnemyAICore.AIState.RETURNING and st != EnemyAICore.AIState.DEAD:
					in_boss = true
					break

	var in_npc: bool = false
	_active_npc_focus_node = null
	for n in tree.get_nodes_in_group("npc_interactable"):
		if n != null and n.has_method("is_interacting") and n.is_interacting():
			in_npc = true
			_active_npc_focus_node = n as Node3D
			break

	var res: Dictionary = _contextual_core.step_context(in_boss, in_npc)
	if bool(res.get("changed", false)):
		var next_preset: FollowCameraConfig.Preset = res.get("preset", FollowCameraConfig.Preset.DEFAULT)
		if preset != next_preset:
			apply_preset(next_preset, false)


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
	var base_pos: Vector3 = _current_target_pos
	if explicit_target_pos != Vector3.INF:
		base_pos = explicit_target_pos
	elif target_node != null:
		base_pos = target_node.global_position if target_node.is_inside_tree() else target_node.position

	if auto_contextual_camera and _active_npc_focus_node != null and is_instance_valid(_active_npc_focus_node):
		var npc_pos: Vector3 = _active_npc_focus_node.global_position if _active_npc_focus_node.is_inside_tree() else _active_npc_focus_node.position
		var h_off: float = float(_active_npc_focus_node.get("focus_height_offset")) if ("focus_height_offset" in _active_npc_focus_node) else npc_focus_height_offset
		var p_blend: float = float(_active_npc_focus_node.get("focus_player_blend")) if ("focus_player_blend" in _active_npc_focus_node) else npc_focus_player_blend
		return npc_pos.lerp(base_pos, p_blend) + Vector3(0.0, h_off, 0.0)

	return base_pos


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


func _ensure_profile() -> void:
	if camera_profile != null:
		return
	if ResourceLoader.exists(DEFAULT_GLOBAL_PROFILE_PATH):
		var loaded := ResourceLoader.load(DEFAULT_GLOBAL_PROFILE_PATH) as GlobalCameraProfile
		if loaded != null:
			camera_profile = loaded


func _on_camera_profile_changed() -> void:
	_apply_active_preset(true)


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
	elif preset == FollowCameraConfig.Preset.DEFAULT and camera_profile != null:
		cfg = camera_profile.to_follow_camera_config()
		auto_contextual_camera = camera_profile.auto_contextual_camera
		npc_focus_height_offset = camera_profile.npc_focus_height_offset
		npc_focus_player_blend = camera_profile.npc_focus_player_blend
	else:
		cfg = FollowCameraConfig.for_preset(preset)

	_core.apply_config(cfg, immediate)
	_sync_camera_settings()

	if Engine.is_editor_hint() and camera_node != null:
		var preview_target := target_node.position if target_node != null else Vector3.ZERO
		snap_to_target(preview_target)


## Resuelve la Camera3D activa para un nodo, soportando tanto el Viewport directo
## como SubViewports de pixelado retro bajo la escena actual o su árbol propietario.
static func resolve_active_camera_for_node(node: Node) -> Camera3D:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return null
	var vp: Viewport = node.get_viewport()
	if vp != null:
		var direct_cam: Camera3D = vp.get_camera_3d()
		if direct_cam != null:
			return direct_cam
	var tree: SceneTree = node.get_tree()
	var search_roots: Array[Node] = []
	if tree != null and tree.current_scene != null:
		search_roots.append(tree.current_scene)
	if node.owner != null and not search_roots.has(node.owner):
		search_roots.append(node.owner)
	for root_node: Node in search_roots:
		var stack: Array[Node] = [root_node]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is SubViewport:
				var sub_cam: Camera3D = (cur as SubViewport).get_camera_3d()
				if sub_cam != null:
					return sub_cam
			for child: Node in cur.get_children():
				stack.push_back(child)
	return null
