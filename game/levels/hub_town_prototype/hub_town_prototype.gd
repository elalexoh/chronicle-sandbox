class_name HubTownPrototype
extends Node3D
## 3D Prototyping Level 'HubTownPrototype' with Cyclops Level Builder (Spec 57 & Spec 70).
## Provides a modular 2x2 grid canvas for level design greyboxing with Cyclops,
## featuring the universal Clavat player controller and retro NDS isometric follow camera.

const PATH_HUB_SCENE: String = "res://levels/hub/hub_level.tscn"

@export_group("Player Character")
@export var player_node: GodotPlayerController

@onready var _cyclops_root: Node3D = $CyclopsGeometry
@onready var _player_spawn: Marker3D = $PlayerSpawn
@onready var _camera: Camera3D = $Camera3D
@onready var _perf_label: Label = $DebugHud/MarginContainer/VBoxContainer/PerfLabel
@onready var _footer_label: Label = $DebugHud/MarginContainer/VBoxContainer/FooterLabel

var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _perf_monitor: PerformanceMonitorCore
var _input_device: InputDeviceCore
var _screen_transition: GodotScreenTransitionAdapter
var _hub_return_portal: ReturnCrystalPortal
var _hud_accum_sec: float = 0.0

var _start_menu_core: StartMenuCore
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _menu_stick_nav_y: bool = false
var _menu_stick_nav_x: bool = false
var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]
var _current_scale_index: int = 1


func _ready() -> void:
	_perf_monitor = PerformanceMonitorCore.new()
	_input_device = InputDeviceCore.new()
	_camera_core = FollowCameraCore.new()

	_ensure_cyclops_2x2_grid()
	_setup_player()
	_setup_camera()
	_setup_hud()
	_setup_hub_return_portal()


func _ensure_cyclops_2x2_grid() -> void:
	if _cyclops_root == null:
		_cyclops_root = get_node_or_null("CyclopsGeometry") as Node3D
	if _cyclops_root == null:
		_cyclops_root = Node3D.new()
		_cyclops_root.name = "CyclopsGeometry"
		add_child(_cyclops_root)

	# Suelo físico de contingencia con StaticBody3D y BoxShape3D para garantizar colisión sólida runtime
	var floor_body := _cyclops_root.get_node_or_null("RuntimeFloorCollision") as StaticBody3D
	if floor_body == null:
		floor_body = StaticBody3D.new()
		floor_body.name = "RuntimeFloorCollision"
		floor_body.collision_layer = 1
		floor_body.collision_mask = 1
		var shape := CollisionShape3D.new()
		shape.name = "CollisionShape3D"
		var box := BoxShape3D.new()
		box.size = Vector3(20.0, 1.0, 20.0)
		shape.shape = box
		shape.position = Vector3(0.0, -0.5, 0.0)
		floor_body.add_child(shape)
		_cyclops_root.add_child(floor_body)

	# Si ya existen los 4 cuadrantes guardados en la escena, no duplicar
	if _cyclops_root.has_node("Block_NW") and _cyclops_root.has_node("Block_NE") and \
	   _cyclops_root.has_node("Block_SW") and _cyclops_root.has_node("Block_SE"):
		return

	# Dimensiones de cada cuadrante: 10m x 1m x 10m formando un área total de 20m x 20m
	var half_w: float = 10.0
	var depth_y: float = 1.0

	var quadrants: Dictionary = {
		"Block_NW": AABB(Vector3(-half_w, -depth_y, -half_w), Vector3(half_w, depth_y, half_w)),
		"Block_NE": AABB(Vector3(0.0, -depth_y, -half_w), Vector3(half_w, depth_y, half_w)),
		"Block_SW": AABB(Vector3(-half_w, -depth_y, 0.0), Vector3(half_w, depth_y, half_w)),
		"Block_SE": AABB(Vector3(0.0, -depth_y, 0.0), Vector3(half_w, depth_y, half_w)),
	}

	for block_name: String in quadrants:
		if not _cyclops_root.has_node(block_name):
			var bounds: AABB = quadrants[block_name]
			var block := _create_cyclops_block(block_name, bounds)
			_cyclops_root.add_child(block)


func _create_cyclops_block(block_name: String, bounds: AABB) -> CyclopsBlock:
	var block := CyclopsBlock.new()
	block.name = block_name
	block.collision_type = 0 # StaticBody3D
	block.collision_layer = 1
	block.collision_mask = 1

	var mat_path := "res://addons/cyclops_level_builder/materials/grid.tres"
	if ResourceLoader.exists(mat_path):
		var mat := load(mat_path) as Material
		if mat != null:
			block.materials = [mat]

	var mesh := ConvexVolume.new()
	var mat_idx: int = 0 if not block.materials.is_empty() else -1
	mesh.init_block(bounds, Transform2D.IDENTITY, mat_idx)
	mesh.translate(-bounds.position)

	block.mesh_vector_data = mesh.to_mesh_vector_data()
	block.position = bounds.position
	return block


func _setup_player() -> void:
	var spawn_pos := Vector3(-5.0, 0.5, 5.0)
	if _player_spawn != null:
		spawn_pos = _player_spawn.global_position

	if player_node != null:
		_player = player_node
	else:
		_player = get_node_or_null("PlayerCharacter") as GodotPlayerController
		if _player == null:
			_player = get_node_or_null("Player") as GodotPlayerController
		if _player == null:
			_player = find_child("PlayerCharacter", true, false) as GodotPlayerController
		if _player == null:
			_player = find_child("Player", true, false) as GodotPlayerController

	if _player == null:
		_player = GodotPlayerController.new()
		_player.name = "PlayerCharacter"
		_player.position = spawn_pos
		add_child(_player)

	_player.setup(null, 1.4, 0.35)
	var session_path: String = PlayerSessionCore.get_active_model_path()
	if session_path != "":
		_player.switch_model(session_path)
	_player.position = spawn_pos
	_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	if _camera == null:
		_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		add_child(_camera)

	_camera.current = true
	_camera_adapter = GodotFollowCameraAdapter.new()
	_camera_adapter.name = "FollowCameraAdapter"
	add_child(_camera_adapter)
	_camera_adapter.setup(_player, _camera)
	_camera_core = _camera_adapter.get_camera_core()
	if _player != null:
		var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)


func _setup_hud() -> void:
	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)

	_start_menu_core = StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)
	if _camera_core != null:
		_start_menu_core.set_camera_core(_camera_core)

	var hud_layer: CanvasLayer = get_node_or_null("DebugHud") as CanvasLayer
	if hud_layer == null:
		hud_layer = CanvasLayer.new()
		hud_layer.name = "DebugHud"
		add_child(hud_layer)

	_start_menu_backdrop = ColorRect.new()
	_start_menu_backdrop.name = "StartMenuBackdrop"
	_start_menu_backdrop.color = Color(0.0, 0.0, 0.0, 0.65)
	_start_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_menu_backdrop.visible = false
	hud_layer.add_child(_start_menu_backdrop)

	_start_menu_panel = PanelContainer.new()
	_start_menu_panel.name = "StartMenuPanel"
	_start_menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	_start_menu_panel.offset_left = -280.0
	_start_menu_panel.offset_top = -180.0
	_start_menu_panel.offset_right = 280.0
	_start_menu_panel.offset_bottom = 180.0
	_start_menu_panel.visible = false
	hud_layer.add_child(_start_menu_panel)

	_config_menu_adapter = GodotClassicConfigMenuAdapter.new()
	_config_menu_adapter.name = "ClassicConfigMenuAdapter"
	_config_menu_adapter.option_adjusted.connect(_on_config_row_adjusted)
	_config_menu_adapter.option_activated.connect(_on_config_row_activated)
	_start_menu_panel.add_child(_config_menu_adapter)

	_apply_prototype_player_preferences()
	_update_footer_label()


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_menu_adapter


func is_start_menu_open() -> bool:
	return _start_menu_core != null and _start_menu_core.is_open()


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
	_refresh_start_menu_ui()
	_update_footer_label()


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null or _start_menu_backdrop == null or _start_menu_panel == null:
		return
	var is_open: bool = _start_menu_core.is_open()
	_start_menu_backdrop.visible = is_open
	_start_menu_panel.visible = is_open

	if is_open and _config_menu_adapter != null:
		_config_menu_adapter.set_active_device_is_gamepad(_input_device.is_gamepad())
		_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())
		_config_menu_adapter.setup_options(_build_config_options_list())
		_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())


func _build_config_options_list() -> Array[Dictionary]:
	var cam_name: String = FollowCameraConfig.get_preset_name(_current_camera_preset)

	return [
		{
			"title": "Escala de Pixelado",
			"value": "%dx" % _pixel_scales[_current_scale_index],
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
			"value": cam_name,
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Movimiento del Stick",
			"value": "Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Giro del Personaje",
			"value": "Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Animación Clásica DS",
			"value": "15 FPS" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Área de Espada (Hitbox)",
			"value": "[No aplicable]",
			"is_action": false,
			"disabled": true
		},
		{
			"title": "Datos Técnicos (FPS)",
			"value": "Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos",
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
	match idx:
		0: # Pixelado
			_current_scale_index = clampi(_current_scale_index + dir, 0, _pixel_scales.size() - 1)
			_start_menu_core.set_last_action_message("Pixelado ajustado a: %dx" % _pixel_scales[_current_scale_index])
		4: # Tipo de Cámara
			cycle_camera_preset(dir)
			_start_menu_core.set_last_action_message("Tipo de Cámara: %s" % FollowCameraConfig.get_preset_name(_current_camera_preset))
		5: # Movimiento del Stick
			_start_menu_core._free_360_movement = not _start_menu_core._free_360_movement
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_prototype_player_preferences()
			_start_menu_core.set_last_action_message("Caminata: %s" % ("Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones"))
		6: # Giro del Personaje
			_start_menu_core._smooth_character_turn = not _start_menu_core._smooth_character_turn
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_prototype_player_preferences()
			_start_menu_core.set_last_action_message("Giro: %s" % ("Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo"))
		7: # Animación Clásica DS
			_start_menu_core._stepped_15fps = not _start_menu_core._stepped_15fps
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_prototype_player_preferences()
			_start_menu_core.set_last_action_message("Animación: %s" % ("15 FPS (DS)" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS (Fluido)"))
		9: # Datos Técnicos (FPS)
			_start_menu_core._show_debug_telemetry = not _start_menu_core._show_debug_telemetry
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			if _perf_label != null:
				_perf_label.visible = _start_menu_core._show_debug_telemetry
			_start_menu_core.set_last_action_message("Datos técnicos: %s" % ("Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos"))
		10: # Volver al Hub
			_return_to_hub()


func _on_config_row_activated(idx: int) -> void:
	if idx == 10:
		_return_to_hub()
	else:
		_on_config_row_adjusted(idx, 1)


func _apply_prototype_player_preferences() -> void:
	if _player == null or _start_menu_core == null:
		return
	if _player.get_visual_config() != null:
		_player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if _player.get_locomotion_config() != null:
		var loco_cfg := _player.get_locomotion_config()
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()


var _current_camera_preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT


func _physics_process(delta: float) -> void:
	if _player != null:
		if _camera_adapter != null:
			var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
			_camera_adapter.step(delta, p_pos)
		var in_port := _player.get_input_adapter()
		if in_port != null:
			if in_port.is_camera_preset_next_just_pressed():
				cycle_camera_preset(1)
			elif in_port.is_camera_preset_prev_just_pressed():
				cycle_camera_preset(-1)

	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.25:
		_hud_accum_sec = 0.0
		_update_perf_label()


func _unhandled_input(event: InputEvent) -> void:
	if _input_device != null and _input_device.process_input_event(event):
		_update_footer_label()

	# Manejo exclusivo cuando el Menú START está abierto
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
				KEY_ENTER, KEY_KP_ENTER, KEY_J, KEY_SPACE:
					if _config_menu_adapter != null:
						_config_menu_adapter.activate_current_option()
					_refresh_start_menu_ui()
				KEY_ESCAPE, KEY_B:
					set_start_menu_open(false)
			return

		return

	# Gameplay Teclado
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_P:
				set_start_menu_open(true)
			KEY_E, KEY_ENTER:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					_return_to_hub()
			KEY_C:
				cycle_camera_preset(1)
			KEY_Z:
				cycle_camera_preset(-1)

	# Gameplay Gamepad
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_START:
				set_start_menu_open(true)
			JOY_BUTTON_B, JOY_BUTTON_X:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					_return_to_hub()
			JOY_BUTTON_DPAD_RIGHT:
				cycle_camera_preset(1)
			JOY_BUTTON_DPAD_LEFT:
				cycle_camera_preset(-1)


## Cycles sequentially through universal camera presets.
func cycle_camera_preset(dir: int = 1) -> FollowCameraConfig.Preset:
	var presets: Array[FollowCameraConfig.Preset] = [
		FollowCameraConfig.Preset.DEFAULT,
		FollowCameraConfig.Preset.PANORAMIC,
		FollowCameraConfig.Preset.ACTION,
		FollowCameraConfig.Preset.CUSTOM,
	]
	var cur_idx := presets.find(_current_camera_preset)
	if cur_idx == -1:
		cur_idx = 0
	var next_idx := (cur_idx + dir + presets.size()) % presets.size()
	_current_camera_preset = presets[next_idx]
	if _camera_adapter != null:
		_camera_adapter.apply_preset(_current_camera_preset, false)
	return _current_camera_preset


func _setup_hub_return_portal() -> void:
	_hub_return_portal = ReturnCrystalPortal.new()
	_hub_return_portal.name = "HubReturnPortal"
	_hub_return_portal.position = Vector3(0.0, 0.0, 7.5)
	_hub_return_portal.portal_color = Color(1.0, 0.55, 0.2, 1.0)
	_hub_return_portal.return_requested.connect(_return_to_hub)
	add_child(_hub_return_portal)


func _return_to_hub() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_HUB_SCENE, ScreenTransitionCore.Preset.DIAMOND_WIPE)
	else:
		get_tree().change_scene_to_file(PATH_HUB_SCENE)


func _return_to_boot_selector() -> void:
	_return_to_hub()


func _update_perf_label() -> void:
	if _perf_label == null or _perf_monitor == null:
		return
	_perf_label.text = "HUB TOWN PROTOTYPE | %s" % _perf_monitor.format_telemetry_line()


func _update_footer_label() -> void:
	if _footer_label == null or _input_device == null:
		return
	if _input_device.is_gamepad():
		_footer_label.text = "[Stick L] Move | [D-Pad ◄/►] Camera | (A) Jump | (B) / [E] HUB Crystal | [Start] Configuración"
	else:
		_footer_label.text = "[WASD] Move | [Z/C] Camera | [Space] Jump | [E / Enter] HUB Crystal | [ESC] Configuración"


func get_cyclops_root() -> Node3D:
	return _cyclops_root


func get_player() -> GodotPlayerController:
	return _player


func get_camera() -> Camera3D:
	return _camera


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func get_camera_core() -> FollowCameraCore:
	return _camera_core
