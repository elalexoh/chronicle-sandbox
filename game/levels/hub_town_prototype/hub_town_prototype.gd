@tool
class_name HubTownPrototype
extends Node3D
## 3D Prototyping Level 'HubTownPrototype' with Cyclops Level Builder (Spec 57 & Spec 70).
## Provides a modular 2x2 grid canvas for level design greyboxing with Cyclops,
## featuring the universal Clavat player controller and retro NDS isometric follow camera.

const PATH_HUB_SCENE: String = PlayerSessionCore.SCENE_HUB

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

var _bootstrap_gameplay: GodotLevelGameplayBootstrap
var _start_menu_core: StartMenuCore
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _ff_pause_menu: GodotFfPauseMenuAdapter
var _party_orchestrator: GodotPartyOrchestrator
var _dialogue_core: DialogueCore
var _dialogue_ui: GodotDialogueFloatingUI
var _inventory_core: InventoryCore
var _shop_core: ShopCore
var _blacksmith_core: BlacksmithCore
var _shop_blacksmith_ui: GodotShopBlacksmithUI
var _npcs: Array[GodotNpcInteractable] = []
var _magic_orchestrator: GodotMagicSystemOrchestrator


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_perf_monitor = PerformanceMonitorCore.new(GodotMetricsProviderAdapter.new())
	_input_device = InputDeviceCore.new()
	_camera_core = FollowCameraCore.new()

	_ensure_cyclops_2x2_grid()
	_setup_player()
	_setup_camera()
	_setup_magic_system()
	_setup_hud()
	_setup_hub_return_portal()


func _setup_magic_system() -> void:
	var p_in: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	_magic_orchestrator = GodotMagicSystemOrchestrator.new()
	_magic_orchestrator.name = "MagicSystemOrchestrator"
	add_child(_magic_orchestrator)
	_magic_orchestrator.setup(
		self,
		p_in,
		_camera,
		null,
		true,
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
		_player
	)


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
	block.collision_type = 0 as Collision.Type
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
		spawn_pos = _player_spawn.global_position if _player_spawn.is_inside_tree() else _player_spawn.position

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

	if _player.get_locomotion_core() == null:
		_player.setup()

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
	var hud_layer: CanvasLayer = get_node_or_null("DebugHud") as CanvasLayer
	if hud_layer == null:
		hud_layer = CanvasLayer.new()
		hud_layer.name = "DebugHud"
		add_child(hud_layer)

	_inventory_core = InventoryCore.new()
	_inventory_core.ensure_starter_consumables_for_testing()

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(self, _player, _camera_adapter, null, _inventory_core, hud_layer, {
		"allow_party": true,
		"spawn_ally_in_scene": false,
		"allow_magic": true,
		"magic_world_node": self,
		"show_pixel_scale": true,
		"show_return_option": true,
		"return_label": "Volver al Hub",
		"return_scene_path": PATH_HUB_SCENE,
		"show_debug_telemetry": true,
	})
	_bootstrap_gameplay.leader_changed.connect(func(_id: String, new_leader: GodotPlayerController) -> void:
		if new_leader != null:
			_player = new_leader
			_update_footer_label()
	)
	_bootstrap_gameplay.preferences_changed.connect(func() -> void:
		if _perf_label != null and _start_menu_core != null:
			_perf_label.visible = _start_menu_core.is_showing_debug_telemetry()
	)
	_bootstrap_gameplay.pause_state_changed.connect(func(_open: bool) -> void:
		_update_footer_label()
	)

	_start_menu_core = _bootstrap_gameplay.get_start_menu_core()
	_screen_transition = _bootstrap_gameplay.get_screen_transition()
	_party_orchestrator = _bootstrap_gameplay.get_party_orchestrator()
	_magic_orchestrator = _bootstrap_gameplay.get_magic_orchestrator()
	if _bootstrap_gameplay.get_pause_host() != null:
		_start_menu_backdrop = _bootstrap_gameplay.get_pause_host().get_start_menu_backdrop()
		_start_menu_panel = _bootstrap_gameplay.get_pause_host().get_start_menu_panel()
		_config_menu_adapter = _bootstrap_gameplay.get_pause_host().get_config_menu_adapter()
		_ff_pause_menu = _bootstrap_gameplay.get_pause_host().get_ff_pause_menu()

	_shop_core = ShopCore.new(_inventory_core)
	_blacksmith_core = BlacksmithCore.new(_inventory_core, PlayerSessionCore.get_party_roster())
	_shop_blacksmith_ui = GodotShopBlacksmithUI.new()
	add_child(_shop_blacksmith_ui)
	_shop_blacksmith_ui.setup(_shop_core, _blacksmith_core)
	_shop_blacksmith_ui.session_opened.connect(func(_mode: int) -> void:
		if _player != null:
			_player.combat_enabled = false
			_player.enable_auto_physics_step(false)
			_player.velocity = Vector3.ZERO
	)
	_shop_blacksmith_ui.session_closed.connect(func() -> void:
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)

	_dialogue_core = DialogueCore.new()
	_dialogue_core.set_context_flag("main_quest_accepted", false)
	_dialogue_ui = GodotDialogueFloatingUI.new()
	_dialogue_ui.setup(_dialogue_core, _camera_adapter.camera_node if _camera_adapter != null else null)
	_dialogue_ui.action_hook_triggered.connect(func(action_id: String, payload: Dictionary) -> void:
		if action_id == "accept_quest" and _dialogue_core != null:
			_dialogue_core.set_context_flag("main_quest_accepted", true)
		elif _shop_blacksmith_ui != null:
			_shop_blacksmith_ui.handle_dialogue_action(action_id, payload)
	)
	_dialogue_ui.dialogue_session_ended.connect(func() -> void:
		if _shop_blacksmith_ui != null and _shop_blacksmith_ui.is_open():
			return
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)
	var dlg_hud_layer: CanvasLayer = get_node_or_null("DebugHud") as CanvasLayer
	if dlg_hud_layer != null:
		dlg_hud_layer.add_child(_dialogue_ui)
	_setup_prototype_npcs()

	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.apply_player_preferences(_player)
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
	if opened:
		_start_menu_core.back_to_root()
	if _party_orchestrator != null:
		_party_orchestrator.set_paused(opened)
	elif _player != null:
		_player.enable_auto_physics_step(not opened)
		if opened:
			_player.velocity = Vector3.ZERO
	_refresh_start_menu_ui()
	_update_footer_label()


func _refresh_start_menu_ui() -> void:
	if _bootstrap_gameplay != null and _bootstrap_gameplay.get_pause_host() != null:
		_bootstrap_gameplay.get_pause_host().refresh()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player != null:
		if _magic_orchestrator != null:
			var menu_open: bool = _start_menu_core != null and _start_menu_core.is_open()
			_magic_orchestrator.step_for_player(_player, delta, null, null, [], menu_open)
		if _camera_adapter != null:
			var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
			_camera_adapter.step(delta, p_pos)

	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.25:
		_hud_accum_sec = 0.0
		_update_perf_label()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if _input_device != null and _input_device.process_input_event(event):
		_update_footer_label()

	if _shop_blacksmith_ui != null and _shop_blacksmith_ui.handle_input(event):
		return

	if _dialogue_ui != null and _dialogue_ui.handle_input(event):
		return

	if _bootstrap_gameplay != null and _bootstrap_gameplay.handle_unhandled_input(event, _input_device):
		return

	# Gameplay Teclado
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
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
			JOY_BUTTON_B, JOY_BUTTON_X:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					_return_to_hub()
			JOY_BUTTON_DPAD_RIGHT:
				cycle_camera_preset(1)
			JOY_BUTTON_DPAD_LEFT:
				cycle_camera_preset(-1)


var _current_camera_preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT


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


func get_dialogue_core() -> DialogueCore:
	return _dialogue_core


func get_prototype_npcs() -> Array[GodotNpcInteractable]:
	return _npcs


func _setup_prototype_npcs() -> void:
	var elder := GodotNpcInteractable.new()
	elder.name = "NpcElder"
	elder.npc_id = "elder"
	elder.npc_name = "ANCIANO ALDEANO"
	elder.position = Vector3(-4.0, 0.0, 2.0)
	elder.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "ANCIANO ALDEANO",
			"text": "Las ruinas cristalinas rugen desde que llegó el Wyvern.",
			"choices": [
				{"label": "¿Qué ocurre en las ruinas?", "next_id": "lore"},
				{
					"label": "Aceptar Misión: El Wyvern",
					"next_id": "accepted",
					"action_id": "accept_quest",
					"action_payload": {"quest_id": "main_wyvern"},
					"condition": {"flag": "main_quest_accepted", "equals": false},
				},
				{
					"label": "Misión en curso (Seguir)",
					"next_id": "in_progress",
					"condition": {"flag": "main_quest_accepted", "equals": true},
				},
				{"label": "Ahora no", "next_id": ""},
			],
		},
		{
			"id": "lore",
			"speaker": "ANCIANO ALDEANO",
			"text": "Solo un aventurero con magia y acero podrá cruzar los sellos.",
			"next_id": "greet",
			"choices": [],
		},
		{
			"id": "accepted",
			"speaker": "ANCIANO ALDEANO",
			"text": "¡Gracias! Dirígete a la mazmorra y derrota al Wyvern.",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "in_progress",
			"speaker": "ANCIANO ALDEANO",
			"text": "Recuerda visitar al Mercader y al Herrero antes de partir.",
			"next_id": "",
			"choices": [],
		},
	], "greet")
	_register_prototype_npc(elder)

	var merchant := GodotNpcInteractable.new()
	merchant.name = "NpcMerchant"
	merchant.npc_id = "merchant"
	merchant.npc_name = "MERCADER"
	merchant.label_color = Color(0.55, 0.95, 0.65, 1.0)
	merchant.position = Vector3(4.0, 0.0, 2.0)
	merchant.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "MERCADER",
			"text": "¡Pociones y suministros frescos! ¿Qué necesitas?",
			"choices": [
				{"label": "Abrir Tienda", "next_id": "bye", "action_id": "open_shop", "action_payload": {"shop_id": "village_shop"}},
				{"label": "Solo estoy mirando", "next_id": ""},
			],
		},
		{
			"id": "bye",
			"speaker": "MERCADER",
			"text": "¡Vuelve cuando necesites más provisiones!",
			"next_id": "",
			"choices": [],
		},
	], "greet")
	_register_prototype_npc(merchant)

	var blacksmith := GodotNpcInteractable.new()
	blacksmith.name = "NpcBlacksmith"
	blacksmith.npc_id = "blacksmith"
	blacksmith.npc_name = "HERRERO"
	blacksmith.label_color = Color(1.0, 0.65, 0.40, 1.0)
	blacksmith.position = Vector3(0.0, 0.0, -3.5)
	blacksmith.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "HERRERO",
			"text": "¿Traes materiales para mejorar tu espada o escudo?",
			"choices": [
				{"label": "Forjar / Mejorar Equipo", "next_id": "bye", "action_id": "open_forge", "action_payload": {"forge_id": "village_forge"}},
				{"label": "Salir", "next_id": ""},
			],
		},
		{
			"id": "bye",
			"speaker": "HERRERO",
			"text": "¡Que tu acero no se quiebre!",
			"next_id": "",
			"choices": [],
		},
	], "greet")
	_register_prototype_npc(blacksmith)


func _register_prototype_npc(npc: GodotNpcInteractable) -> void:
	add_child(npc)
	_npcs.append(npc)
	npc.interaction_started.connect(func(target_npc: GodotNpcInteractable) -> void:
		if _player != null:
			_player.combat_enabled = false
			_player.enable_auto_physics_step(false)
			_player.velocity = Vector3.ZERO
		if _dialogue_ui != null:
			_dialogue_ui.start_npc_dialogue(target_npc)
	)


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
