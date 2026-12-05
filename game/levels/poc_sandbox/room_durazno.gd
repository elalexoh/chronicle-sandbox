@tool
class_name RoomDurazno
extends Node3D
## Nivel jugable RoomDurazno con paridad 1:1 (Editor-First, pixelado en SubViewport,
## fondo negro configurable, bordes con colisión, TP movible al Hub y GodotLevelGameplayBootstrap).

const PLAYER_SCENE: PackedScene = preload("res://src/scenes/player/player_character.tscn")

enum PixelScaleChoice {
	SCALE_1X = 1,
	SCALE_2X = 2,
	SCALE_3X = 3,
	SCALE_4X = 4,
	SCALE_6X = 6,
	SCALE_8X = 8,
}

@export_group("Pixelado y Render")
@export var pixel_scale: PixelScaleChoice = PixelScaleChoice.SCALE_2X:
	set(value):
		pixel_scale = value
		apply_pixel_scale(int(pixel_scale))

@export_group("Fondo de Escena")
@export_enum("Color Sólido", "Cielo") var background_style: int = 0:
	set(value):
		background_style = value
		_apply_background_settings()
@export var background_color: Color = Color(0.0, 0.0, 0.0, 1.0):
	set(value):
		background_color = value
		_apply_background_settings()
@export var fog_enabled_in_scene: bool = false:
	set(value):
		fog_enabled_in_scene = value
		_apply_background_settings()

var _player: GodotPlayerController = null
var _camera_adapter: GodotFollowCameraAdapter = null
var _bootstrap_gameplay: GodotLevelGameplayBootstrap = null
var _inventory_core: InventoryCore = null


func _ready() -> void:
	apply_pixel_scale(int(pixel_scale))
	_apply_background_settings()

	if Engine.is_editor_hint():
		return

	var tree: SceneTree = get_tree()
	if tree != null:
		tree.debug_collisions_hint = false
	_setup_border_walls()
	_setup_runtime_gameplay()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var dt: float = minf(delta, 0.05)
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.step_frame(dt)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _bootstrap_gameplay != null and _bootstrap_gameplay.is_ui_blocked():
		return
	var dt: float = minf(delta, 0.05)
	if _player != null and _camera_adapter != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		_camera_adapter.step(dt, p_pos)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if _bootstrap_gameplay != null and _bootstrap_gameplay.handle_unhandled_input(event):
		get_viewport().set_input_as_handled()


func apply_pixel_scale(scale_val: int) -> void:
	var svc: SubViewportContainer = get_node_or_null("SubViewportContainer") as SubViewportContainer
	if svc != null:
		svc.stretch_shrink = maxi(scale_val, 1)


func _apply_background_settings() -> void:
	var world_env: WorldEnvironment = find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	env.background_mode = Environment.BG_SKY if background_style == 1 else Environment.BG_COLOR
	env.background_color = background_color
	env.fog_enabled = fog_enabled_in_scene


func _get_block_world_aabb(block: Node3D) -> AABB:
	var mi: MeshInstance3D = block.get("mesh_instance") as MeshInstance3D
	if mi != null and mi.mesh != null:
		return block.global_transform * mi.mesh.get_aabb()
	var mvd: Variant = block.get("mesh_vector_data")
	if mvd != null and mvd.has_method("get_aabb"):
		var local_aabb: AABB = mvd.get_aabb()
		return Transform3D(Basis.IDENTITY, block.position) * local_aabb
	return AABB(block.position, Vector3(2.0, 1.0, 2.0))


func _compute_block_spawn_position() -> Vector3:
	var block: Node3D = get_node_or_null("Block_0") as Node3D
	if block != null:
		var aabb: AABB = _get_block_world_aabb(block)
		return Vector3(
			aabb.position.x + aabb.size.x * 0.5,
			aabb.position.y + aabb.size.y + 0.15,
			aabb.position.z + aabb.size.z * 0.5
		)
	return Vector3(0.0, 0.25, 0.0)


func _setup_border_walls() -> void:
	var old_walls: Node = get_node_or_null("BorderWalls")
	if old_walls != null:
		old_walls.queue_free()

	var block_aabbs: Array[AABB] = []
	for child: Node in get_children():
		if child is Node3D and child.name.begins_with("Block_"):
			block_aabbs.append(_get_block_world_aabb(child as Node3D))

	if block_aabbs.is_empty():
		return

	var walls_root := StaticBody3D.new()
	walls_root.name = "BorderWalls"
	add_child(walls_root)

	const WALL_THICKNESS: float = 0.4
	const WALL_HEIGHT: float = 4.0
	const EDGE_EPS: float = 0.35
	const HEIGHT_TOL: float = 1.25

	for i in range(block_aabbs.size()):
		var b: AABB = block_aabbs[i]
		var min_x: float = b.position.x
		var max_x: float = b.position.x + b.size.x
		var min_z: float = b.position.z
		var max_z: float = b.position.z + b.size.z
		var top_y: float = b.position.y + b.size.y

		var has_west := false
		var has_east := false
		var has_north := false
		var has_south := false

		for j in range(block_aabbs.size()):
			if i == j:
				continue
			var o: AABB = block_aabbs[j]
			var o_top: float = o.position.y + o.size.y
			if absf(o_top - top_y) > HEIGHT_TOL:
				continue
			var o_min_x: float = o.position.x
			var o_max_x: float = o.position.x + o.size.x
			var o_min_z: float = o.position.z
			var o_max_z: float = o.position.z + o.size.z

			var z_overlap: float = minf(max_z, o_max_z) - maxf(min_z, o_min_z)
			if z_overlap > 0.25:
				if absf(o_max_x - min_x) <= EDGE_EPS or (o_min_x < min_x and o_max_x > min_x):
					has_west = true
				if absf(o_min_x - max_x) <= EDGE_EPS or (o_min_x < max_x and o_max_x > max_x):
					has_east = true

			var x_overlap: float = minf(max_x, o_max_x) - maxf(min_x, o_min_x)
			if x_overlap > 0.25:
				if absf(o_max_z - min_z) <= EDGE_EPS or (o_min_z < min_z and o_max_z > min_z):
					has_north = true
				if absf(o_min_z - max_z) <= EDGE_EPS or (o_min_z < max_z and o_max_z > max_z):
					has_south = true

		var center_x: float = (min_x + max_x) * 0.5
		var center_z: float = (min_z + max_z) * 0.5
		var wall_y: float = top_y + WALL_HEIGHT * 0.5 - 0.5

		if not has_west:
			_add_wall_shape(walls_root, Vector3(min_x - WALL_THICKNESS * 0.5, wall_y, center_z), Vector3(WALL_THICKNESS, WALL_HEIGHT, b.size.z + WALL_THICKNESS))
		if not has_east:
			_add_wall_shape(walls_root, Vector3(max_x + WALL_THICKNESS * 0.5, wall_y, center_z), Vector3(WALL_THICKNESS, WALL_HEIGHT, b.size.z + WALL_THICKNESS))
		if not has_north:
			_add_wall_shape(walls_root, Vector3(center_x, wall_y, min_z - WALL_THICKNESS * 0.5), Vector3(b.size.x + WALL_THICKNESS, WALL_HEIGHT, WALL_THICKNESS))
		if not has_south:
			_add_wall_shape(walls_root, Vector3(center_x, wall_y, max_z + WALL_THICKNESS * 0.5), Vector3(b.size.x + WALL_THICKNESS, WALL_HEIGHT, WALL_THICKNESS))


func _add_wall_shape(walls_root: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = pos
	walls_root.add_child(col)


func _setup_runtime_gameplay() -> void:
	_inventory_core = InventoryCore.new()
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Fire", 3)
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Cure", 2)

	_player = get_node_or_null("PlayerCharacter") as GodotPlayerController
	if _player == null:
		var player_inst: Node = PLAYER_SCENE.instantiate()
		if player_inst is GodotPlayerController:
			_player = player_inst as GodotPlayerController
			_player.name = "PlayerCharacter"
			_player.position = _compute_block_spawn_position()
			add_child(_player)
	if _player != null:
		_player.setup(null, 1.4, 0.35)
		var session_path: String = PlayerSessionCore.get_active_model_path()
		if session_path != "":
			_player.switch_model(session_path)
		_player.enable_auto_physics_step(true)

	var cam_node: Camera3D = get_node_or_null("SubViewportContainer/SubViewport/MainCamera3D") as Camera3D
	if cam_node == null:
		cam_node = find_child("MainCamera3D", true, false) as Camera3D
	if cam_node == null:
		cam_node = Camera3D.new()
		cam_node.name = "MainCamera3D"
		cam_node.current = true
		add_child(cam_node)

	_camera_adapter = get_node_or_null("FollowCamera") as GodotFollowCameraAdapter
	if _camera_adapter == null:
		_camera_adapter = GodotFollowCameraAdapter.new()
		_camera_adapter.name = "FollowCamera"
		add_child(_camera_adapter)
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
	_camera_adapter.setup(_player, cam_node)
	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)

	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HudLayer"
	add_child(hud_layer)

	var sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	var world_env: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(
		self,
		_player,
		_camera_adapter,
		null,
		_inventory_core,
		hud_layer,
		{
			"allow_party": true,
			"spawn_ally_in_scene": true,
			"allow_magic": true,
			"return_scene_path": PlayerSessionCore.SCENE_HUB,
			"allow_camera_shortcuts": true,
			"allow_sun_control": true,
			"allow_colorimetry_shortcuts": true,
			"sun_light_node": sun_light,
			"world_environment_node": world_env,
		}
	)
	_bootstrap_gameplay.leader_changed.connect(func(_id: String, new_leader: GodotPlayerController) -> void:
		if new_leader != null:
			_player = new_leader
	)
	_bootstrap_gameplay.pause_state_changed.connect(func(open_now: bool) -> void:
		if _player != null:
			_player.enable_auto_physics_step(not open_now)
	)


func get_gameplay_bootstrap() -> GodotLevelGameplayBootstrap:
	return _bootstrap_gameplay
