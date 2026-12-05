@tool
class_name ForestSplatSandbox
extends Node3D
## Escena dedicada y jugable con paridad 1:1 con ForestLevel para probar Block_0 (Spec 170).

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
	_setup_wind_globals()
	apply_pixel_scale(int(pixel_scale))
	_apply_background_settings()
	call_deferred(&"_bind_terrain_after_ready")

	if Engine.is_editor_hint():
		return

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


func _bind_terrain_after_ready() -> void:
	var splat_mgr: Node = find_child("TerrainSplatManager", true, false)
	if splat_mgr is TerrainSplatManager:
		(splat_mgr as TerrainSplatManager).bind_cyclops_blocks()


func apply_pixel_scale(scale_val: int) -> void:
	var svc: SubViewportContainer = get_node_or_null("SubViewportContainer") as SubViewportContainer
	if svc != null:
		svc.stretch_shrink = maxi(scale_val, 1)


func _apply_background_settings() -> void:
	var world_env: WorldEnvironment = get_node_or_null("SubViewportContainer/SubViewport/World/WorldEnvironment") as WorldEnvironment
	if world_env == null:
		world_env = find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	env.background_mode = Environment.BG_SKY if background_style == 1 else Environment.BG_COLOR
	env.background_color = background_color
	env.fog_enabled = fog_enabled_in_scene


func _setup_wind_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"wind_scale", 0.08)
	RenderingServer.global_shader_parameter_set(&"wind_speed", 0.25)
	RenderingServer.global_shader_parameter_set(&"wind_strength", 0.14)
	RenderingServer.global_shader_parameter_set(&"wind_direction", Vector3(0.85, 0.0, 0.52).normalized())
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var noise_tex := NoiseTexture2D.new()
	noise_tex.width = 128
	noise_tex.height = 128
	noise_tex.seamless = true
	noise_tex.noise = noise
	RenderingServer.global_shader_parameter_set(&"wind_noise", noise_tex)


func _compute_block_spawn_position(world_root: Node) -> Vector3:
	var block: Node3D = world_root.get_node_or_null("Block_0") as Node3D
	if block != null:
		var mi: MeshInstance3D = block.get("mesh_instance") as MeshInstance3D
		if mi != null and mi.mesh != null:
			var aabb: AABB = mi.mesh.get_aabb()
			var local_top := Vector3(
				aabb.position.x + aabb.size.x * 0.5,
				aabb.position.y + aabb.size.y + 0.25,
				aabb.position.z + aabb.size.z * 0.5
			)
			return block.global_transform * local_top
		return block.global_position + Vector3(12.0, 1.25, 12.0)
	return Vector3(-12.0, 0.25, 36.0)


func _setup_runtime_gameplay() -> void:
	var world_root: Node = get_node_or_null("SubViewportContainer/SubViewport/World")
	if world_root == null:
		world_root = self

	_inventory_core = InventoryCore.new()
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Fire", 3)
	_inventory_core.add_item(LootDropConfig.CATEGORY_MAGICITE, "Cure", 2)

	_player = world_root.get_node_or_null("PlayerCharacter") as GodotPlayerController
	if _player == null:
		var player_inst: Node = PLAYER_SCENE.instantiate()
		if player_inst is GodotPlayerController:
			_player = player_inst as GodotPlayerController
			_player.name = "PlayerCharacter"
			_player.position = _compute_block_spawn_position(world_root)
			world_root.add_child(_player)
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
		world_root.add_child(cam_node)

	_camera_adapter = world_root.get_node_or_null("FollowCamera") as GodotFollowCameraAdapter
	if _camera_adapter == null:
		_camera_adapter = GodotFollowCameraAdapter.new()
		_camera_adapter.name = "FollowCamera"
		world_root.add_child(_camera_adapter)
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
	_camera_adapter.setup(_player, cam_node)
	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)

	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HudLayer"
	add_child(hud_layer)

	var sun_light: DirectionalLight3D = world_root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	var world_env: WorldEnvironment = world_root.get_node_or_null("WorldEnvironment") as WorldEnvironment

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
