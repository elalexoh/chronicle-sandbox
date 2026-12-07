@tool
class_name CentralHubLevel
extends Node3D
## HUB Central 3D (Plaza del Reino) para FFCC: Ring of Fates.
## Proporciona un entorno unificado donde el jugador puede seleccionar su modelo 3D
## en un pedestal interactivo en tiempo real y viajar a cualquier zona mediante 4 portales físicos:
## 1. Mazmorra Tutorial (res://levels/tutorial/tutorial_level.tscn)
## 2. Bosque Sagrado (res://levels/forest/forest_level.tscn)
## 3. Hub Town Prototype (res://levels/hub_town_prototype/hub_town_prototype.tscn)
## 4. Showroom de Animaciones (res://src/scenes/showroom/animation_showroom_level.tscn)
## Incorpora la técnica de pixelado retro con SubViewportContainer y la cámara universal
## unificada 1:1 (GodotFollowCameraAdapter, FOV 32°, proyección perspectiva).

const PATH_TUTORIAL_SCENE: String = PlayerSessionCore.SCENE_TUTORIAL_DUNGEON
const PATH_FOREST_SCENE: String = PlayerSessionCore.SCENE_FOREST
const PATH_HUB_TOWN_SCENE: String = PlayerSessionCore.SCENE_HUB_TOWN_PROTOTYPE
const PATH_SHOWROOM_SCENE: String = PlayerSessionCore.SCENE_SHOWROOM
const PATH_TOON_HATCHING_SCENE: String = "res://src/scenes/sandbox_toon_hatching.tscn"
const PATH_SPELL_COMPILER_SCENE: String = "res://src/scenes/magic/TestArena.tscn"
const PATH_POC_SANDBOX_SCENE: String = PlayerSessionCore.SCENE_POC_SANDBOX
const PATH_ROOM_DURAZNO_SCENE: String = PlayerSessionCore.SCENE_ROOM_DURAZNO
const PATH_VILLAGE_DIORAMA_SCENE: String = PlayerSessionCore.SCENE_VILLAGE_DIORAMA
const PATH_POC_DUNGEON_SCENE: String = "res://levels/poc_dungeon/poc_dungeon_level.tscn"
const PATH_BOOT_SELECTOR: String = PlayerSessionCore.SCENE_BOOT_SELECTOR
const PATH_PSX_GROUND_TEX: String = "res://assets/models/psx_dungeon/TEX_Ground_04.png"

@export_group("Personaje Jugable")
@export var player_node: GodotPlayerController

@onready var _subviewport_container: SubViewportContainer = get_node_or_null("SubViewportContainer")
@onready var _subviewport: SubViewport = get_node_or_null("SubViewportContainer/SubViewport")
@onready var _world: Node3D = get_node_or_null("SubViewportContainer/SubViewport/World")
@onready var _camera: Camera3D = get_node_or_null("SubViewportContainer/SubViewport/Camera3D")
@onready var _ground: MeshInstance3D = get_node_or_null("SubViewportContainer/SubViewport/World/Ground")

var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _hud_layer: CanvasLayer
var _hud_prompt_label: Label
var _hud_footer_label: Label
var _input_device := InputDeviceCore.new()

var _pedestal_area: Area3D
var _pedestal_label: Label3D
var _crystal_mesh: MeshInstance3D
var _is_near_pedestal: bool = false

var _portals: Array[Dictionary] = []
var _active_portal_destination: String = ""
var _is_near_portal: bool = false
var _is_transitioning: bool = false
var _screen_transition: GodotScreenTransitionAdapter

var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]
var _current_scale_index: int = 1 ## 2x por defecto

var _start_menu_core: StartMenuCore
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _ff_pause_menu: GodotFfPauseMenuAdapter
var _party_orchestrator: GodotPartyOrchestrator
var _dialogue_core: DialogueCore
var _dialogue_ui: GodotDialogueFloatingUI
var _bootstrap_gameplay: GodotLevelGameplayBootstrap


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_setup_viewport_and_camera()
	_setup_ground_and_lighting()
	_setup_pedestal()
	_setup_npc()
	_setup_portals()
	_setup_player()
	_setup_hud()
	set_pixel_scale(PlayerSessionCore.get_active_pixel_scale())


func _setup_viewport_and_camera() -> void:
	if _subviewport_container == null:
		_subviewport_container = SubViewportContainer.new()
		_subviewport_container.name = "SubViewportContainer"
		_subviewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		_subviewport_container.stretch = true
		_subviewport_container.stretch_shrink = PlayerSessionCore.get_active_pixel_scale()
		add_child(_subviewport_container)

	if _subviewport == null:
		_subviewport = SubViewport.new()
		_subviewport.name = "SubViewport"
		_subviewport.handle_input_locally = false
		_subviewport.size = Vector2i(1280, 720)
		_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_subviewport_container.add_child(_subviewport)

	if _world == null:
		_world = Node3D.new()
		_world.name = "World"
		_subviewport.add_child(_world)

	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.current = true
		_subviewport.add_child(_camera)

	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 32.0

	_camera_adapter = GodotFollowCameraAdapter.new()
	_camera_adapter.name = "FollowCameraAdapter"
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
	add_child(_camera_adapter)
	_camera_adapter.setup(null, _camera)
	_camera_core = _camera_adapter.get_camera_core()


func _setup_ground_and_lighting() -> void:
	if _ground != null:
		var mat := StandardMaterial3D.new()
		if ResourceLoader.exists(PATH_PSX_GROUND_TEX):
			mat.albedo_texture = load(PATH_PSX_GROUND_TEX) as Texture2D
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
			mat.albedo_color = Color(0.9, 0.92, 0.95, 1.0)
		else:
			mat.albedo_color = Color(0.28, 0.35, 0.32, 1.0)
			mat.roughness = 0.8
		_ground.material_override = mat

		# Asegurar colisión física del suelo
		var body: StaticBody3D = _ground.get_node_or_null("GroundBody") as StaticBody3D
		if body == null:
			body = StaticBody3D.new()
			body.name = "GroundBody"
			_ground.add_child(body)
		body.collision_layer = 1
		body.collision_mask = 1

		var shape: CollisionShape3D = body.get_node_or_null("GroundShape") as CollisionShape3D
		if shape == null:
			shape = CollisionShape3D.new()
			shape.name = "GroundShape"
			body.add_child(shape)

		var box := BoxShape3D.new()
		box.size = Vector3(36.0, 1.0, 36.0)
		shape.shape = box
		shape.position = Vector3(0.0, -0.5, 0.0)

	_setup_plaza_borders()

	# Iluminación
	var sun: DirectionalLight3D = _subviewport.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun == null:
		sun = DirectionalLight3D.new()
		sun.name = "DirectionalLight3D"
		sun.transform = Transform3D(
			Vector3(0.866, -0.383, 0.321).normalized(),
			Vector3(0.0, 0.643, 0.766).normalized(),
			Vector3(-0.5, -0.663, 0.557).normalized(),
			Vector3(0.0, 14.0, 0.0)
		)
		sun.light_color = Color(1.0, 0.96, 0.88, 1.0)
		sun.light_energy = 1.6
		sun.shadow_enabled = true
		_subviewport.add_child(sun)

	var env_node: WorldEnvironment = _subviewport.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.12, 0.16, 0.22, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.68, 0.72, 0.78, 1.0)
		env.ambient_light_energy = 0.8
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env_node.environment = env
		_subviewport.add_child(env_node)


func _setup_plaza_borders() -> void:
	pass


func _setup_pedestal() -> void:
	if _world == null:
		return
	var pedestal_root := _world.get_node_or_null("ModelPedestal") as Node3D
	if pedestal_root == null:
		return
	_crystal_mesh = pedestal_root.get_node_or_null("FloatingCrystal") as MeshInstance3D
	_pedestal_label = pedestal_root.get_node_or_null("PedestalLabel") as Label3D
	if _pedestal_label != null:
		_pedestal_label.text = "CRISTAL DE IDENTIDAD\n[Presiona E / Enter / (B) para cambiar personaje]\nActual: %s" % PlayerSessionCore.get_active_model_name()
	_pedestal_area = pedestal_root.get_node_or_null("PedestalArea") as Area3D
	if _pedestal_area != null:
		if not _pedestal_area.body_entered.is_connected(_on_pedestal_entered):
			_pedestal_area.body_entered.connect(_on_pedestal_entered)
		if not _pedestal_area.body_exited.is_connected(_on_pedestal_exited):
			_pedestal_area.body_exited.connect(_on_pedestal_exited)


func _setup_npc() -> void:
	if _world == null:
		return
	var npc := _world.get_node_or_null("HubGuideNpc") as GodotNpcInteractable
	if npc == null:
		return
	_dialogue_core = DialogueCore.new()
	_dialogue_ui = GodotDialogueFloatingUI.new()
	_dialogue_ui.setup(_dialogue_core, _camera_adapter.camera_node if _camera_adapter != null else null)
	_dialogue_ui.dialogue_session_ended.connect(func() -> void:
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)
	if _hud_layer != null:
		_hud_layer.add_child(_dialogue_ui)
	else:
		add_child(_dialogue_ui)
	if not npc.interaction_started.is_connected(_on_hub_npc_interaction_started):
		npc.interaction_started.connect(_on_hub_npc_interaction_started)


func _on_hub_npc_interaction_started(target_npc: GodotNpcInteractable) -> void:
	if _player != null:
		_player.combat_enabled = false
		_player.enable_auto_physics_step(false)
		_player.velocity = Vector3.ZERO
	if _dialogue_ui != null:
		_dialogue_ui.start_npc_dialogue(target_npc)


func _setup_portals() -> void:
	if _world == null:
		return

	var portal_defs: Array[Dictionary] = [
		{
			"id": "tutorial",
			"name": "MAZMORRA TUTORIAL",
			"pos": Vector3(0.0, 0.0, -8.5),
			"dest": PATH_TUTORIAL_SCENE,
			"color": Color(0.3, 0.6, 1.0, 1.0)
		},
		{
			"id": "forest",
			"name": "BOSQUE SAGRADO",
			"pos": Vector3(8.5, 0.0, 0.0),
			"dest": PATH_FOREST_SCENE,
			"color": Color(0.2, 0.85, 0.35, 1.0)
		},
		{
			"id": "hub_town_prototype",
			"name": "HUB TOWN PROTOTYPE",
			"pos": Vector3(0.0, 0.0, 8.5),
			"dest": PATH_HUB_TOWN_SCENE,
			"color": Color(1.0, 0.55, 0.2, 1.0)
		},
		{
			"id": "showroom",
			"name": "SHOWROOM DE ANIMACIONES",
			"pos": Vector3(-8.5, 0.0, 0.0),
			"dest": PATH_SHOWROOM_SCENE,
			"color": Color(0.85, 0.3, 0.9, 1.0)
		},
		{
			"id": "toon_hatching",
			"name": "SALA TOON HATCHING (B/N)",
			"pos": Vector3(6.5, 0.0, -6.5),
			"dest": PATH_TOON_HATCHING_SCENE,
			"color": Color(0.92, 0.92, 0.95, 1.0)
		},
		{
			"id": "poc_sandbox",
			"name": "POC SANDBOX (CYCLOPS)",
			"pos": Vector3(-6.5, 0.0, -6.5),
			"dest": PATH_POC_SANDBOX_SCENE,
			"color": Color(1.0, 0.85, 0.2, 1.0)
		},
		{
			"id": "spell_compiler",
			"name": "ARENA DE HECHIZOS (NOITA)",
			"pos": Vector3(6.5, 0.0, 6.5),
			"dest": PATH_SPELL_COMPILER_SCENE,
			"color": Color(0.25, 0.9, 1.0, 1.0)
		},
		{
			"id": "village_diorama",
			"name": "DIORAMA ALDEA (BLENDER)",
			"pos": Vector3(-6.5, 0.0, 6.5),
			"dest": PATH_VILLAGE_DIORAMA_SCENE,
			"color": Color(0.95, 0.5, 0.3, 1.0)
		},
		{
			"id": "room_durazno",
			"name": "HABITACION DURAZNO",
			"pos": Vector3(3.5, 0.0, -8.5),
			"dest": PATH_ROOM_DURAZNO_SCENE,
			"color": Color(1.0, 0.65, 0.45, 1.0)
		},
		{
			"id": "poc_dungeon",
			"name": "MAZMORRA POC (PUZZLES)",
			"pos": Vector3(-3.5, 0.0, -8.5),
			"dest": PATH_POC_DUNGEON_SCENE,
			"color": Color(0.45, 0.85, 0.95, 1.0)
		}
	]

	for p_def in portal_defs:
		var p_id: String = str(p_def["id"])
		var p_root := _world.get_node_or_null("Portal_%s" % p_id) as Node3D
		if p_root == null:
			continue

		var frame_mesh := p_root.get_node_or_null("ArchMesh") as MeshInstance3D
		if frame_mesh != null:
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = Color(p_def["color"])
			fmat.emission_enabled = true
			fmat.emission = Color(p_def["color"])
			fmat.emission_energy_multiplier = 0.8
			frame_mesh.material_override = fmat

		var dest_scene: String = str(p_def["dest"])
		var dest_name: String = str(p_def["name"])
		var p_area := p_root.get_node_or_null("TriggerArea") as Area3D
		if p_area != null:
			p_area.body_entered.connect(func(body: Node3D) -> void:
				_on_portal_entered(dest_scene, dest_name, body)
			)
			p_area.body_exited.connect(func(body: Node3D) -> void:
				_on_portal_exited(body)
			)

		_portals.append({
			"id": p_id,
			"root": p_root,
			"dest": dest_scene,
			"name": dest_name
		})


func _setup_player() -> void:
	if _world == null:
		return

	if player_node != null:
		_player = player_node
	else:
		_player = _world.get_node_or_null("PlayerCharacter") as GodotPlayerController
		if _player == null:
			_player = _world.get_node_or_null("Player") as GodotPlayerController
		if _player == null:
			_player = find_child("PlayerCharacter", true, false) as GodotPlayerController
		if _player == null:
			_player = find_child("Player", true, false) as GodotPlayerController

	if _player == null:
		_player = GodotPlayerController.new()
		_player.name = "PlayerCharacter"
		_player.position = Vector3(0.0, 0.05, 3.0)
		_world.add_child(_player)

	_player.setup(null, 1.4, 0.35)
	_player.set_combat_enabled(false)
	_player.enable_auto_physics_step(true)

	var active_model := PlayerSessionCore.get_active_model_path()
	if active_model != "":
		_player.switch_model(active_model)

	if _camera_adapter != null:
		_camera_adapter.setup(_player, _camera)
		_camera_adapter.snap_to_target(_player.position)


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HubHUD"

	var prompt_box := MarginContainer.new()
	prompt_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prompt_box.offset_top = 40.0
	prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH

	_hud_prompt_label = Label.new()
	_hud_prompt_label.name = "PromptLabel"
	_hud_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt_label.modulate = Color(1.0, 0.95, 0.4, 1.0)
	_hud_prompt_label.text = ""
	prompt_box.add_child(_hud_prompt_label)
	_hud_layer.add_child(prompt_box)

	# Footer adaptativo
	var footer_box := MarginContainer.new()
	footer_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer_box.offset_left = 20.0
	footer_box.offset_right = -20.0
	footer_box.offset_bottom = -16.0

	var f_panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.1, 0.82)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_top = 6.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 6.0
	f_panel.add_theme_stylebox_override("panel", style)

	_hud_footer_label = Label.new()
	_hud_footer_label.name = "FooterLabel"
	_hud_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_panel.add_child(_hud_footer_label)
	footer_box.add_child(f_panel)
	_hud_layer.add_child(footer_box)

	add_child(_hud_layer)

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(self, _player, _camera_adapter, null, null, _hud_layer, {
		"allow_party": true,
		"spawn_ally_in_scene": true,
		"allow_magic": false,
		"subviewport_container": _subviewport_container,
		"show_pixel_scale": true,
		"show_return_option": true,
		"return_label": "Salir al Selector",
		"return_scene_path": PATH_BOOT_SELECTOR,
		"show_debug_telemetry": true,
	})
	_bootstrap_gameplay.leader_changed.connect(func(_id: String, new_leader: GodotPlayerController) -> void:
		if new_leader != null:
			_player = new_leader
			_refresh_hud_text()
	)
	_bootstrap_gameplay.preferences_changed.connect(func() -> void:
		_refresh_hud_text()
	)
	_bootstrap_gameplay.pause_state_changed.connect(func(open_now: bool) -> void:
		if _party_orchestrator != null:
			_party_orchestrator.set_paused(open_now)
		elif _player != null:
			_player.enable_auto_physics_step(not open_now)
		_refresh_hud_text()
	)

	_start_menu_core = _bootstrap_gameplay.get_start_menu_core()
	_party_orchestrator = _bootstrap_gameplay.get_party_orchestrator()
	_screen_transition = _bootstrap_gameplay.get_screen_transition()
	if _dialogue_ui != null:
		_bootstrap_gameplay.register_dialogue_ui(_dialogue_ui)
	if _bootstrap_gameplay.get_pause_host() != null:
		_start_menu_backdrop = _bootstrap_gameplay.get_pause_host().get_start_menu_backdrop()
		_start_menu_panel = _bootstrap_gameplay.get_pause_host().get_start_menu_panel()
		_config_menu_adapter = _bootstrap_gameplay.get_pause_host().get_config_menu_adapter()
		_ff_pause_menu = _bootstrap_gameplay.get_pause_host().get_ff_pause_menu()

	_refresh_hud_text()


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_menu_adapter


func is_start_menu_open() -> bool:
	return _start_menu_core != null and _start_menu_core.is_open()


func set_start_menu_open(opened: bool) -> void:
	if _bootstrap_gameplay != null and _bootstrap_gameplay.get_pause_host() != null:
		_bootstrap_gameplay.get_pause_host().set_open(opened)
	elif _start_menu_core != null:
		_start_menu_core.set_open(opened)
	_refresh_hud_text()


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null or _start_menu_backdrop == null or _start_menu_panel == null:
		return
	var is_open: bool = _start_menu_core.is_open()
	var in_options: bool = is_open and _start_menu_core.get_current_screen() == StartMenuCore.Screen.OPTIONS
	_start_menu_backdrop.visible = in_options
	_start_menu_panel.visible = in_options

	if is_open and _config_menu_adapter != null:
		_config_menu_adapter.set_active_device_is_gamepad(_input_device.is_gamepad())
		_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())
		_config_menu_adapter.setup_options(_build_config_options_list())
		_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())

	if _ff_pause_menu != null:
		_ff_pause_menu.refresh()


func _build_config_options_list() -> Array[Dictionary]:
	var cam_name: String = FollowCameraConfig.get_preset_name(PlayerSessionCore.get_active_camera_preset())

	return [
		{
			"title": "Escala de Pixelado",
			"value": "%dx" % get_current_pixel_scale(),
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
			"title": "Salir al Selector",
			"value": "[ Regresar a Pantalla de Título ]",
			"is_action": true,
			"disabled": false
		}
	]


func _on_config_row_adjusted(idx: int, dir: int) -> void:
	match idx:
		0: # Pixelado
			set_pixel_scale_index(_current_scale_index + dir)
			_start_menu_core.set_last_action_message("Pixelado ajustado a: %dx" % get_current_pixel_scale())
		4: # Tipo de Cámara
			cycle_camera_preset(dir)
			_start_menu_core.set_last_action_message("Tipo de Cámara: %s" % FollowCameraConfig.get_preset_name(PlayerSessionCore.get_active_camera_preset()))
		5: # Movimiento del Stick
			_start_menu_core.set_free_360_movement(not _start_menu_core.is_free_360_movement_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_hub_player_preferences()
			_start_menu_core.set_last_action_message("Caminata: %s" % ("Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones"))
		6: # Giro del Personaje
			_start_menu_core.set_smooth_character_turn(not _start_menu_core.is_smooth_character_turn_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_hub_player_preferences()
			_start_menu_core.set_last_action_message("Giro: %s" % ("Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo"))
		7: # Animación Clásica DS
			_start_menu_core.set_stepped_15fps(not _start_menu_core.is_stepped_15fps_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_hub_player_preferences()
			_start_menu_core.set_last_action_message("Animación: %s" % ("15 FPS (DS)" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS (Fluido)"))
		9: # Datos Técnicos (FPS)
			_start_menu_core.set_show_debug_telemetry(not _start_menu_core.is_showing_debug_telemetry())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_start_menu_core.set_last_action_message("Datos técnicos: %s" % ("Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos"))
		10: # Salir al Selector
			travel_to_destination(PATH_BOOT_SELECTOR)


func _on_config_row_activated(idx: int) -> void:
	if idx == 10:
		travel_to_destination(PATH_BOOT_SELECTOR)
	else:
		_on_config_row_adjusted(idx, 1)


func _apply_hub_player_preferences() -> void:
	if _player == null or _start_menu_core == null:
		return
	if _player.get_visual_config() != null:
		_player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if _player.get_locomotion_config() != null:
		var loco_cfg := _player.get_locomotion_config()
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.camera_relative_axes = _start_menu_core.is_camera_relative_axes_enabled()
		loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player != null:
		if not _player.auto_physics_step:
			_player.step_physics(delta)

	if _camera_adapter != null:
		var p_pos: Vector3 = _player.global_position if _player != null and _player.is_inside_tree() else Vector3(0.0, 0.0, 3.0)
		_camera_adapter.step(delta, p_pos)

	if _crystal_mesh != null:
		_crystal_mesh.rotate_y(delta * 1.5)


func cycle_camera_preset(dir: int) -> void:
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.cycle_camera_preset(dir)
	_refresh_hud_text()


func _refresh_hud_text() -> void:
	if _hud_footer_label == null:
		return

	var is_gp: bool = _input_device.is_gamepad()
	var move_p: String = "Stick L: Mover | (A): Saltar" if is_gp else "WASD / Flechas: Mover | [Espacio]: Saltar"
	var cam_name: String = FollowCameraConfig.get_preset_name(PlayerSessionCore.get_active_camera_preset())
	var cam_p: String = "[D-Pad ◄/►] Cámara (%s)" % cam_name if is_gp else "[Z/C] Cámara (%s)" % cam_name
	var interact_p: String = "(B) / [E / Enter]: Interactuar"
	var menu_p: String = "[Start] Menú" if is_gp else "[ESC] Menú"

	var active_model_name: String = PlayerSessionCore.get_active_model_name()
	var scale_name: String = "%dx" % get_current_pixel_scale()

	_hud_footer_label.text = "PLAZA CENTRAL (HUB) | Avatar: [%s] | Escala: [%s] | %s | %s | %s | %s" % [
		active_model_name,
		scale_name,
		move_p,
		interact_p,
		cam_p,
		menu_p
	]


func _on_pedestal_entered(body: Node3D) -> void:
	if body == _player or body is CharacterBody3D:
		_is_near_pedestal = true
		if _hud_prompt_label != null:
			_hud_prompt_label.text = "★ PEDESTAL DE AVATAR ★\nPresiona [E / Enter / (B)] para cambiar personaje\n(Actual: %s)" % PlayerSessionCore.get_active_model_name()


func _on_pedestal_exited(body: Node3D) -> void:
	if body == _player or body is CharacterBody3D:
		_is_near_pedestal = false
		if _hud_prompt_label != null:
			_hud_prompt_label.text = ""


func _on_portal_entered(dest_scene: String, dest_name: String, body: Node3D) -> void:
	if body == _player or body is CharacterBody3D:
		_is_near_portal = true
		_active_portal_destination = dest_scene
		if _hud_prompt_label != null:
			_hud_prompt_label.text = "🌀 PORTAL HACIA: %s 🌀\nPresiona [E / Enter / (B)] para viajar" % dest_name


func _on_portal_exited(body: Node3D) -> void:
	if body == _player or body is CharacterBody3D:
		_is_near_portal = false
		_active_portal_destination = ""
		if _hud_prompt_label != null:
			_hud_prompt_label.text = ""


func interact_pedestal() -> void:
	var new_model_dict: Dictionary = PlayerSessionCore.cycle_model(1)
	var model_path: String = str(new_model_dict.get("path", ""))
	if _player != null and model_path != "":
		_player.switch_model(model_path)
	if _pedestal_label != null:
		_pedestal_label.text = "CRISTAL DE IDENTIDAD\n[Presiona E / Enter / (B) para cambiar personaje]\nActual: %s" % PlayerSessionCore.get_active_model_name()
	if _hud_prompt_label != null:
		_hud_prompt_label.text = "★ PEDESTAL DE AVATAR ★\nPresiona [E / Enter / (B)] para cambiar personaje\n(Actual: %s)" % PlayerSessionCore.get_active_model_name()
	_refresh_hud_text()


func travel_to_destination(dest_scene: String) -> void:
	if _is_transitioning:
		return
	if dest_scene != "" and ResourceLoader.exists(dest_scene):
		_is_transitioning = true
		if _screen_transition != null:
			_screen_transition.transition_to_scene(dest_scene, ScreenTransitionCore.Preset.DIAMOND_WIPE)
		else:
			get_tree().change_scene_to_file(dest_scene)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	_input_device.process_input_event(event)

	if _dialogue_ui != null and _dialogue_ui.handle_input(event):
		return

	if _bootstrap_gameplay != null and _bootstrap_gameplay.handle_unhandled_input(event, _input_device):
		return

	# Gameplay Teclado
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E, KEY_ENTER:
				_handle_interaction()
			KEY_1, KEY_2, KEY_3, KEY_4:
				var target_scale_idx: int = event.keycode - KEY_1
				set_pixel_scale_index(target_scale_idx)
				_refresh_hud_text()

	# Gameplay Gamepad
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B, JOY_BUTTON_X:
				_handle_interaction()


func _handle_interaction() -> void:
	if _is_transitioning:
		return
	if _is_near_pedestal:
		interact_pedestal()
	elif _is_near_portal and _active_portal_destination != "":
		travel_to_destination(_active_portal_destination)


func set_pixel_scale(factor: int) -> void:
	var idx: int = _pixel_scales.find(factor)
	if idx != -1:
		set_pixel_scale_index(idx)
	else:
		set_pixel_scale_index(1)


func set_pixel_scale_index(idx: int) -> void:
	_current_scale_index = clampi(idx, 0, _pixel_scales.size() - 1)
	var factor: int = _pixel_scales[_current_scale_index]
	PlayerSessionCore.set_active_pixel_scale(factor)
	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = factor


func get_current_pixel_scale() -> int:
	if _current_scale_index >= 0 and _current_scale_index < _pixel_scales.size():
		return _pixel_scales[_current_scale_index]
	return 2


func get_player() -> GodotPlayerController:
	return _player


func get_camera() -> Camera3D:
	return _camera


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func get_pedestal_area() -> Area3D:
	return _pedestal_area


func get_portals() -> Array[Dictionary]:
	return _portals


func clean_up() -> void:
	if _camera_adapter != null:
		_camera_adapter.queue_free()
