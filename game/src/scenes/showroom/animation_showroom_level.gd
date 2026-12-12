@tool
class_name AnimationShowroomLevel
extends Node3D
## Nivel Showroom de Inspección de Animaciones y Modelos Humanoides.
## 100% Editor-First & Designer-Friendly (@tool / Live Preview):
## Muestra la plataforma circular, la iluminación y el personaje directamente en el editor 3D de Godot.
## En runtime permite orbitar 360°, hacer zoom, pausar, cámara lenta, caminar en el sitio y cambiar avatares.
## Unificado con la arquitectura y perfiles de control universales (Spec 74):
## Menú modal clásico retro con [ESC] / Start, Clic Izq para combate, Clic Der para Lift y Clic Central para órbita.

const HUMANOID_MODELS: Array[Dictionary] = [
	{
		"name": "Durazno (Mixamo Rig + Model-First)",
		"path": "res://assets/models/characters/durazno/durazno_lowpoly.glb",
		"desc": "Modelo femenino Chibi unificado en Blender con animaciones embebidas"
	},
	{
		"name": "Kenney Character (Cubito)",
		"path": "res://assets/models/characters/kenney_character.glb",
		"desc": "Rig Chibi Low-Poly con espada procedural, escudo y latigazo elástico"
	},
	{
		"name": "Annia (Mixamo Humanoide)",
		"path": "res://assets/models/characters/deeply/Annia.fbx",
		"desc": "Esqueleto Mixamo con animaciones horneadas de espada y postura"
	},
	{
		"name": "Kenney Orc (Orco)",
		"path": "res://assets/models/characters/kenney_orc.glb",
		"desc": "Orco Low-Poly con brazos riggeados"
	}
]

# --- PROPIEDADES EXPUESTAS EN EL INSPECTOR (EDITOR-FIRST ARCHITECTURE) ---
@export_group("Platform")
@export_range(2.0, 30.0, 0.5) var platform_radius: float = 6.0: set = _set_platform_radius
@export_range(0.1, 5.0, 0.1) var platform_height: float = 0.4: set = _set_platform_height
@export var platform_color: Color = Color(0.24, 0.52, 0.28): set = _set_platform_color

@export_group("Lighting & Environment")
@export_range(0.0, 5.0, 0.05) var sun_energy: float = 1.25: set = _set_sun_energy
@export var sun_color: Color = Color(1.0, 0.96, 0.88): set = _set_sun_color
@export_range(0.0, 3.0, 0.05) var ambient_energy: float = 0.85: set = _set_ambient_energy

@export_group("Player Model")
@export var default_model_index: int = 0: set = _set_default_model_index

@export_group("Player Jump & Locomotion Tuning")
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
@export_range(1.0, 14.0, 0.1) var player_move_speed: float = 4.5:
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

@export_group("Combo Attack Editor Preview (@tool)")
@export var preview_enabled: bool = false:
	set(value):
		preview_enabled = value
		_apply_editor_attack_preview()

@export_enum("Idle:0", "Attack 1 (Right -> Left):1", "Attack 2 (Left -> Right):2", "Attack 3 (Vertical Finisher):3") var preview_attack: int = 1:
	set(value):
		preview_attack = clampi(value, 0, 3)
		_apply_editor_attack_preview()

@export_range(0.0, 1.0, 0.01) var preview_time: float = 0.35:
	set(value):
		preview_time = clampf(value, 0.0, 1.0)
		_apply_editor_attack_preview()

@export var preview_autoplay: bool = false:
	set(value):
		preview_autoplay = value
		_apply_editor_attack_preview()

@export_range(0.05, 2.0, 0.05) var preview_speed: float = 0.50:
	set(value):
		preview_speed = clampf(value, 0.05, 2.0)

@export var preview_show_trail: bool = true:
	set(value):
		preview_show_trail = value
		_apply_editor_attack_preview()

@export var preview_show_forward_gizmo: bool = true:
	set(value):
		preview_show_forward_gizmo = value
		_apply_editor_attack_preview()

@export var attack_1_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_1_pose_profile = value
		if _player != null:
			_player.attack_1_pose_profile = value
		_apply_editor_attack_preview()

@export var attack_2_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_2_pose_profile = value
		if _player != null:
			_player.attack_2_pose_profile = value
		_apply_editor_attack_preview()

@export var attack_3_pose_profile: AttackPoseProfile = null:
	set(value):
		attack_3_pose_profile = value
		if _player != null:
			_player.attack_3_pose_profile = value
		_apply_editor_attack_preview()

# --- REFERENCIAS INTERNAS ---
var _camera_core: OrbitInspectionCameraCore
var _camera: Camera3D
var _player: GodotPlayerController
var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _platform: MeshInstance3D
var _platform_col_shape: CollisionShape3D
var _forward_gizmo_root: Node3D
var _forward_line_mesh: MeshInstance3D
var _sword_tip_marker_mesh: MeshInstance3D

var _current_model_index: int = 0
var _mouse_orbiting: bool = false
var _is_slow_motion: bool = false
var _is_paused: bool = false
var _is_simulating_walk: bool = false

# Menú Clásico de Configuración (Paridad Universal Spec 74)
var _start_menu_core: StartMenuCore
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _start_menu_backdrop: ColorRect
var _start_menu_panel: Control
var _input_device: InputDeviceCore
var _menu_stick_nav_y: bool = false
var _menu_stick_nav_x: bool = false
var _lt_trigger_held: bool = false
var _rt_trigger_held: bool = false

@export var show_hud: bool = false:
	set(value):
		show_hud = value
		_apply_hud_visibility()

# Nodos de UI (solo en runtime)
var _hud_layer: CanvasLayer
var _model_lbl: Label
var _model_desc_lbl: Label
var _footer_lbl: Label
var _portal_prompt_lbl: Label
var _hub_return_portal: ReturnCrystalPortal = null

# Retrocompatibilidad de variables para tests existentes
var _btn_next_model: Button = null
var _btn_slow_mo: Button = null
var _btn_pause: Button = null
var _btn_reset_cam: Button = null
var _btn_walk: Button = null
var _btn_toggle_move: Button = null
var _btn_back: Button = null
var _magic_orchestrator: GodotMagicSystemOrchestrator = null


func _ready() -> void:
	_current_model_index = default_model_index
	_camera_core = OrbitInspectionCameraCore.new(3.0, 0.35, 0.0)
	_start_menu_core = StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)
	_input_device = InputDeviceCore.new()

	_setup_environment_and_platform()
	_setup_player()
	_setup_camera()
	_apply_showroom_player_preferences()

	# En modo editor (@tool Live Preview)
	if Engine.is_editor_hint():
		_apply_model(_current_model_index)
		_apply_editor_attack_preview()
		return

	# En modo de juego (Runtime)
	Engine.time_scale = 1.0
	_setup_magic_system()
	_setup_ui()
	_apply_model(_current_model_index)
	_update_model_display()
	if preview_enabled:
		_apply_editor_attack_preview()


# --- CONFIGURACIÓN DEFENSIVA Y REACTIVA DE NODOS ---

func _setup_environment_and_platform() -> void:
	# 1. WorldEnvironment
	_world_env = get_node_or_null("ShowroomWorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "ShowroomWorldEnvironment"
		var env := Environment.new()
		env.background_mode = Environment.BG_SKY
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.40, 0.65, 0.95)
		sky_mat.sky_horizon_color = Color(0.75, 0.82, 0.90)
		sky_mat.ground_bottom_color = Color(0.18, 0.22, 0.16)
		sky_mat.ground_horizon_color = Color(0.55, 0.65, 0.52)
		var sky_res := Sky.new()
		sky_res.sky_material = sky_mat
		env.sky = sky_res
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = ambient_energy
		_world_env.environment = env
		add_child(_world_env)
	else:
		_update_lighting()

	# 2. Sol direccional
	_sun = get_node_or_null("ShowroomSun") as DirectionalLight3D
	if _sun == null:
		_sun = DirectionalLight3D.new()
		_sun.name = "ShowroomSun"
		_sun.light_color = sun_color
		_sun.light_energy = sun_energy
		_sun.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
		_sun.shadow_enabled = true
		add_child(_sun)
	else:
		_update_lighting()

	# 3. Plataforma de suelo Cyclops (Editor-Friendly, sin MeshInstance3D procedural)
	var legacy_platform := get_node_or_null("ShowroomPlatform")
	if legacy_platform != null:
		remove_child(legacy_platform)
		legacy_platform.free()

	_hub_return_portal = get_node_or_null("HubReturnPortal") as ReturnCrystalPortal
	if _hub_return_portal != null and not _hub_return_portal.return_requested.is_connected(_return_to_hub):
		_hub_return_portal.return_requested.connect(_return_to_hub)


func _setup_player() -> void:
	_player = get_node_or_null("ShowroomPlayer") as GodotPlayerController
	if _player == null:
		_player = get_node_or_null("PlayerCharacter") as GodotPlayerController
	if _player == null:
		var packed_player := load("res://src/scenes/player/player_character.tscn") as PackedScene
		if packed_player != null:
			_player = packed_player.instantiate() as GodotPlayerController
		else:
			_player = GodotPlayerController.new()
		_player.name = "ShowroomPlayer"
		_player.position = Vector3(0.0, 0.02, 0.0)
		add_child(_player)

	if _player.get_locomotion_core() == null:
		_player.setup(null, 1.4, 0.35)
	_player.set_lock_horizontal_movement(false)
	if not Engine.is_editor_hint():
		_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	_camera = get_node_or_null("ShowroomOrbitCamera") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "ShowroomOrbitCamera"
		_camera.current = true
		_camera.fov = 42.0
		add_child(_camera)
	else:
		_camera.current = true

	_update_camera_transform()


func _setup_ui() -> void:
	_setup_hud()
	_setup_start_menu()


func _setup_hud() -> void:
	_hud_layer = get_node_or_null("ShowroomHUD") as CanvasLayer
	if _hud_layer == null:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "ShowroomHUD"
		add_child(_hud_layer)

	for child in _hud_layer.get_children():
		child.queue_free()

	# Badge superior izquierdo minimalista con modelo actual
	var badge_panel := PanelContainer.new()
	badge_panel.name = "ModelBadgePanel"
	badge_panel.position = Vector2(20.0, 20.0)
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.07, 0.09, 0.12, 0.85)
	badge_style.border_color = Color(0.35, 0.45, 0.60, 0.90)
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(6)
	badge_style.content_margin_left = 12.0
	badge_style.content_margin_top = 8.0
	badge_style.content_margin_right = 12.0
	badge_style.content_margin_bottom = 8.0
	badge_panel.add_theme_stylebox_override("panel", badge_style)
	badge_panel.visible = show_hud
	_hud_layer.add_child(badge_panel)

	var badge_vbox := VBoxContainer.new()
	badge_vbox.add_theme_constant_override("separation", 2)
	badge_panel.add_child(badge_vbox)

	_model_lbl = Label.new()
	_model_lbl.text = "Modelo: ..."
	_model_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	_model_lbl.add_theme_font_size_override("font_size", 13)
	badge_vbox.add_child(_model_lbl)

	_model_desc_lbl = Label.new()
	_model_desc_lbl.text = "[TAB] Cambiar Modelo"
	_model_desc_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
	_model_desc_lbl.add_theme_font_size_override("font_size", 11)
	badge_vbox.add_child(_model_desc_lbl)

	# Footer adaptativo inferior unificado
	var footer_panel := PanelContainer.new()
	footer_panel.name = "AdaptiveFooterPanel"
	footer_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer_panel.offset_top = -45.0
	var f_style := StyleBoxFlat.new()
	f_style.bg_color = Color(0.05, 0.07, 0.09, 0.85)
	f_style.content_margin_left = 16.0
	f_style.content_margin_top = 6.0
	f_style.content_margin_right = 16.0
	f_style.content_margin_bottom = 6.0
	footer_panel.add_theme_stylebox_override("panel", f_style)
	footer_panel.visible = show_hud
	_hud_layer.add_child(footer_panel)

	_footer_lbl = Label.new()
	_footer_lbl.text = "🎮 WASD: Mover | Espacio: Salto | J / Clic Izq: Combo | F / Clic Der: Levantar | Clic Central: Orbitar | TAB: Modelo | ESC: Menú"
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
	_footer_lbl.add_theme_font_size_override("font_size", 12)
	footer_panel.add_child(_footer_lbl)

	_portal_prompt_lbl = Label.new()
	_portal_prompt_lbl.name = "PortalPromptLabel"
	_portal_prompt_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_portal_prompt_lbl.offset_top = -95.0
	_portal_prompt_lbl.offset_bottom = -52.0
	_portal_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_prompt_lbl.add_theme_color_override("font_color", Color(0.92, 0.85, 1.0))
	_portal_prompt_lbl.add_theme_font_size_override("font_size", 14)
	_portal_prompt_lbl.visible = false
	_hud_layer.add_child(_portal_prompt_lbl)


func _setup_start_menu() -> void:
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
	_config_menu_adapter.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_config_menu_adapter.grow_vertical = Control.GROW_DIRECTION_BOTH
	_config_menu_adapter.custom_minimum_size = Vector2(680.0, 420.0)
	_config_menu_adapter.visible = false
	_start_menu_panel = _config_menu_adapter
	_hud_layer.add_child(_config_menu_adapter)

	_config_menu_adapter.option_adjusted.connect(_on_config_row_adjusted)
	_config_menu_adapter.option_activated.connect(_on_config_row_activated)
	_refresh_start_menu_ui()


func _get_config_options() -> Array[Dictionary]:
	return [
		{
			"title": "Escala de Pixelado",
			"value": "1x",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Colorimetría (Hora del Sol)",
			"value": "[No disponible]",
			"is_action": false,
			"disabled": true
		},
		{
			"title": "Intensidad del Viento",
			"value": "[No disponible]",
			"is_action": false,
			"disabled": true
		},
		{
			"title": "Visibilidad del Glifo",
			"value": "[No disponible]",
			"is_action": false,
			"disabled": true
		},
		{
			"title": "Tipo de Cámara",
			"value": "Orbital 360°",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Movimiento del Stick",
			"value": "Libre 360°" if (_start_menu_core != null and _start_menu_core.is_free_360_movement_enabled()) else "8 Direcciones",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Giro del Personaje",
			"value": "Suave" if (_start_menu_core != null and _start_menu_core.is_smooth_character_turn_enabled()) else "Instantáneo",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Animación Clásica DS",
			"value": "15 FPS (DS)" if (_start_menu_core != null and _start_menu_core.is_stepped_15fps_enabled()) else "60 FPS (Fluido)",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Área de Espada (Hitbox)",
			"value": "Visible" if (_start_menu_core != null and _start_menu_core.is_showing_debug_hitbox()) else "Oculta",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Datos Técnicos (FPS)",
			"value": "Visibles" if (_start_menu_core != null and _start_menu_core.is_showing_debug_telemetry()) else "Ocultos",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Volver al Hub",
			"value": "[ Regresar a la Aldea Central ]",
			"is_action": true,
			"disabled": false
		}
	]


func _on_config_row_adjusted(idx: int, dir: int) -> void:
	if _config_menu_adapter != null and _config_menu_adapter.is_row_disabled(idx):
		return
	match idx:
		5: # Movimiento Stick
			if _start_menu_core != null:
				_start_menu_core._free_360_movement = not _start_menu_core._free_360_movement
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
				_apply_showroom_player_preferences()
				_start_menu_core.set_last_action_message("Caminata: %s" % ("Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones"))
		6: # Giro Personaje
			if _start_menu_core != null:
				_start_menu_core._smooth_character_turn = not _start_menu_core._smooth_character_turn
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
				_apply_showroom_player_preferences()
				_start_menu_core.set_last_action_message("Giro: %s" % ("Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo"))
		7: # Animación 15 FPS
			if _start_menu_core != null:
				_start_menu_core._stepped_15fps = not _start_menu_core._stepped_15fps
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
				_apply_showroom_player_preferences()
				_start_menu_core.set_last_action_message("Animación: %s" % ("15 FPS (DS)" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS (Fluido)"))
		8: # Hitbox
			if _start_menu_core != null:
				_start_menu_core._show_debug_hitbox = not _start_menu_core._show_debug_hitbox
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
				_start_menu_core.set_last_action_message("Hitbox: %s" % ("Visible" if _start_menu_core.is_showing_debug_hitbox() else "Oculta"))
		9: # Datos Técnicos
			if _start_menu_core != null:
				_start_menu_core._show_debug_telemetry = not _start_menu_core._show_debug_telemetry
				PlayerSessionCore.sync_from_start_menu(_start_menu_core)
				_start_menu_core.set_last_action_message("Datos técnicos: %s" % ("Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos"))
		10: # Volver al Hub
			_return_to_hub()
	_refresh_start_menu_ui()


func _on_config_row_activated(idx: int) -> void:
	if idx == 10:
		_return_to_hub()
	else:
		_on_config_row_adjusted(idx, 1)


func _apply_showroom_player_preferences() -> void:
	if _player == null or _start_menu_core == null:
		return
	if _player.get_visual_config() != null:
		_player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if _player.get_locomotion_config() != null:
		var loco_cfg := _player.get_locomotion_config()
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null:
		return
	var is_open: bool = _start_menu_core.is_open()
	if _start_menu_backdrop != null:
		_start_menu_backdrop.visible = is_open
	if _config_menu_adapter != null:
		_config_menu_adapter.visible = is_open
		if is_open:
			var is_gamepad: bool = _input_device != null and _input_device.is_gamepad()
			_config_menu_adapter.set_active_device_is_gamepad(is_gamepad)
			_config_menu_adapter.setup_options(_get_config_options())
			_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())
			if _start_menu_core.get_last_action_message() != "":
				_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())


func is_start_menu_open() -> bool:
	return _start_menu_core != null and _start_menu_core.is_open()


func set_start_menu_open(open: bool) -> void:
	if _start_menu_core == null:
		return
	_start_menu_core.set_open(open)
	if open:
		_start_menu_core.set_active_tab(StartMenuCore.TAB_OPTIONS)
		_start_menu_core.set_custom_options_count(11)
	if _player != null:
		_player.enable_auto_physics_step(not open)
		if open:
			_player.velocity = Vector3.ZERO
	_menu_stick_nav_y = false
	_menu_stick_nav_x = false
	_refresh_start_menu_ui()
	_update_footer_label()


func get_start_menu_panel() -> Control:
	return _config_menu_adapter


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_menu_adapter


# --- SETTERS REACTIVOS Y ACTUALIZACIÓN EN VIVO (LIVE PREVIEW) ---

func _set_platform_radius(value: float) -> void:
	platform_radius = value
	_update_platform_mesh_and_collision()


func _set_platform_height(value: float) -> void:
	platform_height = value
	_update_platform_mesh_and_collision()


func _set_platform_color(value: Color) -> void:
	platform_color = value
	_update_platform_material()


func _set_sun_energy(value: float) -> void:
	sun_energy = value
	_update_lighting()


func _set_sun_color(value: Color) -> void:
	sun_color = value
	_update_lighting()


func _set_ambient_energy(value: float) -> void:
	ambient_energy = value
	_update_lighting()


func _set_default_model_index(value: int) -> void:
	default_model_index = clampi(value, 0, HUMANOID_MODELS.size() - 1)
	_current_model_index = default_model_index
	if _player != null:
		_apply_model(_current_model_index)
	_update_model_display()


func _update_platform_mesh_and_collision() -> void:
	if _platform != null:
		var cyl := _platform.mesh as CylinderMesh
		if cyl == null:
			cyl = CylinderMesh.new()
			cyl.radial_segments = 32
			_platform.mesh = cyl
		cyl.top_radius = platform_radius
		cyl.bottom_radius = platform_radius
		cyl.height = platform_height
		_platform.position = Vector3(0.0, -platform_height * 0.5, 0.0)

	if _platform_col_shape != null:
		var col := _platform_col_shape.shape as CylinderShape3D
		if col == null:
			col = CylinderShape3D.new()
			_platform_col_shape.shape = col
		col.radius = platform_radius
		col.height = platform_height


func _update_platform_material() -> void:
	if _platform == null:
		return
	var mat := _platform.material_override as StandardMaterial3D
	if mat == null:
		mat = _platform.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.roughness = 0.85
		_platform.material_override = mat
	mat.albedo_color = platform_color


func _update_lighting() -> void:
	if _sun != null:
		_sun.light_color = sun_color
		_sun.light_energy = sun_energy

	if _world_env != null and _world_env.environment != null:
		_world_env.environment.ambient_light_energy = ambient_energy


# --- CICLOS DE PROCESO Y ENTRADA (GUARDADOS DE MODO EDITOR) ---

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if preview_enabled and preview_autoplay and preview_attack > 0:
			preview_time = fmod(preview_time + (delta * preview_speed), 1.0)
			return
		_sync_editor_animation_player_dock_preview()
		return
	if preview_enabled and preview_autoplay and preview_attack > 0:
		preview_time = fmod(preview_time + (delta * preview_speed), 1.0)
	if _magic_orchestrator != null and _player != null:
		var menu_open: bool = _start_menu_core != null and _start_menu_core.is_open()
		_magic_orchestrator.step_for_player(_player, delta, null, null, [], menu_open)
	_handle_gamepad_camera_input(delta)
	_update_camera_transform()


func _setup_magic_system() -> void:
	if _player == null:
		return
	_magic_orchestrator = GodotMagicSystemOrchestrator.new()
	_magic_orchestrator.name = "MagicSystemOrchestrator"
	add_child(_magic_orchestrator)
	_magic_orchestrator.setup(
		self,
		_player.get_input_adapter(),
		_camera,
		null,
		true,
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
		_player
	)


func _sync_editor_animation_player_dock_preview() -> void:
	if _player == null:
		return
	var adapter := _player.get_visual_adapter()
	if adapter == null:
		return
	adapter.sync_editor_animation_player_dock_preview(preview_show_trail)
	var top_ap := adapter.get_editor_top_animation_player()
	var ap := adapter.get_animation_player()
	var active_anim: String = ""
	if top_ap != null and top_ap.current_animation != "":
		active_anim = top_ap.current_animation
	elif ap != null and ap.current_animation != "":
		active_anim = ap.current_animation
	var is_attack_clip: bool = (active_anim == "Attack_1" or active_anim == "Attack_2" or active_anim == "Attack_3")
	_update_forward_and_tip_gizmo(preview_show_forward_gizmo and is_attack_clip)


func _handle_gamepad_camera_input(delta: float) -> void:
	if _camera_core == null:
		return

	# Stick derecho para orbitar
	var joy_rx: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_ry: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	var deadzone: float = 0.15

	if abs(joy_rx) > deadzone or abs(joy_ry) > deadzone:
		var delta_yaw: float = -joy_rx * delta * 2.8
		var delta_pitch: float = -joy_ry * delta * 2.0
		_camera_core.orbit(delta_yaw, delta_pitch)

	# Gatillos LT / RT para cambiar modo de cámara (con histéresis de flanco)
	var trigger_rt: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	var trigger_lt: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	_process_trigger_axis(trigger_lt, trigger_rt)

	if _portal_prompt_lbl != null:
		var near_portal: bool = _hub_return_portal != null and _hub_return_portal.is_player_near()
		_portal_prompt_lbl.visible = show_hud and near_portal
		if near_portal:
			_portal_prompt_lbl.text = _hub_return_portal.prompt_text


func _process_trigger_axis(trigger_lt: float, trigger_rt: float) -> void:
	if _start_menu_core != null and _start_menu_core.is_open():
		return
	if trigger_rt > 0.55:
		if not _rt_trigger_held:
			_rt_trigger_held = true
			cycle_camera_mode(1)
	elif trigger_rt < 0.25:
		_rt_trigger_held = false

	if trigger_lt > 0.55:
		if not _lt_trigger_held:
			_lt_trigger_held = true
			cycle_camera_mode(-1)
	elif trigger_lt < 0.25:
		_lt_trigger_held = false


func cycle_camera_mode(step: int) -> void:
	if _camera_core == null:
		return
	_camera_core.cycle_mode(step)
	_apply_camera_mode_player_lock()
	_update_camera_transform()


func _apply_camera_mode_player_lock() -> void:
	if _player == null or _camera_core == null:
		return
	var is_free: bool = _camera_core.is_free_mode()
	if not is_free:
		if _player.is_inside_tree():
			_player.global_position.x = 0.0
			_player.global_position.z = 0.0
		else:
			_player.position.x = 0.0
			_player.position.z = 0.0
	_player.set_lock_horizontal_movement(not is_free)


func _apply_hud_visibility() -> void:
	if _hud_layer == null:
		return
	var badge := _hud_layer.get_node_or_null("ModelBadgePanel") as Control
	if badge != null:
		badge.visible = show_hud
	var footer := _hud_layer.get_node_or_null("AdaptiveFooterPanel") as Control
	if footer != null:
		footer.visible = show_hud


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if _input_device != null and _input_device.process_input_event(event):
		_update_footer_label()

	# 1. Manejo exclusivo cuando el Menú START está abierto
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
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(-1)
					_refresh_start_menu_ui()
				JOY_BUTTON_DPAD_RIGHT:
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(1)
					_refresh_start_menu_ui()
				JOY_BUTTON_A:
					if _config_menu_adapter != null:
						_config_menu_adapter.activate_current_option()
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
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(1)
					_refresh_start_menu_ui()
				elif event.axis_value <= -0.55 and not _menu_stick_nav_x:
					_menu_stick_nav_x = true
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(-1)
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
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(-1)
					_refresh_start_menu_ui()
				KEY_RIGHT, KEY_D:
					if _config_menu_adapter != null:
						_config_menu_adapter.adjust_current_option(1)
					_refresh_start_menu_ui()
				KEY_ENTER, KEY_SPACE:
					if _config_menu_adapter != null:
						_config_menu_adapter.activate_current_option()
					_refresh_start_menu_ui()
				KEY_ESCAPE:
					set_start_menu_open(false)
			return

	# 2. Manejo de apertura de menú START
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			set_start_menu_open(true)
			return
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			set_start_menu_open(true)
			return

	# 3. Interacción con ratón para cámara de inspección (Clic Central para órbita, rueda para zoom)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if _camera_core != null:
				_camera_core.zoom(-0.35)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _camera_core != null:
				_camera_core.zoom(0.35)

	elif event is InputEventMouseMotion and _mouse_orbiting:
		var mm := event as InputEventMouseMotion
		if _camera_core != null:
			_camera_core.orbit(-mm.relative.x * 0.005, -mm.relative.y * 0.005)

	# 4. Atajos de teclado y gamepad en Showroom
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key_event := event as InputEventKey
		match key_event.keycode:
			KEY_E, KEY_ENTER:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					if get_viewport() != null:
						get_viewport().set_input_as_handled()
					_return_to_hub()
			KEY_TAB:
				_on_next_model_pressed()
			KEY_P:
				_toggle_pause()
			KEY_R:
				if _camera_core != null:
					_camera_core.yaw = 0.0
					_camera_core.pitch = 0.35
					_camera_core.distance = 3.0
			KEY_K:
				_toggle_walk()
			KEY_M:
				_toggle_horizontal_movement()
			KEY_BRACKETLEFT:
				cycle_camera_mode(-1)
			KEY_BRACKETRIGHT:
				cycle_camera_mode(1)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B, JOY_BUTTON_X:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					if get_viewport() != null:
						get_viewport().set_input_as_handled()
					_return_to_hub()
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_TRIGGER_LEFT:
			_process_trigger_axis(jm.axis_value, 1.0 if _rt_trigger_held else 0.0)
		elif jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			_process_trigger_axis(1.0 if _lt_trigger_held else 0.0, jm.axis_value)


func _update_camera_transform() -> void:
	if _camera == null or _camera_core == null:
		return
	var target_pos := Vector3.ZERO
	if _player != null:
		target_pos = _player.global_position if _player.is_inside_tree() else _player.position

	var cam_pos: Vector3 = _camera_core.get_camera_position(target_pos)
	var look_target: Vector3 = _camera_core.get_look_at_target(target_pos)
	if _camera.is_inside_tree():
		_camera.global_position = cam_pos
		_camera.look_at(look_target, Vector3.UP)
	else:
		_camera.position = cam_pos
		_camera.look_at_from_position(cam_pos, look_target, Vector3.UP)


func _on_next_model_pressed() -> void:
	_current_model_index = (_current_model_index + 1) % HUMANOID_MODELS.size()
	_apply_model(_current_model_index)
	_update_model_display()


func _apply_model(index: int) -> void:
	if _player == null:
		return
	_forward_gizmo_root = null
	_forward_line_mesh = null
	_sword_tip_marker_mesh = null
	var m: Dictionary = HUMANOID_MODELS[index]
	var path: String = str(m["path"])
	_player.switch_model(path)
	if preview_enabled:
		_apply_editor_attack_preview()


func _update_model_display() -> void:
	if _model_lbl != null:
		var m: Dictionary = HUMANOID_MODELS[_current_model_index]
		_model_lbl.text = "Modelo [%d/%d]: %s" % [_current_model_index + 1, HUMANOID_MODELS.size(), m["name"]]
	if _model_desc_lbl != null:
		_model_desc_lbl.text = "[TAB] Cambiar Modelo"


func _update_footer_label() -> void:
	if _footer_lbl == null:
		return
	var is_gamepad: bool = _input_device != null and _input_device.is_gamepad()
	if is_gamepad:
		_footer_lbl.text = "🎮 Stick Izq: Mover | A: Salto | B: Combo | X: Levantar | Stick Der: Orbitar | START: Menú"
	else:
		_footer_lbl.text = "🎮 WASD: Mover | Espacio: Salto | J / Clic Izq: Combo | F / Clic Der: Levantar | Clic Central: Orbitar | TAB: Modelo | ESC: Menú"


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	if _is_paused:
		Engine.time_scale = 0.0
		if _btn_pause != null:
			_btn_pause.text = "▶️ Reanudar [P]"
	else:
		Engine.time_scale = 0.25 if _is_slow_motion else 1.0
		if _btn_pause != null:
			_btn_pause.text = "⏸ Pausa [P]"


func _toggle_slow_motion() -> void:
	_is_slow_motion = not _is_slow_motion
	if not _is_paused:
		Engine.time_scale = 0.25 if _is_slow_motion else 1.0
	if _btn_slow_mo != null:
		_btn_slow_mo.text = "⚡ Velocidad 1.0x" if _is_slow_motion else "🐢 Cámara Lenta (0.25x)"


func _toggle_horizontal_movement() -> void:
	if _player == null:
		return
	var new_locked: bool = not _player.lock_horizontal_movement
	_player.set_lock_horizontal_movement(new_locked)
	if _btn_toggle_move != null:
		_btn_toggle_move.text = "🔒 Anclar al Centro [M]" if not new_locked else "🏃 Desbloquear Movimiento [M]"


func _toggle_walk() -> void:
	if _player == null:
		return
	_is_simulating_walk = not _is_simulating_walk
	_player.set_simulate_walk_in_place(_is_simulating_walk)
	if _btn_walk != null:
		_btn_walk.text = "⏹ Detener Caminata [K]" if _is_simulating_walk else "🚶 Caminar en el sitio [K]"


func _return_to_hub() -> void:
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://levels/hub/hub_level.tscn")


func _return_to_boot_selector() -> void:
	_return_to_hub()


func _resolve_preview_state_name() -> String:
	match preview_attack:
		1:
			return CharacterVisualConfig.STATE_ATTACK_1
		2:
			return CharacterVisualConfig.STATE_ATTACK_2
		3:
			return CharacterVisualConfig.STATE_ATTACK_3
		_:
			return CharacterVisualConfig.STATE_IDLE


func _apply_editor_attack_preview() -> void:
	if _player == null:
		return
	var adapter := _player.get_visual_adapter()
	if adapter == null:
		return

	if attack_1_pose_profile != null:
		adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_1, attack_1_pose_profile)
	if attack_2_pose_profile != null:
		adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_2, attack_2_pose_profile)
	if attack_3_pose_profile != null:
		adapter.set_attack_pose_profile(CharacterVisualConfig.STATE_ATTACK_3, attack_3_pose_profile)

	if _player.get_visual_config() != null:
		_player.get_visual_config().slash_trail_enabled = preview_show_trail

	if not preview_enabled or preview_attack == 0:
		adapter.apply_animation_state(CharacterVisualConfig.STATE_IDLE, 0.0)
		_update_forward_and_tip_gizmo(false)
		return

	if not Engine.is_editor_hint():
		_player.enable_auto_physics_step(false)

	var state_name := _resolve_preview_state_name()
	adapter.preview_attack_at_normalized_time(state_name, preview_time, preview_show_trail)
	_update_forward_and_tip_gizmo(preview_show_forward_gizmo)


func _update_forward_and_tip_gizmo(visible_flag: bool) -> void:
	if _player == null:
		return
	var adapter := _player.get_visual_adapter()
	if adapter == null:
		return

	var visual_pivot := _player.get_node_or_null("VisualPivot") as Node3D
	if visual_pivot == null:
		return

	if _forward_gizmo_root == null:
		_forward_gizmo_root = Node3D.new()
		_forward_gizmo_root.name = "__ComboPreviewGizmo"
		visual_pivot.add_child(_forward_gizmo_root)

		_forward_line_mesh = MeshInstance3D.new()
		_forward_line_mesh.name = "ForwardAxisLine"
		var box := BoxMesh.new()
		box.size = Vector3(0.025, 0.025, 1.40)
		var line_mat := StandardMaterial3D.new()
		line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line_mat.albedo_color = Color(0.20, 0.95, 0.45, 0.90)
		box.material = line_mat
		_forward_line_mesh.mesh = box
		_forward_line_mesh.position = Vector3(0.0, 0.48, 0.70)
		_forward_gizmo_root.add_child(_forward_line_mesh)

		_sword_tip_marker_mesh = MeshInstance3D.new()
		_sword_tip_marker_mesh.name = "SwordTipMarker"
		var sph := SphereMesh.new()
		sph.radius = 0.045
		sph.height = 0.09
		var tip_mat := StandardMaterial3D.new()
		tip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tip_mat.albedo_color = Color(1.0, 0.30, 0.20, 0.95)
		sph.material = tip_mat
		_sword_tip_marker_mesh.mesh = sph
		_forward_gizmo_root.add_child(_sword_tip_marker_mesh)

	_forward_gizmo_root.visible = visible_flag
	if visible_flag and _sword_tip_marker_mesh != null:
		_sword_tip_marker_mesh.position = adapter.get_sword_blade_tip_in_visual_pivot()


func get_forward_gizmo_root() -> Node3D:
	return _forward_gizmo_root


func get_sword_tip_marker_mesh() -> MeshInstance3D:
	return _sword_tip_marker_mesh
