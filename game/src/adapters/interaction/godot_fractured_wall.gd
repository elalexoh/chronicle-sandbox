@tool
class_name GodotFracturedWall
extends Node3D
## Adaptador Editor-First (@tool) para muro falso fracturado destructible.
## Resiste 2 golpes melee (configurable), aplica hitstop + micro-shake y colapsa revelando la zona oculta.

signal wall_hit(wall_id: String, remaining_hits: int)
signal wall_collapsed(wall_id: String)

@export_group("Muro Fracturado")
@export var wall_id: String = "fractured_wall"
@export_range(1, 10, 1) var max_hits: int = 2:
	set(v):
		max_hits = maxi(1, v)
		if _core != null and not Engine.is_editor_hint():
			_core.reset(max_hits)

@export var wall_size: Vector3 = Vector3(2.0, 2.5, 0.7):
	set(v):
		wall_size = Vector3(maxf(0.2, v.x), maxf(0.2, v.y), maxf(0.2, v.z))
		if _core != null:
			_core.set_half_extents(wall_size * 0.5)
		if is_inside_tree():
			_apply_geometry_and_materials()

@export_group("Apariencia Retro NDS")
@export var wall_color: Color = Color(0.46, 0.42, 0.38, 1.0):
	set(v):
		wall_color = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export var crack_color: Color = Color(0.14, 0.10, 0.09, 1.0):
	set(v):
		crack_color = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export var cracked_tint: Color = Color(0.76, 0.60, 0.54, 1.0)
@export var hit_flash_color: Color = Color(1.0, 0.85, 0.65, 1.0)

@export_group("Game Feel (Hitstop & Micro-Shake)")
@export_range(0, 20, 1) var hit_hitstop_frames: int = 4
@export_range(0, 30, 1) var collapse_hitstop_frames: int = 8
@export_range(0.0, 1.0, 0.02) var hit_shake_intensity: float = 0.16
@export_range(0.05, 0.8, 0.02) var hit_shake_duration: float = 0.14
@export_range(0.0, 1.5, 0.02) var collapse_shake_intensity: float = 0.34
@export_range(0.05, 1.0, 0.02) var collapse_shake_duration: float = 0.28

var _core: FracturedWallCore
var _visual_pivot: Node3D
var _wall_mesh: MeshInstance3D
var _crack_front: MeshInstance3D
var _crack_back: MeshInstance3D
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D

var _wall_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _local_shake_timer: float = 0.0
var _flash_timer: float = 0.0
var _cached_player: GodotPlayerController
var _cached_bootstrap: GodotLevelGameplayBootstrap


func _ready() -> void:
	_ensure_nodes()
	_rebuild_core()
	_apply_geometry_and_materials()


func _rebuild_core() -> void:
	_core = FracturedWallCore.new(wall_id, max_hits, wall_size * 0.5)
	_core.hit_hitstop_frames = hit_hitstop_frames
	_core.collapse_hitstop_frames = collapse_hitstop_frames
	_core.hit_shake_intensity = hit_shake_intensity
	_core.hit_shake_duration = hit_shake_duration
	_core.collapse_shake_intensity = collapse_shake_intensity
	_core.collapse_shake_duration = collapse_shake_duration


func get_core() -> FracturedWallCore:
	if _core == null:
		_rebuild_core()
	return _core


func _ensure_nodes() -> void:
	_visual_pivot = get_node_or_null("VisualPivot") as Node3D
	if _visual_pivot == null:
		_visual_pivot = Node3D.new()
		_visual_pivot.name = "VisualPivot"
		add_child(_visual_pivot)

	_wall_mesh = _visual_pivot.get_node_or_null("WallMesh") as MeshInstance3D
	if _wall_mesh == null:
		_wall_mesh = MeshInstance3D.new()
		_wall_mesh.name = "WallMesh"
		_visual_pivot.add_child(_wall_mesh)

	_crack_front = _visual_pivot.get_node_or_null("CrackOverlayFront") as MeshInstance3D
	if _crack_front == null:
		_crack_front = MeshInstance3D.new()
		_crack_front.name = "CrackOverlayFront"
		_visual_pivot.add_child(_crack_front)

	_crack_back = _visual_pivot.get_node_or_null("CrackOverlayBack") as MeshInstance3D
	if _crack_back == null:
		_crack_back = MeshInstance3D.new()
		_crack_back.name = "CrackOverlayBack"
		_visual_pivot.add_child(_crack_back)

	_static_body = get_node_or_null("StaticBody3D") as StaticBody3D
	if _static_body == null:
		_static_body = StaticBody3D.new()
		_static_body.name = "StaticBody3D"
		add_child(_static_body)

	_collision_shape = _static_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "CollisionShape3D"
		_static_body.add_child(_collision_shape)


func _apply_geometry_and_materials() -> void:
	_ensure_nodes()
	var center_y: float = wall_size.y * 0.5

	var box_mesh := _wall_mesh.mesh as BoxMesh
	if box_mesh == null:
		box_mesh = BoxMesh.new()
		_wall_mesh.mesh = box_mesh
	box_mesh.size = wall_size
	_wall_mesh.position = Vector3(0.0, center_y, 0.0)

	if _wall_mat == null:
		_wall_mat = StandardMaterial3D.new()
		_wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_wall_mat.albedo_color = wall_color
	_wall_mesh.material_override = _wall_mat

	if _crack_mat == null:
		_crack_mat = StandardMaterial3D.new()
		_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_crack_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_crack_mat.albedo_color = crack_color

	var crack_box := BoxMesh.new()
	crack_box.size = Vector3(0.14, wall_size.y * 0.72, 0.03)
	var z_offset: float = (wall_size.z * 0.5) + 0.016

	for crack_node in [_crack_front, _crack_back]:
		var sign_z: float = 1.0 if crack_node == _crack_front else -1.0
		crack_node.mesh = crack_box
		crack_node.material_override = _crack_mat
		crack_node.position = Vector3(0.0, center_y, sign_z * z_offset)
		crack_node.rotation = Vector3(0.0, 0.0, 0.28)

	var col_box := _collision_shape.shape as BoxShape3D
	if col_box == null:
		col_box = BoxShape3D.new()
		_collision_shape.shape = col_box
	col_box.size = wall_size
	_collision_shape.position = Vector3(0.0, center_y, 0.0)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _core == null:
		_rebuild_core()

	_step_visual_feedback(delta)

	if _core.is_collapsed():
		return

	var player: GodotPlayerController = _resolve_player()
	if player == null:
		return
	var combat_core: MeleeCombatCore = player.get_combat_core()
	var combat_cfg: MeleeCombatConfig = player.get_combat_config()
	if combat_core == null or combat_cfg == null or not combat_core.is_hitbox_active():
		return

	var loco_core: PlayerLocomotionCore = player.get_locomotion_core()
	var facing_rad: float = loco_core.get_facing_angle_rad() if loco_core != null else player.rotation.y
	var res: Dictionary = _core.try_melee_hit(
		combat_core.get_swing_id(),
		player.global_position,
		facing_rad,
		combat_cfg.melee_reach,
		combat_cfg.melee_arc_dot_threshold,
		global_position,
		combat_core.is_spin_attack(),
		global_rotation.y
	)
	if not bool(res.get("hit", false)):
		return

	_handle_valid_hit(player, combat_core, res)


func _handle_valid_hit(player: GodotPlayerController, combat_core: MeleeCombatCore, res: Dictionary) -> void:
	var hitstop_frames: int = int(res.get("hitstop_frames", 0))
	if hitstop_frames > 0 and combat_core != null:
		combat_core.apply_attacker_hitstop(hitstop_frames)

	var shake_intensity: float = float(res.get("shake_intensity", 0.0))
	var shake_duration: float = float(res.get("shake_duration", 0.0))
	if shake_intensity > 0.0:
		_trigger_camera_shake(shake_intensity, shake_duration)

	var bootstrap: GodotLevelGameplayBootstrap = _resolve_bootstrap()
	if bootstrap != null:
		bootstrap.play_sfx("sfx_hit")

	var collapsed_now: bool = bool(res.get("collapsed", false))
	var remaining: int = int(res.get("remaining_hits", 0))
	wall_hit.emit(wall_id, remaining)

	if collapsed_now:
		_collapse_wall()
	else:
		_local_shake_timer = 0.14
		_flash_timer = 0.10
		if _wall_mat != null:
			_wall_mat.albedo_color = hit_flash_color
		if _crack_front != null:
			_crack_front.scale = Vector3(1.45, 1.08, 1.0)
		if _crack_back != null:
			_crack_back.scale = Vector3(1.45, 1.08, 1.0)


func _collapse_wall() -> void:
	if _collision_shape != null:
		_collision_shape.disabled = true
	if _static_body != null:
		_static_body.collision_layer = 0
		_static_body.collision_mask = 0
	if _visual_pivot != null:
		_visual_pivot.visible = false
	wall_collapsed.emit(wall_id)


func _step_visual_feedback(delta: float) -> void:
	if _visual_pivot == null:
		return
	if _local_shake_timer > 0.0:
		_local_shake_timer = maxf(0.0, _local_shake_timer - delta)
		var jitter: float = 0.06 * (_local_shake_timer / 0.14)
		_visual_pivot.position = Vector3(
			sin(_local_shake_timer * 90.0) * jitter,
			0.0,
			cos(_local_shake_timer * 75.0) * jitter
		)
	elif _visual_pivot.position != Vector3.ZERO:
		_visual_pivot.position = Vector3.ZERO

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and _wall_mat != null and _core != null:
			_wall_mat.albedo_color = cracked_tint if _core.get_state() == FracturedWallCore.STATE_CRACKED else wall_color


func _trigger_camera_shake(intensity: float, duration_sec: float) -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for cam_node in tree.get_nodes_in_group("follow_camera"):
		if cam_node != null and cam_node.has_method("trigger_shake"):
			cam_node.trigger_shake(intensity, duration_sec)


func _resolve_player() -> GodotPlayerController:
	if _cached_player != null and is_instance_valid(_cached_player):
		return _cached_player
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	for p in tree.get_nodes_in_group("player"):
		if p is GodotPlayerController:
			_cached_player = p as GodotPlayerController
			return _cached_player
	_cached_player = _find_player_recursive(tree.current_scene)
	return _cached_player


func _find_player_recursive(root: Node) -> GodotPlayerController:
	if root == null:
		return null
	if root is GodotPlayerController:
		return root as GodotPlayerController
	for child in root.get_children():
		var found: GodotPlayerController = _find_player_recursive(child)
		if found != null:
			return found
	return null


func _resolve_bootstrap() -> GodotLevelGameplayBootstrap:
	if _cached_bootstrap != null and is_instance_valid(_cached_bootstrap):
		return _cached_bootstrap
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return null
	_cached_bootstrap = _find_bootstrap_recursive(tree.current_scene)
	return _cached_bootstrap


func _find_bootstrap_recursive(root: Node) -> GodotLevelGameplayBootstrap:
	if root == null:
		return null
	if root is GodotLevelGameplayBootstrap:
		return root as GodotLevelGameplayBootstrap
	for child in root.get_children():
		var found: GodotLevelGameplayBootstrap = _find_bootstrap_recursive(child)
		if found != null:
			return found
	return null
