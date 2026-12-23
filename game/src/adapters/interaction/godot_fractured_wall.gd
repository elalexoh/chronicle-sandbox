@tool
class_name GodotFracturedWall
extends Node3D
## Adaptador Editor-First (@tool) para muro con fracción rompible y textura de grieta retro NDS.
## Compuesto por 2 tramos laterales fijos + 1 sección rompible central (todos ajustables por @export).
## La fracción rompible resiste 2 golpes melee, cambia de textura de grieta al primer golpe
## y al colapsar desaparece dejando los laterales fijos en pie como pasadizo.

signal wall_hit(wall_id: String, remaining_hits: int)
signal wall_collapsed(wall_id: String)

const DEFAULT_CRACK_STAGE1_PATH: String = "res://assets/textures/dungeon/fractured_wall_crack_stage1.png"
const DEFAULT_CRACK_STAGE2_PATH: String = "res://assets/textures/dungeon/fractured_wall_crack_stage2.png"

@export_group("Muro y Fracción Rompible")
@export var wall_id: String = "fractured_wall"
@export_range(1, 10, 1) var max_hits: int = 2:
	set(v):
		max_hits = maxi(1, v)
		if _core != null and not Engine.is_editor_hint():
			_core.reset(max_hits)

@export var wall_size: Vector3 = Vector3(6.0, 2.5, 0.7):
	set(v):
		wall_size = Vector3(maxf(0.2, v.x), maxf(0.2, v.y), maxf(0.2, v.z))
		if is_inside_tree():
			_apply_geometry_and_materials()

@export_range(0.4, 12.0, 0.1) var breakable_width: float = 2.0:
	set(v):
		breakable_width = maxf(0.2, v)
		if is_inside_tree():
			_apply_geometry_and_materials()

@export_range(-6.0, 6.0, 0.1) var breakable_offset_x: float = 0.0:
	set(v):
		breakable_offset_x = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export_group("Apariencia Retro NDS")
@export var wall_color: Color = Color(0.46, 0.42, 0.38, 1.0):
	set(v):
		wall_color = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export var breakable_wall_color: Color = Color(0.50, 0.45, 0.40, 1.0):
	set(v):
		breakable_wall_color = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export var crack_tint: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(v):
		crack_tint = v
		if is_inside_tree():
			_apply_geometry_and_materials()

@export var crack_texture_intact: Texture2D:
	set(v):
		crack_texture_intact = v
		if is_inside_tree():
			_update_crack_texture()

@export var crack_texture_cracked: Texture2D:
	set(v):
		crack_texture_cracked = v
		if is_inside_tree():
			_update_crack_texture()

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

var _fixed_left_root: Node3D
var _fixed_left_mesh: MeshInstance3D
var _fixed_left_body: StaticBody3D
var _fixed_left_col: CollisionShape3D

var _fixed_right_root: Node3D
var _fixed_right_mesh: MeshInstance3D
var _fixed_right_body: StaticBody3D
var _fixed_right_col: CollisionShape3D

var _visual_pivot: Node3D
var _wall_mesh: MeshInstance3D
var _crack_front: MeshInstance3D
var _crack_back: MeshInstance3D
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D

var _fixed_wall_mat: StandardMaterial3D
var _breakable_wall_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D

var _breakable_center_x: float = 0.0
var _local_shake_timer: float = 0.0
var _flash_timer: float = 0.0
var _cached_player: GodotPlayerController
var _cached_bootstrap: GodotLevelGameplayBootstrap


func _ready() -> void:
	_ensure_default_crack_textures()
	_ensure_nodes()
	_rebuild_core()
	_apply_geometry_and_materials()


func _ensure_default_crack_textures() -> void:
	if crack_texture_intact == null and ResourceLoader.exists(DEFAULT_CRACK_STAGE1_PATH):
		crack_texture_intact = load(DEFAULT_CRACK_STAGE1_PATH) as Texture2D
	if crack_texture_cracked == null and ResourceLoader.exists(DEFAULT_CRACK_STAGE2_PATH):
		crack_texture_cracked = load(DEFAULT_CRACK_STAGE2_PATH) as Texture2D


func get_wall_layout() -> Dictionary:
	return FracturedWallCore.compute_wall_layout(wall_size, breakable_width, breakable_offset_x)


func get_current_crack_texture() -> Texture2D:
	if _core != null and _core.get_state() == FracturedWallCore.STATE_CRACKED and crack_texture_cracked != null:
		return crack_texture_cracked
	return crack_texture_intact


func _rebuild_core() -> void:
	var layout: Dictionary = get_wall_layout()
	var bw: float = float(layout.get("breakable_width", breakable_width))
	_breakable_center_x = float(layout.get("breakable_center_x", 0.0))
	_core = FracturedWallCore.new(wall_id, max_hits, Vector3(bw * 0.5, wall_size.y * 0.5, wall_size.z * 0.5))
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
	# Fixed left section
	_fixed_left_root = get_node_or_null("FixedLeftSection") as Node3D
	if _fixed_left_root == null:
		_fixed_left_root = Node3D.new()
		_fixed_left_root.name = "FixedLeftSection"
		add_child(_fixed_left_root)

	_fixed_left_mesh = _fixed_left_root.get_node_or_null("LeftWallMesh") as MeshInstance3D
	if _fixed_left_mesh == null:
		_fixed_left_mesh = MeshInstance3D.new()
		_fixed_left_mesh.name = "LeftWallMesh"
		_fixed_left_root.add_child(_fixed_left_mesh)

	_fixed_left_body = _fixed_left_root.get_node_or_null("LeftStaticBody") as StaticBody3D
	if _fixed_left_body == null:
		_fixed_left_body = StaticBody3D.new()
		_fixed_left_body.name = "LeftStaticBody"
		_fixed_left_root.add_child(_fixed_left_body)

	_fixed_left_col = _fixed_left_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _fixed_left_col == null:
		_fixed_left_col = CollisionShape3D.new()
		_fixed_left_col.name = "CollisionShape3D"
		_fixed_left_body.add_child(_fixed_left_col)

	# Fixed right section
	_fixed_right_root = get_node_or_null("FixedRightSection") as Node3D
	if _fixed_right_root == null:
		_fixed_right_root = Node3D.new()
		_fixed_right_root.name = "FixedRightSection"
		add_child(_fixed_right_root)

	_fixed_right_mesh = _fixed_right_root.get_node_or_null("RightWallMesh") as MeshInstance3D
	if _fixed_right_mesh == null:
		_fixed_right_mesh = MeshInstance3D.new()
		_fixed_right_mesh.name = "RightWallMesh"
		_fixed_right_root.add_child(_fixed_right_mesh)

	_fixed_right_body = _fixed_right_root.get_node_or_null("RightStaticBody") as StaticBody3D
	if _fixed_right_body == null:
		_fixed_right_body = StaticBody3D.new()
		_fixed_right_body.name = "RightStaticBody"
		_fixed_right_root.add_child(_fixed_right_body)

	_fixed_right_col = _fixed_right_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _fixed_right_col == null:
		_fixed_right_col = CollisionShape3D.new()
		_fixed_right_col.name = "CollisionShape3D"
		_fixed_right_body.add_child(_fixed_right_col)

	# Breakable center section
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
	_ensure_default_crack_textures()
	_ensure_nodes()

	var layout: Dictionary = get_wall_layout()
	var center_y: float = wall_size.y * 0.5
	var left_w: float = float(layout["left_width"])
	var left_cx: float = float(layout["left_center_x"])
	var bw: float = float(layout["breakable_width"])
	var b_cx: float = float(layout["breakable_center_x"])
	var right_w: float = float(layout["right_width"])
	var right_cx: float = float(layout["right_center_x"])
	_breakable_center_x = b_cx

	if _core != null:
		_core.set_half_extents(Vector3(bw * 0.5, wall_size.y * 0.5, wall_size.z * 0.5))

	if _fixed_wall_mat == null:
		_fixed_wall_mat = StandardMaterial3D.new()
		_fixed_wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_fixed_wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fixed_wall_mat.albedo_color = wall_color

	if _breakable_wall_mat == null:
		_breakable_wall_mat = StandardMaterial3D.new()
		_breakable_wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_breakable_wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if _flash_timer <= 0.0:
		var is_cracked: bool = (_core != null and _core.get_state() == FracturedWallCore.STATE_CRACKED)
		_breakable_wall_mat.albedo_color = cracked_tint if is_cracked else breakable_wall_color

	_configure_fixed_section(_fixed_left_root, _fixed_left_mesh, _fixed_left_body, _fixed_left_col, left_w, left_cx, center_y)
	_configure_fixed_section(_fixed_right_root, _fixed_right_mesh, _fixed_right_body, _fixed_right_col, right_w, right_cx, center_y)

	# Breakable section mesh + collider
	_visual_pivot.position = Vector3(b_cx, 0.0, 0.0)
	var b_box := _wall_mesh.mesh as BoxMesh
	if b_box == null:
		b_box = BoxMesh.new()
		_wall_mesh.mesh = b_box
	b_box.size = Vector3(bw, wall_size.y, wall_size.z)
	_wall_mesh.position = Vector3(0.0, center_y, 0.0)
	_wall_mesh.material_override = _breakable_wall_mat

	var col_box := _collision_shape.shape as BoxShape3D
	if col_box == null:
		col_box = BoxShape3D.new()
		_collision_shape.shape = col_box
	col_box.size = Vector3(bw, wall_size.y, wall_size.z)
	_collision_shape.position = Vector3(b_cx, center_y, 0.0)

	# Crack texture overlays (front and back faces)
	if _crack_mat == null:
		_crack_mat = StandardMaterial3D.new()
		_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_crack_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_crack_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_crack_mat.albedo_color = crack_tint

	var quad := QuadMesh.new()
	quad.size = Vector2(bw, wall_size.y)
	var z_offset: float = (wall_size.z * 0.5) + 0.012

	_crack_front.mesh = quad
	_crack_front.material_override = _crack_mat
	_crack_front.position = Vector3(0.0, center_y, z_offset)
	_crack_front.rotation = Vector3.ZERO
	_crack_front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_crack_back.mesh = quad
	_crack_back.material_override = _crack_mat
	_crack_back.position = Vector3(0.0, center_y, -z_offset)
	_crack_back.rotation = Vector3(0.0, PI, 0.0)
	_crack_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_update_crack_texture()


func _configure_fixed_section(
	root: Node3D,
	mesh_inst: MeshInstance3D,
	body: StaticBody3D,
	col: CollisionShape3D,
	section_width: float,
	center_x: float,
	center_y: float
) -> void:
	var enabled: bool = section_width > 0.01
	root.visible = enabled
	body.collision_layer = 1 if enabled else 0
	body.collision_mask = 1 if enabled else 0
	col.disabled = not enabled
	if not enabled:
		return

	var box := mesh_inst.mesh as BoxMesh
	if box == null:
		box = BoxMesh.new()
		mesh_inst.mesh = box
	box.size = Vector3(section_width, wall_size.y, wall_size.z)
	mesh_inst.position = Vector3(center_x, center_y, 0.0)
	mesh_inst.material_override = _fixed_wall_mat

	var shape := col.shape as BoxShape3D
	if shape == null:
		shape = BoxShape3D.new()
		col.shape = shape
	shape.size = Vector3(section_width, wall_size.y, wall_size.z)
	col.position = Vector3(center_x, center_y, 0.0)


func _update_crack_texture() -> void:
	var tex: Texture2D = get_current_crack_texture()
	if _crack_mat != null:
		_crack_mat.albedo_texture = tex
		_crack_mat.albedo_color = crack_tint
	var show_crack: bool = tex != null and (_core == null or not _core.is_collapsed())
	if _crack_front != null:
		_crack_front.visible = show_crack
	if _crack_back != null:
		_crack_back.visible = show_crack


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
	var breakable_world_pos: Vector3 = to_global(Vector3(_breakable_center_x, 0.0, 0.0))
	var res: Dictionary = _core.try_melee_hit(
		combat_core.get_swing_id(),
		player.global_position,
		facing_rad,
		combat_cfg.melee_reach,
		combat_cfg.melee_arc_dot_threshold,
		breakable_world_pos,
		combat_core.is_spin_attack(),
		global_rotation.y
	)
	if not bool(res.get("hit", false)):
		return

	_handle_valid_hit(player, combat_core, res)


func _handle_valid_hit(_player: GodotPlayerController, combat_core: MeleeCombatCore, res: Dictionary) -> void:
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
		if _breakable_wall_mat != null:
			_breakable_wall_mat.albedo_color = hit_flash_color
		_update_crack_texture()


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
	var base_pos := Vector3(_breakable_center_x, 0.0, 0.0)
	if _local_shake_timer > 0.0:
		_local_shake_timer = maxf(0.0, _local_shake_timer - delta)
		var jitter: float = 0.06 * (_local_shake_timer / 0.14)
		_visual_pivot.position = base_pos + Vector3(
			sin(_local_shake_timer * 90.0) * jitter,
			0.0,
			cos(_local_shake_timer * 75.0) * jitter
		)
	elif _visual_pivot.position != base_pos:
		_visual_pivot.position = base_pos

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and _breakable_wall_mat != null and _core != null:
			_breakable_wall_mat.albedo_color = cracked_tint if _core.get_state() == FracturedWallCore.STATE_CRACKED else breakable_wall_color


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
