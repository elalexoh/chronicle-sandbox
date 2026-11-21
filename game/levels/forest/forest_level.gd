@tool
class_name ForestLevel
extends Node3D
## Controlador del nivel Bosque (Forest Level - 3D Pixel Art & Shaders Showcase).
## Incorpora el personaje jugable desacoplado (GodotPlayerController - Clavat Knight),
## suelo con colisión física, seguimiento de cámara, control en vivo del pixelado,
## presets de colorimetría cinematográfica (Painted Valley), simulación de viento,
## sistema de magia elemental con Target Ring y Menú de Pausa START unificado estilo Ring of Fates.

const DryGrassPatchesCoreScript := preload("res://src/core/forest/dry_grass_patches_core.gd")
const DryGrassPatchMarkerScript := preload("res://src/adapters/props/godot_dry_grass_patch_marker.gd")
const CloudShadowCoreScript := preload("res://src/core/environment/cloud_shadow_core.gd")
const CloudShadowCasterScript := preload("res://src/adapters/props/godot_cloud_shadow_caster.gd")

enum PresetChoice {
	NOON = 0,
	AFTERNOON = 1,
	GOLDEN_HOUR = 2,
	SUNSET = 3,
	CUSTOM = 4,
}

enum WindLevelChoice {
	CALM = 0,
	BREEZE = 1,
	NORMAL = 2,
	STRONG = 3,
	GALE = 4,
}

enum PixelScaleChoice {
	SCALE_1X = 1,
	SCALE_2X = 2,
	SCALE_3X = 3,
	SCALE_4X = 4,
	SCALE_6X = 6,
	SCALE_8X = 8,
}

enum SkyModeChoice {
	PROCEDURAL = 0,
	GODOT_SKYS = 1,
	PAINTED_VALLEY = 2,
}

enum PlayerModelChoice {
	DURAZNO = 0,
	KENNEY_CUBITO = 1,
	ANNIA_MIXAMO = 2,
	KAYKIT_KNIGHT = 3,
	SKELETON_WARRIOR = 4,
	KENNEY_ORC = 5,
	CUSTOM_FILE = 6,
}

const PRESET_MODEL_PATHS: Dictionary = {
	PlayerModelChoice.DURAZNO: "res://assets/models/characters/durazno/Durazno_Walking.fbx",
	PlayerModelChoice.KENNEY_CUBITO: "res://assets/models/characters/kenney_character.glb",
	PlayerModelChoice.ANNIA_MIXAMO: "res://assets/models/characters/deeply/Annia.fbx",
	PlayerModelChoice.KAYKIT_KNIGHT: "res://assets/models/characters/kaykit_knight.glb",
	PlayerModelChoice.SKELETON_WARRIOR: "res://assets/models/characters/kaykit_skeleton_warrior.glb",
	PlayerModelChoice.KENNEY_ORC: "res://assets/models/characters/kenney_orc.glb",
}

# ==============================================================================
# PROPIEDADES EXPORTADAS AL INSPECTOR (GAME DESIGN FIRST & LIVE PREVIEW)
# ==============================================================================

@export_group("Atmósfera y Presets")
@export var sky_mode: SkyModeChoice = SkyModeChoice.PROCEDURAL:
	set(value):
		sky_mode = value
		_apply_sky_mode()

@export var preset: PresetChoice = PresetChoice.NOON:
	set(value):
		preset = value
		if preset != PresetChoice.CUSTOM:
			_current_preset_index = int(preset)
			if not override_preset_colors:
				_sync_inspector_colors_from_preset(_current_preset_index)
		_apply_active_settings()

@export var override_preset_colors: bool = false:
	set(value):
		override_preset_colors = value
		_apply_active_settings()

@export_group("Follaje de Árboles (Especies)")
@export var oak_leaves_color: Color = Color(0.365, 0.659, 0.176, 1.0):
	set(value):
		oak_leaves_color = value
		_apply_active_settings()

@export var araguaney_leaves_color: Color = Color(0.94, 0.72, 0.05, 1.0):
	set(value):
		araguaney_leaves_color = value
		_apply_active_settings()

@export_range(1.0, 8.0, 1.0) var araguaney_light_steps: float = 4.0:
	set(value):
		araguaney_light_steps = value
		if _leaves_araguaney_mat != null:
			_leaves_araguaney_mat.set_shader_parameter("light_steps", araguaney_light_steps)

@export_group("Vegetación y Suelo")
@export var ground_color: Color = Color(0.102, 0.690, 0.212, 1.0):
	set(value):
		ground_color = value
		_apply_active_settings()

@export var grass_color: Color = Color(0.102, 0.690, 0.212, 1.0):
	set(value):
		grass_color = value
		_apply_active_settings()

@export var flower_tint_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		flower_tint_color = value
		_apply_active_settings()

@export_group("Parches de Pasto Seco")
@export var dry_patches_enabled: bool = true:
	set(value):
		dry_patches_enabled = value
		sync_dry_grass_patches()

@export var dry_ground_color: Color = Color(0.56, 0.50, 0.19, 1.0):
	set(value):
		dry_ground_color = value
		sync_dry_grass_patches()

@export var dry_grass_color: Color = Color(0.56, 0.50, 0.19, 1.0):
	set(value):
		dry_grass_color = value
		sync_dry_grass_patches()

@export_range(0.0, 16.0, 1.0) var dry_quantize_steps: float = 0.0:
	set(value):
		dry_quantize_steps = value
		sync_dry_grass_patches()

@export_group("Sombras de Nubes")
@export var cloud_shadows_enabled: bool = true:
	set(value):
		cloud_shadows_enabled = value
		sync_cloud_shadows()

@export_range(0.0, 15.0, 0.1) var cloud_speed: float = 2.8

@export var cloud_follow_wind: bool = true

@export_range(-180.0, 180.0, 1.0) var cloud_direction_degrees: float = 25.0

@export_range(0.0, 3.0, 0.05) var cloud_sway_amplitude: float = 0.45

@export_range(0.0, 10.0, 0.1) var cloud_rotation_deg_per_sec: float = 1.2

@export var preview_cloud_motion_in_editor: bool = false

@export_range(8.0, 45.0, 0.5) var cloud_altitude_y: float = 18.0:
	set(value):
		cloud_altitude_y = value
		sync_cloud_shadows()

@export_range(15.0, 100.0, 1.0) var cloud_wrap_extent: float = 45.0

@export_range(0.25, 3.0, 0.05) var cloud_global_scale: float = 1.0:
	set(value):
		cloud_global_scale = value
		sync_cloud_shadows()

@export_group("Viento y Clima")
@export var wind_level: WindLevelChoice = WindLevelChoice.NORMAL:
	set(value):
		wind_level = value
		if _wind_controller != null:
			_wind_controller.set_level_index(int(wind_level))
			_sync_wind_shader()

@export_range(0.001, 0.05, 0.001) var fog_density: float = 0.007:
	set(value):
		fog_density = value
		_apply_active_settings()

@export var fog_color: Color = Color(0.40, 0.67, 0.85, 1.0):
	set(value):
		fog_color = value
		_apply_active_settings()

@export_group("Cámara y Pixelado Retro")
@export var override_global_settings: bool = false
@export var camera_preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT:
	set(value):
		camera_preset = value
		if _camera_adapter != null:
			_camera_adapter.apply_preset(camera_preset, Engine.is_editor_hint())
		elif _camera_core != null:
			_camera_core.apply_preset(camera_preset, Engine.is_editor_hint())

@export var pixel_scale: PixelScaleChoice = PixelScaleChoice.SCALE_2X:
	set(value):
		pixel_scale = value
		var target_scale := int(pixel_scale)
		for i in range(_pixel_scales.size()):
			if _pixel_scales[i] == target_scale:
				_current_scale_index = i
				break
		if _subviewport_container != null:
			_subviewport_container.stretch_shrink = target_scale

@export_group("Físicas y Colisiones de Obstáculos")
@export var enable_obstacle_collisions: bool = true:
	set(value):
		enable_obstacle_collisions = value
		_sync_obstacle_collisions_state()

@export_range(0.3, 2.5, 0.05) var tree_collision_radius: float = 0.75
@export_range(1.0, 6.0, 0.1) var tree_collision_height: float = 3.0
@export_range(0.3, 2.5, 0.05) var rock_collision_radius: float = 0.85
@export_range(0.5, 3.0, 0.1) var rock_collision_height: float = 1.2

@export_group("Props Interactivos")
@export var chronicle_prop_node: GodotChronicleProp

@export_group("Personaje Jugable")
@export var player_node: GodotPlayerController
@export var player_model_preset: PlayerModelChoice = PlayerModelChoice.DURAZNO:
	set(value):
		player_model_preset = value
		if player_model_preset != PlayerModelChoice.CUSTOM_FILE:
			player_model_path = PRESET_MODEL_PATHS.get(player_model_preset, player_model_path)
		elif _player != null and player_model_path != "":
			_player.switch_model(player_model_path)

@export_file("*.glb", "*.fbx") var player_model_path: String = "res://assets/models/characters/durazno/Durazno_Walking.fbx":
	set(value):
		player_model_path = value
		if _player != null and player_model_path != "":
			_player.switch_model(player_model_path)

@export_group("Player Locomotion & Jump")
@export_range(2.0, 20.0, 0.1) var player_jump_velocity: float = 8.0:
	set(value):
		player_jump_velocity = value
		if _player != null:
			_player.jump_velocity = value
@export_range(5.0, 50.0, 0.5) var player_gravity: float = 26.666668:
	set(value):
		player_gravity = value
		if _player != null:
			_player.gravity = value
@export_range(1.0, 10.0, 0.1) var player_move_speed: float = 4.5:
	set(value):
		player_move_speed = value
		if _player != null:
			_player.move_speed = value

@export_group("Player Animation Transitions & Landing")
@export_range(0.02, 0.30, 0.01) var player_animation_blend_time: float = 0.10:
	set(value):
		player_animation_blend_time = value
		if _player != null:
			_player.animation_blend_time = value
@export_range(0.0, 0.12, 0.005) var player_landing_squash_depth: float = 0.04:
	set(value):
		player_landing_squash_depth = value
		if _player != null:
			_player.landing_squash_depth = value
@export_range(5.0, 50.0, 1.0) var player_landing_recovery_speed: float = 24.0:
	set(value):
		player_landing_recovery_speed = value
		if _player != null:
			_player.landing_recovery_speed = value

@export_group("Encuentro con Jefe (Editor-Friendly)")
@export var wyvern_boss_node: GodotWyvernBoss

@onready var _subviewport_container: SubViewportContainer = get_node_or_null("SubViewportContainer")
@onready var _subviewport: SubViewport = get_node_or_null("SubViewportContainer/SubViewport")
@onready var _world: Node3D = get_node_or_null("SubViewportContainer/SubViewport/World")
@onready var _camera: Camera3D = get_node_or_null("SubViewportContainer/SubViewport/Camera3D")
@onready var _ground: MeshInstance3D = get_node_or_null("SubViewportContainer/SubViewport/World/Ground")
@onready var _sun: DirectionalLight3D = get_node_or_null("SubViewportContainer/SubViewport/DirectionalLight3D")
@onready var _environment_node: WorldEnvironment = get_node_or_null("SubViewportContainer/SubViewport/WorldEnvironment")

var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _hud_layer: CanvasLayer
var _hud_container: Control
var _hud_label: Label
var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]
var _current_scale_index: int = 1 ## Índice 1 = 2x (por defecto solicitado)

var _colorimetry_core := ForestColorimetryCore.new()
var _current_preset_index: int = 0 ## 0 = Noon, 1 = Afternoon, 2 = Golden Hour, 3 = Sunset
var _wind_controller := WindControllerCore.new()
var _perf_monitor := PerformanceMonitorCore.new()
var _input_device := InputDeviceCore.new()
var _is_hud_detailed: bool = false
var _perf_timer: float = 0.0
var _last_perf_line: String = ""

# Sistemas RPG desacoplados (Paridad con Mazmorra Tutorial)
var _inventory_core: InventoryCore
var _stats_core: ClavatStatsCore
var _magic_caster_core: MagicCasterCore
var _magic_visual_adapter: GodotMagicVisualAdapter
var _start_menu_core: StartMenuCore
var _chronicle_prop: GodotChronicleProp
var _wyvern_boss: GodotWyvernBoss
var _hub_return_portal: ReturnCrystalPortal
var _screen_transition: GodotScreenTransitionAdapter

# Nodos UI del Menú Modal START (Maquetación Clásica JRPG Config)
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _menu_stick_nav_y: bool = false
var _menu_stick_nav_x: bool = false

# Recursos de materiales de vegetación para tintado en caliente
var _leaves_mat: ShaderMaterial
var _leaves_araguaney_mat: ShaderMaterial
var _grass_mat: ShaderMaterial
var _grass_tall_mat: ShaderMaterial
var _flower_mat: ShaderMaterial
var _leaf_particle_mat: StandardMaterial3D
var _leaf_araguaney_particle_mat: StandardMaterial3D

# Efectos de Detonación Mágica y Combate (Screen Shake sutil y Onda de Choque en Pasto)
var _shockwave_pos: Vector3 = Vector3(9999.0, 9999.0, 9999.0)
var _shockwave_radius: float = 0.0
var _shockwave_timer: float = 0.0
var _shockwave_duration: float = 0.35
var _shockwave_max_radius: float = 6.0
var _shockwave_strength_mult: float = 1.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.15
var _shake_amplitude: float = 0.08


func _ready() -> void:
	_setup_materials()
	if Engine.is_editor_hint():
		_apply_active_settings()
		return

	_setup_ground_collision()
	_setup_obstacle_collisions()
	_setup_player()
	_setup_camera()
	_setup_magic_and_start_menu()
	_setup_wyvern_boss_node()
	_setup_hub_return_portal()
	_input_device.device_changed.connect(func(_dev: int) -> void:
		_update_hud_text()
		_refresh_start_menu_ui()
	)
	_setup_hud()
	_build_rof_start_menu()
	if not override_global_settings:
		set_pixel_scale(PlayerSessionCore.get_active_pixel_scale())
		_apply_menu_preferences()
	else:
		if _player != null:
			_player.move_speed = player_move_speed
			_player.jump_velocity = player_jump_velocity
			_player.gravity = player_gravity
		set_pixel_scale(int(pixel_scale))
	_apply_active_settings()
	_sync_wind_shader()


func _sync_inspector_colors_from_preset(p_index: int) -> void:
	if _colorimetry_core == null:
		return
	var p: Dictionary = _colorimetry_core.get_preset_by_index(p_index)
	if p.is_empty():
		return
	oak_leaves_color = p.get("leaves_color", oak_leaves_color)
	araguaney_leaves_color = p.get("araguaney_leaves_color", araguaney_leaves_color)
	ground_color = p.get("ground_color", ground_color)
	dry_ground_color = p.get("dry_ground_color", dry_ground_color)
	grass_color = p.get("grass_color", grass_color)
	dry_grass_color = p.get("dry_grass_color", dry_grass_color)
	flower_tint_color = p.get("flower_color", flower_tint_color)
	fog_color = p.get("fog_color", fog_color)
	fog_density = float(p.get("fog_density", fog_density))


func _apply_sky_mode() -> void:
	if _environment_node == null or _environment_node.environment == null:
		return
	var env: Environment = _environment_node.environment
	match sky_mode:
		SkyModeChoice.PROCEDURAL:
			var sky_mat := ProceduralSkyMaterial.new()
			var sky_res := Sky.new()
			sky_res.sky_material = sky_mat
			env.sky = sky_res
		SkyModeChoice.GODOT_SKYS:
			var shader_path := "res://src/shaders/sky/godot_sky.gdshader"
			if ResourceLoader.exists(shader_path):
				var shader := load(shader_path) as Shader
				if shader != null:
					var sky_mat := ShaderMaterial.new()
					sky_mat.shader = shader
					var sky_res := Sky.new()
					sky_res.sky_material = sky_mat
					env.sky = sky_res
		SkyModeChoice.PAINTED_VALLEY:
			var shader_path := "res://src/shaders/sky/painted_sky.gdshader"
			if ResourceLoader.exists(shader_path):
				var shader := load(shader_path) as Shader
				if shader != null:
					var sky_mat := ShaderMaterial.new()
					sky_mat.shader = shader
					var sky_res := Sky.new()
					sky_res.sky_material = sky_mat
					env.sky = sky_res
	_apply_active_settings()


func _apply_active_settings() -> void:
	if _leaves_mat == null or _grass_mat == null:
		_setup_materials()

	# 1. Aplicar o no preset de iluminación
	if preset != PresetChoice.CUSTOM:
		var p_idx: int = int(preset)
		_current_preset_index = p_idx
		var p: Dictionary = _colorimetry_core.get_preset_by_index(p_idx)
		if not p.is_empty():
			if _sun != null:
				_sun.light_color = p["sun_color"]
				_sun.light_energy = p["sun_energy"]
				_sun.rotation_degrees = Vector3(p["sun_pitch_degrees"], p["sun_yaw_degrees"], 0.0)

			if _environment_node != null and _environment_node.environment != null:
				var env: Environment = _environment_node.environment
				env.ambient_light_color = p["ambient_color"]
				env.ambient_light_energy = p["ambient_energy"]
				env.fog_light_color = fog_color
				env.fog_density = fog_density
				if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
					var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
					sky_mat.sky_top_color = p["sky_zenith_color"]
					sky_mat.sky_horizon_color = p["sky_horizon_color"]
					sky_mat.ground_bottom_color = p["sky_ground_color"]
					sky_mat.ground_horizon_color = p["sky_horizon_color"]
				elif env.sky != null and env.sky.sky_material is ShaderMaterial:
					var sky_mat := env.sky.sky_material as ShaderMaterial
					if sky_mode == SkyModeChoice.PAINTED_VALLEY:
						var painted_core := PaintedSkyCore.new()
						painted_core.apply_preset(p_idx)
						sky_mat.set_shader_parameter("u_zenith", painted_core.zenith_color)
						sky_mat.set_shader_parameter("u_mid", painted_core.mid_color)
						sky_mat.set_shader_parameter("u_horizon", painted_core.horizon_color)
						sky_mat.set_shader_parameter("u_glow", painted_core.glow_color)
						sky_mat.set_shader_parameter("u_sun_color", painted_core.sun_color)
						sky_mat.set_shader_parameter("u_sun_dir", painted_core.sun_direction)
						sky_mat.set_shader_parameter("u_cloud_lit", painted_core.cloud_lit)
						sky_mat.set_shader_parameter("u_cloud_mid", painted_core.cloud_mid)
						sky_mat.set_shader_parameter("u_cloud_shade", painted_core.cloud_shade)
						sky_mat.set_shader_parameter("u_cloud_under", painted_core.cloud_under)
					elif sky_mode == SkyModeChoice.GODOT_SKYS:
						var godot_sky_core := GodotSkyCore.new()
						godot_sky_core.apply_painted_valley_preset(p_idx)
						sky_mat.set_shader_parameter("day_night_mix", godot_sky_core.day_night_mix)
						sky_mat.set_shader_parameter("cloud_density", godot_sky_core.cloud_density)
						sky_mat.set_shader_parameter("sky_day", godot_sky_core.sky_day)
						sky_mat.set_shader_parameter("horizon_day", godot_sky_core.horizon_day)
						sky_mat.set_shader_parameter("sky_sunset", godot_sky_core.sky_sunset)
						sky_mat.set_shader_parameter("horizon_sunset", godot_sky_core.horizon_sunset)

	# 2. Aplicar colores de vegetación (Inspector-first & Live Preview)
	var final_ground: Color = ground_color
	var final_oak: Color = oak_leaves_color
	var final_ara: Color = araguaney_leaves_color
	var final_grass: Color = grass_color
	var final_flower: Color = flower_tint_color

	if _ground != null:
		var ground_mat := _ground.get_active_material(0) as ShaderMaterial
		if ground_mat != null:
			ground_mat.set_shader_parameter("ground_color", final_ground)

	if _leaves_mat != null:
		_leaves_mat.set_shader_parameter("color", final_oak)

	if _leaves_araguaney_mat != null:
		_leaves_araguaney_mat.set_shader_parameter("color", final_ara)
		_leaves_araguaney_mat.set_shader_parameter("light_steps", araguaney_light_steps)

	if _grass_mat != null:
		_grass_mat.set_shader_parameter("grass_color", final_grass)

	if _grass_tall_mat != null:
		_grass_tall_mat.set_shader_parameter("grass_color", final_grass)

	sync_dry_grass_patches()
	sync_cloud_shadows()

	if _flower_mat != null:
		_flower_mat.set_shader_parameter("tint_color", final_flower)

	if _leaf_particle_mat != null:
		_leaf_particle_mat.albedo_color = final_oak

	if _leaf_araguaney_particle_mat != null:
		_leaf_araguaney_particle_mat.albedo_color = final_ara

	if _world != null:
		for child in _world.get_children():
			if child.has_method("sync_particle_color"):
				child.call("sync_particle_color")

	if _camera_adapter != null:
		_camera_adapter.apply_preset(camera_preset, Engine.is_editor_hint())

	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = int(pixel_scale)

	if not Engine.is_editor_hint():
		_update_hud_text()


func _setup_materials() -> void:
	_leaves_mat = load("res://assets/materials/forest/leaves_mat.tres") as ShaderMaterial
	_leaves_araguaney_mat = load("res://assets/materials/forest/leaves_araguaney_mat.tres") as ShaderMaterial
	_grass_mat = load("res://assets/materials/forest/grass.tres") as ShaderMaterial
	_grass_tall_mat = load("res://assets/materials/forest/grassTall.tres") as ShaderMaterial
	_flower_mat = load("res://assets/materials/forest/flower.tres") as ShaderMaterial
	_leaf_particle_mat = load("res://assets/materials/forest/leaf_particle.tres") as StandardMaterial3D
	_leaf_araguaney_particle_mat = load("res://assets/materials/forest/leaf_araguaney_particle.tres") as StandardMaterial3D


func _setup_ground_collision() -> void:
	if _ground == null:
		return
	var static_body := StaticBody3D.new()
	static_body.name = "GroundStaticBody"
	var col_shape := CollisionShape3D.new()
	col_shape.name = "GroundCollisionShape"
	var box := BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	col_shape.shape = box
	col_shape.position = Vector3(0.0, -0.5, 0.0)
	static_body.add_child(col_shape)
	_ground.add_child(static_body)


func _setup_obstacle_collisions() -> void:
	if _world == null:
		return

	# 1. Configurar colisiones de troncos de árboles (solo la base, dejando el follaje libre)
	var tree_names: Array[String] = ["tree", "tree3", "tree5", "tree6", "tree7"]
	for t_name in tree_names:
		var tree_node: Node3D = _world.get_node_or_null(t_name) as Node3D
		if tree_node == null:
			continue
		var existing_body: StaticBody3D = tree_node.get_node_or_null("TreeStaticBody") as StaticBody3D
		if existing_body != null:
			var existing_col: CollisionShape3D = existing_body.get_node_or_null("TreeCollisionShape") as CollisionShape3D
			if existing_col != null:
				var existing_cyl: CylinderShape3D = existing_col.shape as CylinderShape3D
				if existing_cyl != null:
					existing_cyl.radius = tree_collision_radius
					existing_cyl.height = tree_collision_height
				existing_col.position = Vector3(0.0, tree_collision_height * 0.5, 0.0)
				existing_col.disabled = not enable_obstacle_collisions
			continue
		var body := StaticBody3D.new()
		body.name = "TreeStaticBody"
		body.top_level = true
		var t_pos: Vector3 = tree_node.global_position if tree_node.is_inside_tree() else tree_node.position
		body.position = Vector3(t_pos.x, 0.0, t_pos.z)
		body.rotation = Vector3.ZERO

		var col_shape := CollisionShape3D.new()
		col_shape.name = "TreeCollisionShape"
		var cyl := CylinderShape3D.new()
		cyl.radius = tree_collision_radius
		cyl.height = tree_collision_height
		col_shape.shape = cyl
		col_shape.position = Vector3(0.0, tree_collision_height * 0.5, 0.0)
		body.add_child(col_shape)
		tree_node.add_child(body)

	# 2. Configurar colisiones de rocas (erguidas y centradas en la posición real de la malla visible)
	var rock_configs: Array[Dictionary] = [
		{"name": "rock22", "radius": 1.1, "height": 1.4},
		{"name": "rock23", "radius": 1.3, "height": 1.4},
		{"name": "rock24", "radius": 0.9, "height": 1.2},
	]
	for cfg in rock_configs:
		var r_name: String = str(cfg["name"])
		var rock_node: Node3D = _world.get_node_or_null(r_name) as Node3D
		if rock_node == null:
			continue
		var existing_rock_body: StaticBody3D = rock_node.get_node_or_null("RockStaticBody") as StaticBody3D
		if existing_rock_body != null:
			continue

		var mesh_node: MeshInstance3D = rock_node.find_child("rock2", true, false) as MeshInstance3D
		var center_pos: Vector3 = rock_node.position
		if mesh_node != null:
			if mesh_node.is_inside_tree():
				center_pos = mesh_node.global_position
			else:
				center_pos = rock_node.position + (rock_node.transform.basis * mesh_node.position)

		var r_body := StaticBody3D.new()
		r_body.name = "RockStaticBody"
		r_body.top_level = true
		r_body.position = Vector3(center_pos.x, 0.0, center_pos.z)
		r_body.rotation = Vector3.ZERO

		var r_col := CollisionShape3D.new()
		r_col.name = "RockCollisionShape"
		var r_cyl := CylinderShape3D.new()
		var r_rad: float = float(cfg["radius"]) * (rock_collision_radius / 0.85)
		var r_h: float = float(cfg["height"]) * (rock_collision_height / 1.2)
		r_cyl.radius = r_rad
		r_cyl.height = r_h
		r_col.shape = r_cyl
		r_col.position = Vector3(0.0, r_h * 0.5, 0.0)
		r_body.add_child(r_col)
		rock_node.add_child(r_body)


func _sync_obstacle_collisions_state() -> void:
	if _world == null:
		return
	var tree_names: Array[String] = ["tree", "tree3", "tree5", "tree6", "tree7"]
	for t_name in tree_names:
		var col: CollisionShape3D = _world.get_node_or_null("%s/TreeStaticBody/TreeCollisionShape" % t_name) as CollisionShape3D
		if col != null:
			col.disabled = not enable_obstacle_collisions

	var rock_names: Array[String] = ["rock22", "rock23", "rock24"]
	for r_name in rock_names:
		var r_col: CollisionShape3D = _world.get_node_or_null("%s/RockStaticBody/RockCollisionShape" % r_name) as CollisionShape3D
		if r_col != null:
			r_col.disabled = not enable_obstacle_collisions


func _setup_player() -> void:
	if player_node != null:
		_player = player_node
	else:
		_player = get_node_or_null("SubViewportContainer/SubViewport/World/PlayerCharacter") as GodotPlayerController
		if _player == null and _world != null:
			_player = _world.get_node_or_null("PlayerCharacter") as GodotPlayerController
		if _player == null:
			_player = find_child("PlayerCharacter", true, false) as GodotPlayerController

	if _player == null:
		var packed_player := load("res://src/scenes/player/player_character.tscn") as PackedScene
		if packed_player != null:
			_player = packed_player.instantiate() as GodotPlayerController
		else:
			_player = GodotPlayerController.new()
		_player.name = "PlayerCharacter"
		_player.position = Vector3(0.0, 0.1, 0.0)
		if _world != null:
			_world.add_child(_player)
		else:
			add_child(_player)

	_player.setup(null, 1.4, 0.35)
	var session_path: String = PlayerSessionCore.get_active_model_path()
	var effective_model: String = session_path if session_path != "" else player_model_path
	if effective_model != "":
		_player.switch_model(effective_model)
	_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	if _camera == null:
		_camera = get_node_or_null("SubViewportContainer/SubViewport/Camera3D") as Camera3D
	if _camera_adapter == null:
		_camera_adapter = GodotFollowCameraAdapter.new()
		_camera_adapter.name = "FollowCameraAdapter"
		if _world != null:
			_world.add_child(_camera_adapter)
		else:
			add_child(_camera_adapter)
	_camera_adapter.preset = camera_preset if override_global_settings else (PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset)
	_camera_adapter.setup(_player, _camera)
	_camera_core = _camera_adapter.get_camera_core()
	if _start_menu_core != null:
		_start_menu_core.set_camera_core(_camera_core)
	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)


func _setup_magic_and_start_menu() -> void:
	_inventory_core = InventoryCore.new(LootDropConfig.new())
	_inventory_core.ensure_starter_consumables_for_testing()
	_inventory_core.ensure_minimum_magicite_for_testing(2, true)

	var visual_adapter: GodotCharacterVisualAdapter = _player.get_visual_adapter() if _player != null else null
	_stats_core = ClavatStatsCore.new(visual_adapter)
	if visual_adapter != null:
		visual_adapter.ground_impact_wind_triggered.connect(_on_ground_impact_wind)

	_magic_visual_adapter = GodotMagicVisualAdapter.new(_world if _world != null else self)
	if not override_global_settings:
		_magic_visual_adapter.set_visibility_mode(PlayerSessionCore.get_glyph_visibility_mode() as GodotMagicVisualAdapter.GlyphVisibilityMode)
	if _camera != null:
		_magic_visual_adapter.set_camera(_camera)
	_magic_visual_adapter.magic_impact_detonated.connect(_on_magic_impact_detonated)

	var player_input: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	_magic_caster_core = MagicCasterCore.new(MagicSpellConfig.new(), player_input, _magic_visual_adapter)
	_magic_visual_adapter.set_magic_caster(_magic_caster_core)
	if _player != null:
		_player.set_magic_caster(_magic_caster_core)

	# Crónica Mística / Altar de Escena (Editor-Friendly)
	if chronicle_prop_node != null:
		_chronicle_prop = chronicle_prop_node
	elif _world != null:
		_chronicle_prop = _world.get_node_or_null("ChronicleProp") as GodotChronicleProp
		if _chronicle_prop == null:
			_chronicle_prop = _world.get_node_or_null("DeeplyChronicleProp") as GodotChronicleProp

	if _chronicle_prop == null:
		_chronicle_prop = GodotChronicleProp.new()
		_chronicle_prop.name = "ChronicleProp"
		_chronicle_prop.position = Vector3(3.5, 0.0, 3.0)
		if _world != null:
			_world.add_child(_chronicle_prop)
		else:
			add_child(_chronicle_prop)

	_magic_visual_adapter.spell_cast_occurred.connect(_on_magic_spell_cast)

	_start_menu_core = StartMenuCore.new(player_input, _stats_core, _inventory_core, _camera_core)
	if not override_global_settings:
		PlayerSessionCore.apply_to_start_menu(_start_menu_core)
	_start_menu_core.set_active_tab(StartMenuCore.TAB_OPTIONS)
	# 11 Opciones en la tabla clásica de Configuración (Pixelado, Color, Viento, Glifo, Tipo de Cámara, Movimiento, Giro, 15fps, Hitbox, Telemetría, Salir)
	_start_menu_core.set_custom_options_count(11)
	_start_menu_core.custom_option_activated.connect(_on_custom_option_activated)
	_start_menu_core.custom_option_adjusted.connect(_on_custom_option_adjusted)


func _setup_wyvern_boss_node() -> void:
	if wyvern_boss_node != null:
		_wyvern_boss = wyvern_boss_node
	elif _world != null:
		_wyvern_boss = _world.get_node_or_null("WyvernBoss") as GodotWyvernBoss


func _setup_hub_return_portal() -> void:
	if _world == null:
		return
	var existing: Node = _world.get_node_or_null("HubReturnPortal")
	if existing != null:
		existing.queue_free()

	_hub_return_portal = ReturnCrystalPortal.new()
	_hub_return_portal.name = "HubReturnPortal"
	_hub_return_portal.position = Vector3(0.0, 0.0, 10.0)
	_hub_return_portal.portal_color = Color(0.2, 0.85, 0.35, 1.0)
	_hub_return_portal.return_requested.connect(_return_to_hub)
	_world.add_child(_hub_return_portal)


func _handle_interaction() -> void:
	if _hub_return_portal != null and _hub_return_portal.is_player_near():
		_return_to_hub()
		return
	if _player != null and _chronicle_prop != null:
		var cpos: Vector3 = _chronicle_prop.global_position if _chronicle_prop.is_inside_tree() else _chronicle_prop.position
		var ppos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		if ppos.distance_to(cpos) <= 2.8:
			_return_to_hub()
			return


func _return_to_hub() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene("res://levels/hub/hub_level.tscn", ScreenTransitionCore.Preset.DIAMOND_WIPE)
	else:
		get_tree().change_scene_to_file("res://levels/hub/hub_level.tscn")


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ForestHUD"

	var margin := MarginContainer.new()
	margin.name = "ForestHudContainer"
	margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	margin.offset_left = 20.0
	margin.offset_top = 20.0
	margin.offset_right = -20.0
	margin.offset_bottom = 150.0
	_hud_container = margin

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.88)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_top = 10.0
	style.content_margin_right = 14.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)

	_hud_label = Label.new()
	_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_hud_label)
	margin.add_child(panel)
	_hud_layer.add_child(margin)
	add_child(_hud_layer)

	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)

	_update_hud_text()


func _build_rof_start_menu() -> void:
	if _hud_layer == null:
		return

	_start_menu_backdrop = ColorRect.new()
	_start_menu_backdrop.name = "StartMenuBackdrop"
	_start_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_menu_backdrop.color = Color(0.02, 0.03, 0.06, 0.62)
	_start_menu_backdrop.visible = false
	_hud_layer.add_child(_start_menu_backdrop)

	_config_menu_adapter = GodotClassicConfigMenuAdapter.new()
	_config_menu_adapter.name = "StartMenuWindow"
	_config_menu_adapter.anchor_left = 0.5
	_config_menu_adapter.anchor_top = 0.5
	_config_menu_adapter.anchor_right = 0.5
	_config_menu_adapter.anchor_bottom = 0.5
	_config_menu_adapter.offset_left = -340.0
	_config_menu_adapter.offset_top = -210.0
	_config_menu_adapter.offset_right = 340.0
	_config_menu_adapter.offset_bottom = 210.0
	_config_menu_adapter.visible = false
	_start_menu_panel = _config_menu_adapter
	_hud_layer.add_child(_config_menu_adapter)

	_config_menu_adapter.option_adjusted.connect(func(idx: int, dir: int) -> void:
		_start_menu_core.set_cursor_index(idx)
		_on_config_row_adjusted(idx, dir)
		_refresh_start_menu_ui()
		_update_hud_text()
	)
	_config_menu_adapter.option_activated.connect(func(idx: int) -> void:
		_start_menu_core.set_cursor_index(idx)
		_on_config_row_activated(idx)
		_refresh_start_menu_ui()
		_update_hud_text()
	)

	_refresh_start_menu_ui()


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null or _start_menu_panel == null or _start_menu_backdrop == null:
		return

	var open_state: bool = _start_menu_core.is_open()
	_start_menu_backdrop.visible = open_state
	_start_menu_panel.visible = open_state
	if not open_state or _config_menu_adapter == null:
		return

	_config_menu_adapter.set_active_device_is_gamepad(_input_device.is_gamepad())
	_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())
	_config_menu_adapter.setup_options(_build_config_options_list())
	_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())


func _build_config_options_list() -> Array[Dictionary]:
	var glyph_name: String = GodotMagicVisualAdapter.get_visibility_mode_name(_magic_visual_adapter.get_visibility_mode()) if _magic_visual_adapter != null else "Rayos X (Encima)"
	var preset_name: String = str(_colorimetry_core.get_preset_by_index(_current_preset_index).get("name", "Noon"))
	var wind_name: String = _wind_controller.get_current_level_name()

	return [
		{
			"title": "Escala de Pixelado",
			"value": "%dx" % get_current_scale(),
			"is_action": false
		},
		{
			"title": "Colorimetría (Hora del Sol)",
			"value": preset_name,
			"is_action": false
		},
		{
			"title": "Intensidad del Viento",
			"value": wind_name,
			"is_action": false
		},
		{
			"title": "Visibilidad del Glifo",
			"value": glyph_name,
			"is_action": false
		},
		{
			"title": "Tipo de Cámara",
			"value": _start_menu_core.get_camera_preset_name() if _start_menu_core != null else "Default (NDS)",
			"is_action": false
		},
		{
			"title": "Movimiento del Stick",
			"value": "Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones",
			"is_action": false
		},
		{
			"title": "Giro del Personaje",
			"value": "Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo",
			"is_action": false
		},
		{
			"title": "Animación Clásica DS",
			"value": "15 FPS" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS",
			"is_action": false
		},
		{
			"title": "Área de Espada (Hitbox)",
			"value": "Sí" if _start_menu_core.is_showing_debug_hitbox() else "No",
			"is_action": false
		},
		{
			"title": "Datos Técnicos (FPS/RAM)",
			"value": "Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos",
			"is_action": false
		},
		{
			"title": "Volver al Hub",
			"value": "[ Regresar a la Aldea Central ]",
			"is_action": true
		}
	]


func _on_config_row_adjusted(idx: int, dir: int) -> void:
	match idx:
		0: # Pixelado
			set_pixel_scale_index(_current_scale_index + dir)
			_start_menu_core.set_last_action_message("Pixelado ajustado a: %dx" % get_current_scale())
		1: # Colorimetría
			if dir > 0:
				cycle_preset()
			else:
				prev_preset()
			var p_name: String = str(_colorimetry_core.get_preset_by_index(_current_preset_index).get("name", ""))
			_start_menu_core.set_last_action_message("Colorimetría cambiada a: %s" % p_name)
		2: # Viento
			if dir > 0:
				cycle_wind()
			else:
				_wind_controller.set_level_index(_wind_controller.get_current_level_index() - 1)
				_sync_wind_shader()
			_start_menu_core.set_last_action_message("Viento regulado a: %s" % _wind_controller.get_current_level_name())
		3: # Visibilidad del Glifo
			if _magic_visual_adapter != null:
				if dir > 0:
					_magic_visual_adapter.cycle_visibility_mode()
				else:
					_magic_visual_adapter.prev_visibility_mode()
				if not override_global_settings:
					PlayerSessionCore.set_glyph_visibility_mode(_magic_visual_adapter.get_visibility_mode())
				var m_name: String = GodotMagicVisualAdapter.get_visibility_mode_name(_magic_visual_adapter.get_visibility_mode())
				_start_menu_core.set_last_action_message("Modo de glifo: %s" % m_name)
		4: # Tipo de Cámara
			cycle_camera_preset(dir)
		5: # Movimiento del Stick
			_start_menu_core._free_360_movement = not _start_menu_core._free_360_movement
			if not override_global_settings:
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_menu_preferences()
			_start_menu_core.set_last_action_message("Caminata: %s" % ("Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones"))
		6: # Giro del Personaje
			_start_menu_core._smooth_character_turn = not _start_menu_core._smooth_character_turn
			if not override_global_settings:
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_menu_preferences()
			_start_menu_core.set_last_action_message("Giro: %s" % ("Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo"))
		7: # Animación Clásica DS
			_start_menu_core._stepped_15fps = not _start_menu_core._stepped_15fps
			if not override_global_settings:
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_menu_preferences()
			_start_menu_core.set_last_action_message("Animación: %s" % ("15 FPS (DS)" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS (Fluido)"))
		8: # Área de Espada (Hitbox)
			_start_menu_core._show_debug_hitbox = not _start_menu_core._show_debug_hitbox
			if not override_global_settings:
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_menu_preferences()
			_start_menu_core.set_last_action_message("Área de espada: %s" % ("Visible" if _start_menu_core.is_showing_debug_hitbox() else "Oculta"))
		9: # Datos Técnicos (FPS/RAM)
			_start_menu_core._show_debug_telemetry = not _start_menu_core._show_debug_telemetry
			if not override_global_settings:
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_menu_preferences()
			_start_menu_core.set_last_action_message("Datos técnicos: %s" % ("Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos"))
		10: # Salir al HUB
			_return_to_hub()


func _on_config_row_activated(idx: int) -> void:
	if idx == 10:
		_return_to_hub()
	else:
		_on_config_row_adjusted(idx, 1)


func _on_custom_option_activated(cursor: int) -> void:
	_on_config_row_activated(cursor)


func _on_custom_option_adjusted(cursor: int, step_dir: int) -> void:
	_on_config_row_adjusted(cursor, step_dir)


func _apply_menu_preferences() -> void:
	if _start_menu_core == null or _player == null:
		return
	if _player.get_visual_adapter() != null:
		_player.get_visual_adapter().set_show_debug_hitbox(_start_menu_core.is_showing_debug_hitbox())
	if _player.get_visual_config() != null:
		_player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if _player.get_locomotion_config() != null:
		var loco_cfg: PlayerLocomotionConfig = _player.get_locomotion_config()
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()


func _update_hud_text() -> void:
	if _hud_label == null:
		return
	if _hud_container != null and not _hud_container.visible:
		return
	var shrink_val: int = _pixel_scales[_current_scale_index]
	if _subviewport_container != null:
		shrink_val = _subviewport_container.stretch_shrink
	var desc: String = "2x (Pixelado suave - Default)"
	match shrink_val:
		1: desc = "1x (Nativo / Sin pixelar)"
		2: desc = "2x (Pixelado suave - Default)"
		3: desc = "3x (Pixelado medio)"
		4: desc = "4x (Retro Pixel Art DS)"
		6: desc = "6x (Alta pixelación)"
		8: desc = "8x (Pixelación extrema)"

	if _last_perf_line.is_empty():
		_last_perf_line = _perf_monitor.format_metrics_line()

	var preset_data: Dictionary = _colorimetry_core.get_preset_by_index(_current_preset_index)
	var preset_name: String = str(preset_data.get("name", "Unknown"))
	var elevation: float = float(preset_data.get("elevation", 0.0))
	var wind_name: String = _wind_controller.get_current_level_name()

	var mag_name: String = _magic_caster_core.get_selected_magicite_name() if _magic_caster_core != null else "Fuego"
	var mag_id: String = _magic_caster_core.get_selected_magicite_id() if _magic_caster_core != null else LootDropConfig.ITEM_MAGICITE_FIRE
	var mag_count: int = _inventory_core.get_magicite_count(mag_id) if _inventory_core != null else 0

	if not _is_hud_detailed:
		# HUD Mínimo por defecto: 2 líneas compactas y limpias sin saturar
		_hud_label.text = "🌲 [BOSQUE] %s | Res: %dx | %s | Viento: %s | Magia: %s (%d)\n%s" % [
			_last_perf_line,
			shrink_val,
			preset_name,
			wind_name,
			mag_name,
			mag_count,
			_input_device.format_forest_shortcuts(false)
		]
	else:
		# HUD Detallado: Telemetría completa, datos de sol, controles y atajos
		var move_prompt: String = "Stick: Mover | (A): Salto | (B): Combo | (Y): Levantar | (X): Magia" if _input_device.is_gamepad() else "WASD: Mover | Espacio: Salto | J: Combo | F: Levantar | Shift: Magia"
		_hud_label.text = "[FOREST LEVEL - 3D PIXEL ART & SHADERS SHOWCASE]\n" + \
			"Telemetría: %s\n" % _last_perf_line + \
			"Pixelado: %s | Colorimetría: %s (Sol a %.0f°)\n" % [desc, preset_name, elevation] + \
			"Viento: %s | Magia activa: %s (x%d) | Controles: %s\n" % [wind_name, mag_name, mag_count, move_prompt] + \
			"Atajos: %s" % _input_device.format_forest_shortcuts(true)


func _sync_wind_shader() -> void:
	var strength: float = _wind_controller.get_current_strength()
	RenderingServer.global_shader_parameter_set("wind_strength", strength)


func cycle_wind() -> void:
	_wind_controller.cycle_strength()
	wind_level = WindLevelChoice.values()[_wind_controller.get_current_level_index()]
	_sync_wind_shader()
	_update_hud_text()


func get_wind_controller() -> WindControllerCore:
	return _wind_controller


func get_performance_monitor() -> PerformanceMonitorCore:
	return _perf_monitor


func set_pixel_scale(factor: int) -> void:
	var idx: int = _pixel_scales.find(factor)
	if idx != -1:
		set_pixel_scale_index(idx)
	else:
		set_pixel_scale_index(1)


func set_pixel_scale_index(idx: int) -> void:
	_current_scale_index = clampi(idx, 0, _pixel_scales.size() - 1)
	var shrink_factor: int = _pixel_scales[_current_scale_index]
	pixel_scale = shrink_factor as PixelScaleChoice
	if not override_global_settings:
		PlayerSessionCore.set_active_pixel_scale(shrink_factor)
	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = shrink_factor
	_update_hud_text()


## Aplica un preset cinemático de colorimetría a la luz solar, cielo, niebla y vegetación.
func apply_preset(index: int) -> void:
	_current_preset_index = clampi(index, 0, _colorimetry_core.get_preset_count() - 1)
	preset = PresetChoice.values()[_current_preset_index]
	if not override_preset_colors:
		_sync_inspector_colors_from_preset(_current_preset_index)
	_apply_active_settings()


## Cicla hacia el siguiente preset de colorimetría.
func cycle_preset() -> void:
	apply_preset((_current_preset_index + 1) % _colorimetry_core.get_preset_count())


## Cicla hacia el anterior preset de colorimetría.
func prev_preset() -> void:
	var count: int = _colorimetry_core.get_preset_count()
	apply_preset((_current_preset_index - 1 + count) % count)


## Cicla hacia adelante (+1) o hacia atrás (-1) el preset de cámara universal.
func cycle_camera_preset(dir: int = 1) -> FollowCameraConfig.Preset:
	var next_p: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT
	if _start_menu_core != null:
		next_p = _start_menu_core.cycle_camera_preset(dir)
		_start_menu_core.set_last_action_message("Tipo de Cámara: %s" % _start_menu_core.get_camera_preset_name())
	if _camera_adapter != null:
		_camera_adapter.apply_preset(next_p, false)
		camera_preset = next_p
	if not override_global_settings:
		PlayerSessionCore.set_active_camera_preset(next_p)
	_update_hud_text()
	return next_p


func get_leaves_material() -> ShaderMaterial:
	return _leaves_mat


func get_leaves_araguaney_material() -> ShaderMaterial:
	return _leaves_araguaney_mat


func get_current_preset_index() -> int:
	return _current_preset_index


func get_colorimetry_core() -> ForestColorimetryCore:
	return _colorimetry_core


func get_player() -> GodotPlayerController:
	return _player


func get_world() -> Node3D:
	return _world


func get_current_scale() -> int:
	if _subviewport_container != null:
		return _subviewport_container.stretch_shrink
	return _pixel_scales[_current_scale_index]


func get_subviewport_container() -> SubViewportContainer:
	return _subviewport_container


func is_hud_visible() -> bool:
	if _hud_container != null:
		return _hud_container.visible
	return false


func set_hud_visible(p_visible: bool) -> void:
	if _hud_container != null:
		_hud_container.visible = p_visible
		if p_visible:
			_update_hud_text()


func toggle_hud_visibility() -> void:
	if _hud_container != null:
		set_hud_visible(not _hud_container.visible)


func get_hud_container() -> Control:
	return _hud_container


func is_hud_detailed() -> bool:
	return _is_hud_detailed


func set_hud_detailed(detailed: bool) -> void:
	_is_hud_detailed = detailed
	_update_hud_text()


func get_input_device() -> InputDeviceCore:
	return _input_device


func get_hud_label() -> Label:
	return _hud_label


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_start_menu_panel() -> PanelContainer:
	return _start_menu_panel


func get_start_menu_backdrop() -> ColorRect:
	return _start_menu_backdrop


func set_start_menu_open(opened: bool) -> void:
	if _start_menu_core == null:
		return
	_start_menu_core.set_open(opened)
	if _player != null:
		_player.enable_auto_physics_step(not opened)
		if opened:
			_player.velocity = Vector3.ZERO
	_menu_stick_nav_y = false
	_menu_stick_nav_x = false
	_apply_menu_preferences()
	_refresh_start_menu_ui()
	_update_hud_text()


func get_inventory_core() -> InventoryCore:
	return _inventory_core


func get_magic_caster_core() -> MagicCasterCore:
	return _magic_caster_core


func get_magic_visual_adapter() -> GodotMagicVisualAdapter:
	return _magic_visual_adapter


func get_clavat_stats() -> ClavatStatsCore:
	return _stats_core


func get_target_ring_mesh() -> VisualInstance3D:
	if _magic_visual_adapter != null and _magic_visual_adapter._active_ring_root != null:
		if _magic_visual_adapter._active_ring_root.get_child_count() > 0:
			return _magic_visual_adapter._active_ring_root.get_child(0) as VisualInstance3D
	return null


func is_target_ring_visible() -> bool:
	if _magic_visual_adapter != null and _magic_visual_adapter._active_ring_root != null:
		return _magic_visual_adapter._active_ring_root.visible
	return false


func get_chronicle_prop() -> GodotChronicleProp:
	return _chronicle_prop


func _on_magic_spell_cast(spell_data: Dictionary, pos: Vector3, _stacked_count: int) -> void:
	if _chronicle_prop != null:
		var radius: float = float(spell_data.get("radius", 2.0))
		var elem: String = str(spell_data.get("element", "PYRA"))
		var cpos: Vector3 = _chronicle_prop.global_position if _chronicle_prop.is_inside_tree() else _chronicle_prop.position
		if pos.distance_to(cpos) <= (radius + 1.2):
			_chronicle_prop.receive_magic_impact(elem, pos)


func _unhandled_input(event: InputEvent) -> void:
	_input_device.process_input_event(event)

	# Manejo exclusivo de Gamepad y Teclado cuando el Menú START está abierto
	if _start_menu_core != null and _start_menu_core.is_open():
		if event is InputEventJoypadButton and event.pressed:
			match event.button_index:
				JOY_BUTTON_DPAD_UP:
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() - 1)
					_refresh_start_menu_ui()
				JOY_BUTTON_DPAD_DOWN:
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() + 1)
					_refresh_start_menu_ui()
				JOY_BUTTON_DPAD_LEFT:
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), -1)
					_refresh_start_menu_ui()
				JOY_BUTTON_DPAD_RIGHT:
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), 1)
					_refresh_start_menu_ui()
				JOY_BUTTON_A:
					_on_config_row_activated(_start_menu_core.get_cursor_index())
					_refresh_start_menu_ui()
				JOY_BUTTON_B, JOY_BUTTON_START:
					set_start_menu_open(false)
			return

		if event is InputEventJoypadMotion:
			if event.axis == JOY_AXIS_LEFT_Y:
				if event.axis_value >= 0.55 and not _menu_stick_nav_y:
					_menu_stick_nav_y = true
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() + 1)
					_refresh_start_menu_ui()
				elif event.axis_value <= -0.55 and not _menu_stick_nav_y:
					_menu_stick_nav_y = true
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() - 1)
					_refresh_start_menu_ui()
				elif absf(event.axis_value) <= 0.25:
					_menu_stick_nav_y = false
			elif event.axis == JOY_AXIS_LEFT_X:
				if event.axis_value >= 0.55 and not _menu_stick_nav_x:
					_menu_stick_nav_x = true
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), 1)
					_refresh_start_menu_ui()
				elif event.axis_value <= -0.55 and not _menu_stick_nav_x:
					_menu_stick_nav_x = true
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), -1)
					_refresh_start_menu_ui()
				elif absf(event.axis_value) <= 0.25:
					_menu_stick_nav_x = false
			return

		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_UP, KEY_W:
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() - 1)
					_refresh_start_menu_ui()
				KEY_DOWN, KEY_S:
					_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() + 1)
					_refresh_start_menu_ui()
				KEY_LEFT, KEY_A:
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), -1)
					_refresh_start_menu_ui()
				KEY_RIGHT, KEY_D:
					_on_config_row_adjusted(_start_menu_core.get_cursor_index(), 1)
					_refresh_start_menu_ui()
				KEY_ENTER, KEY_KP_ENTER, KEY_J, KEY_SPACE:
					_on_config_row_activated(_start_menu_core.get_cursor_index())
					_refresh_start_menu_ui()
				KEY_ESCAPE, KEY_B:
					set_start_menu_open(false)
			return

		return

	# Teclado en Gameplay
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E, KEY_ENTER:
				_handle_interaction()
			KEY_ESCAPE, KEY_F1:
				set_start_menu_open(true)
			KEY_TAB:
				toggle_hud_visibility()
			# Controles de Pixelado
			KEY_1:
				set_pixel_scale_index(0)
			KEY_2:
				set_pixel_scale_index(1)
			KEY_3:
				set_pixel_scale_index(2)
			KEY_4:
				set_pixel_scale_index(3)
			KEY_5:
				set_pixel_scale_index(4)
			KEY_6:
				set_pixel_scale_index(5)
			KEY_MINUS:
				set_pixel_scale_index(_current_scale_index - 1)
			KEY_EQUAL: # Tecla '+' en teclado US
				set_pixel_scale_index(_current_scale_index + 1)
			# Controles de Colorimetría (Painted Valley)
			KEY_7:
				apply_preset(0) # Noon
			KEY_8:
				apply_preset(1) # Afternoon
			KEY_9:
				apply_preset(2) # Golden Hour
			KEY_0:
				apply_preset(3) # Sunset
			KEY_G:
				cycle_preset()
			# Control de Viento
			KEY_V:
				cycle_wind()
			# Atajos de Cámara Universal
			KEY_C:
				cycle_camera_preset(1)
			KEY_Z:
				cycle_camera_preset(-1)

	# Gamepad en Gameplay
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B, JOY_BUTTON_X:
				_handle_interaction()
			JOY_BUTTON_BACK:
				toggle_hud_visibility()
			JOY_BUTTON_START:
				set_start_menu_open(true)
			JOY_BUTTON_RIGHT_STICK:
				cycle_wind()
			JOY_BUTTON_DPAD_RIGHT:
				cycle_camera_preset(1)
			JOY_BUTTON_DPAD_LEFT:
				cycle_camera_preset(-1)


var _cloud_elapsed_sec: float = 0.0


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() or preview_cloud_motion_in_editor:
		step_cloud_shadows(delta)


func _physics_process(delta: float) -> void:
	if _start_menu_core != null:
		var was_open: bool = _start_menu_core.is_open()
		if was_open:
			# El menú está abierto: la navegación la gestiona _unhandled_input exclusivamente
			# para garantizar exactamente 1 paso por pulsación física y cero saltos de opciones.
			return

		if _player != null and _player.get_input_adapter() != null:
			var in_port := _player.get_input_adapter()
			if in_port.is_button_start_just_pressed():
				set_start_menu_open(true)
				return
			elif in_port.is_camera_preset_next_just_pressed():
				cycle_camera_preset(1)
			elif in_port.is_camera_preset_prev_just_pressed():
				cycle_camera_preset(-1)

	if _magic_caster_core != null and _player != null:
		var facing_rad: float = _player.get_locomotion_core().get_facing_angle_rad() if _player.get_locomotion_core() != null else 0.0
		var player_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		var is_on_floor: bool = _player.is_on_floor() if is_inside_tree() else true
		var targets: Array[CombatTargetCore] = []
		var loco_cfg: PlayerLocomotionConfig = _player.get_locomotion_config()
		var quantize_8: bool = loco_cfg.quantize_8_directions if loco_cfg != null else false
		var cam_rel: bool = loco_cfg.camera_relative_axes if loco_cfg != null else true
		var cam_yaw: float = loco_cfg.camera_yaw_offset_rad if loco_cfg != null else 0.0
		_magic_caster_core.step_magic(
			player_pos,
			facing_rad,
			is_on_floor,
			false,
			_inventory_core,
			targets,
			delta,
			null,
			_stats_core,
			quantize_8,
			cam_rel,
			cam_yaw
		)
		if _magic_visual_adapter != null:
			_magic_visual_adapter.sync_visuals(delta)
			_sync_grass_flattening()

	_perf_timer += delta
	if _perf_timer >= 0.25:
		_perf_timer = 0.0
		if _hud_container != null and _hud_container.visible:
			_last_perf_line = _perf_monitor.format_metrics_line()
			_update_hud_text()

	# Actualizar onda de choque expansiva en el pasto
	if _shockwave_timer > 0.0:
		_shockwave_timer -= delta
		var progress: float = 1.0 - clampf(_shockwave_timer / _shockwave_duration, 0.0, 1.0)
		_shockwave_radius = progress * _shockwave_max_radius
		var strength: float = (1.0 - progress) * _shockwave_strength_mult
		_sync_grass_shockwave(_shockwave_pos, _shockwave_radius, strength)
	else:
		if _shockwave_radius > 0.0:
			_shockwave_radius = 0.0
			_sync_grass_shockwave(Vector3(9999.0, 9999.0, 9999.0), 0.0, 0.0)

	# Micro-screen shake en cámara para máxima contundencia táctil
	var shake_offset := Vector3.ZERO
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var shake_factor: float = clampf(_shake_timer / _shake_duration, 0.0, 1.0)
		var sx: float = (randf() * 2.0 - 1.0) * _shake_amplitude * shake_factor
		var sy: float = (randf() * 2.0 - 1.0) * _shake_amplitude * shake_factor
		shake_offset = Vector3(sx, sy, 0.0)

	if _player != null:
		var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
		if _camera_adapter != null:
			_camera_adapter.step(delta, p_pos)
			if shake_offset != Vector3.ZERO and _camera != null:
				if is_inside_tree():
					_camera.global_position += shake_offset
				else:
					_camera.position += shake_offset


func _sync_grass_flattening() -> void:
	if _magic_visual_adapter == null or _magic_caster_core == null:
		return
	if _grass_mat == null and _grass_tall_mat == null:
		return

	var mode := _magic_visual_adapter.get_visibility_mode()
	var should_interact: bool = (mode != GodotMagicVisualAdapter.GlyphVisibilityMode.OVERLAY)

	var ring_data: Dictionary = _magic_visual_adapter.get_magic_rings_shader_data() if should_interact else {
		"count": 0,
		"positions": [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO],
		"colors": [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	}

	var count: int = int(ring_data.get("count", 0))
	var positions: Array[Vector4] = ring_data.get("positions", [])
	var colors: Array[Vector4] = ring_data.get("colors", [])

	# Sincronización multianillo sutil con resplandor elemental
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("u_magic_rings_count", count)
		_grass_mat.set_shader_parameter("u_magic_rings_pos", positions)
		_grass_mat.set_shader_parameter("u_magic_rings_color", colors)
		var active_pos: Vector3 = Vector3(positions[0].x, positions[0].y, positions[0].z) if count > 0 else Vector3(9999.0, 9999.0, 9999.0)
		_grass_mat.set_shader_parameter("u_flatten_ring_pos", active_pos)
		_grass_mat.set_shader_parameter("u_flatten_ring_radius", positions[0].w if count > 0 else 2.0)
		_grass_mat.set_shader_parameter("u_flatten_strength", 1.0 if count > 0 else 0.0)

	if _grass_tall_mat != null:
		_grass_tall_mat.set_shader_parameter("u_magic_rings_count", count)
		_grass_tall_mat.set_shader_parameter("u_magic_rings_pos", positions)
		_grass_tall_mat.set_shader_parameter("u_magic_rings_color", colors)
		var active_pos: Vector3 = Vector3(positions[0].x, positions[0].y, positions[0].z) if count > 0 else Vector3(9999.0, 9999.0, 9999.0)
		_grass_tall_mat.set_shader_parameter("u_flatten_ring_pos", active_pos)
		_grass_tall_mat.set_shader_parameter("u_flatten_ring_radius", positions[0].w if count > 0 else 2.0)
		_grass_tall_mat.set_shader_parameter("u_flatten_strength", 1.0 if count > 0 else 0.0)

	if _ground != null:
		var ground_mat := _ground.get_active_material(0) as ShaderMaterial
		if ground_mat != null:
			ground_mat.set_shader_parameter("u_magic_rings_count", count)
			ground_mat.set_shader_parameter("u_magic_rings_pos", positions)
			ground_mat.set_shader_parameter("u_magic_rings_color", colors)


func _on_magic_impact_detonated(pos: Vector3, stacked_count: int, _elem: String) -> void:
	trigger_impact_effects(pos, stacked_count)


func _on_ground_impact_wind(pos: Vector3, radius: float, strength: float, duration: float) -> void:
	trigger_melee_impact_wind(pos, radius, strength, duration)


func trigger_melee_impact_wind(pos: Vector3, radius: float, strength: float, duration: float) -> void:
	_shockwave_pos = pos
	_shockwave_radius = 0.0
	_shockwave_duration = maxf(duration, 0.05)
	_shockwave_timer = _shockwave_duration
	_shockwave_max_radius = radius
	_shockwave_strength_mult = strength


func trigger_impact_effects(pos: Vector3, stacked_count: int) -> void:
	# 1. Shockwave expansiva en hierba
	_shockwave_pos = pos
	_shockwave_radius = 0.0
	_shockwave_duration = 0.35
	_shockwave_timer = _shockwave_duration
	_shockwave_max_radius = 5.5 + (stacked_count - 1) * 1.5
	_shockwave_strength_mult = 1.0

	# 2. Micro-screen shake en Stack máximo (3x+)
	if stacked_count >= 3:
		_shake_duration = 0.15
		_shake_timer = 0.15
		_shake_amplitude = 0.08


func _sync_grass_shockwave(pos: Vector3, radius: float, strength: float) -> void:
	if _grass_mat != null:
		_grass_mat.set_shader_parameter("u_shockwave_pos", pos)
		_grass_mat.set_shader_parameter("u_shockwave_radius", radius)
		_grass_mat.set_shader_parameter("u_shockwave_strength", strength)
	if _grass_tall_mat != null:
		_grass_tall_mat.set_shader_parameter("u_shockwave_pos", pos)
		_grass_tall_mat.set_shader_parameter("u_shockwave_radius", radius)
		_grass_tall_mat.set_shader_parameter("u_shockwave_strength", strength)


func get_shake_timer() -> float:
	return _shake_timer


func get_shockwave_radius() -> float:
	return _shockwave_radius


func get_shockwave_pos() -> Vector3:
	return _shockwave_pos


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func get_camera_core() -> FollowCameraCore:
	return _camera_core


func get_camera() -> Camera3D:
	return _camera


## Recopila los marcadores de pasto seco del nivel y sincroniza los uniforms compartidos
## entre el suelo y los materiales de pasto (tanto en editor @tool como en ejecución).
func sync_dry_grass_patches() -> void:
	if _ground == null:
		_ground = get_node_or_null("SubViewportContainer/SubViewport/World/Ground") as MeshInstance3D
	if _grass_mat == null:
		_grass_mat = load("res://assets/materials/forest/grass.tres") as ShaderMaterial
	if _grass_tall_mat == null:
		_grass_tall_mat = load("res://assets/materials/forest/grassTall.tres") as ShaderMaterial

	var raw_patches: Array[Dictionary] = _collect_dry_grass_patches()
	var packed: Dictionary = DryGrassPatchesCoreScript.pack_patches(raw_patches)

	if _ground != null:
		var ground_mat := _ground.get_active_material(0) as ShaderMaterial
		if ground_mat != null:
			ground_mat.set_shader_parameter("dry_ground_color", dry_ground_color)
			_apply_dry_grass_to_material(ground_mat, packed)

	if _grass_mat != null:
		_grass_mat.set_shader_parameter("dry_grass_color", dry_grass_color)
		_apply_dry_grass_to_material(_grass_mat, packed)

	if _grass_tall_mat != null:
		_grass_tall_mat.set_shader_parameter("dry_grass_color", dry_grass_color)
		_apply_dry_grass_to_material(_grass_tall_mat, packed)


func _collect_dry_grass_patches() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var found: Array[Node] = find_children("*", "Node3D", true, false)
	for node in found:
		if node.get_script() == DryGrassPatchMarkerScript:
			result.append(node.call("to_patch_dict"))
	return result


func _apply_dry_grass_to_material(mat: ShaderMaterial, packed: Dictionary) -> void:
	mat.set_shader_parameter("u_dry_enabled", dry_patches_enabled)
	mat.set_shader_parameter("u_dry_quantize_steps", dry_quantize_steps)
	mat.set_shader_parameter("u_dry_patches_count", int(packed.get("count", 0)))
	mat.set_shader_parameter("u_dry_patches", packed.get("patches", PackedVector4Array()))
	mat.set_shader_parameter("u_dry_patch_softness", packed.get("softness", PackedFloat32Array()))


## Sincroniza visibilidad, altura Y y escala global en todos los proyectores de sombra de nube.
func sync_cloud_shadows() -> void:
	var casters: Array[Node] = _collect_cloud_shadow_casters()
	for node in casters:
		node.call("apply_global_settings", cloud_shadows_enabled, cloud_altitude_y, cloud_global_scale)


## Desplaza suavemente las sombras de nubes en el plano XZ usando CloudShadowCore.
func step_cloud_shadows(delta: float) -> void:
	if not cloud_shadows_enabled or delta <= 0.0:
		return
	_cloud_elapsed_sec += delta
	var wind_dir := Vector3(1.0, 0.0, 0.4)
	if _wind_controller != null:
		wind_dir = _wind_controller.get_wind_direction()
	var dir_xz: Vector2 = CloudShadowCoreScript.resolve_direction_xz(
		cloud_follow_wind,
		wind_dir,
		cloud_direction_degrees
	)
	var casters: Array[Node] = _collect_cloud_shadow_casters()
	var idx: int = 0
	for node in casters:
		var caster := node as Node3D
		if caster == null:
			continue
		var mult: float = float(caster.get("speed_multiplier"))
		var sway_vel: Vector2 = CloudShadowCoreScript.compute_sway_velocity_xz(
			dir_xz,
			_cloud_elapsed_sec,
			float(idx) * 1.37,
			cloud_sway_amplitude,
			0.45
		)
		var base_vel: Vector2 = dir_xz * (cloud_speed * mult)
		var total_vel: Vector2 = base_vel + sway_vel
		var vel_speed: float = total_vel.length()
		var cur_xz := Vector2(caster.position.x, caster.position.z)
		var next_xz: Vector2 = CloudShadowCoreScript.step_position_xz(
			cur_xz,
			total_vel,
			vel_speed,
			delta,
			cloud_wrap_extent
		)
		caster.position = Vector3(next_xz.x, cloud_altitude_y, next_xz.y)
		if not is_zero_approx(cloud_rotation_deg_per_sec):
			var rot_sign: float = 1.0 if (idx % 2 == 0) else -1.0
			caster.rotate_y(deg_to_rad(cloud_rotation_deg_per_sec * mult * rot_sign) * delta)
		idx += 1


func _collect_cloud_shadow_casters() -> Array[Node]:
	var result: Array[Node] = []
	var found: Array[Node] = find_children("*", "Node3D", true, false)
	for node in found:
		if node.get_script() == CloudShadowCasterScript:
			result.append(node)
	return result
