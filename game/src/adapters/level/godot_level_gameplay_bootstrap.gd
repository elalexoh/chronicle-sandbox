class_name GodotLevelGameplayBootstrap
extends Node
## Orquestador universal Scene-Agnostic para niveles jugables.
## Centraliza Menú START/Config (GodotPauseMenuHost), PartyRosterCore + GodotPartyOrchestrator,
## GodotMagicSystemOrchestrator (con rebind automático al cambiar líder), GodotScreenTransitionAdapter
## y el manejo unificado de _unhandled_input().

signal leader_changed(new_id: String, new_leader: GodotPlayerController)
signal preferences_changed()
signal return_requested()
signal pause_state_changed(is_open: bool)

var _owner_level: Node
var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _combat_arena: GodotCombatArenaAdapter
var _inventory_core: InventoryCore
var _start_menu_core: StartMenuCore
var _pause_host: GodotPauseMenuHost
var _party_orchestrator: GodotPartyOrchestrator
var _magic_orchestrator: GodotMagicSystemOrchestrator
var _push_box_orchestrator: GodotPushBoxOrchestrator
var _screen_transition: GodotScreenTransitionAdapter
var _return_scene_path: String = PlayerSessionCore.SCENE_HUB
var _allow_camera_shortcuts: bool = true
var _ui_block_sources: Dictionary = {}


func setup(
	owner_level: Node,
	player: GodotPlayerController,
	camera_adapter: GodotFollowCameraAdapter,
	combat_arena: GodotCombatArenaAdapter,
	inventory_core: InventoryCore,
	hud_layer: CanvasLayer,
	cfg: Dictionary = {}
) -> void:
	_owner_level = owner_level
	_player = player
	_camera_adapter = camera_adapter
	_combat_arena = combat_arena
	_inventory_core = inventory_core
	_return_scene_path = str(cfg.get("return_scene_path", PlayerSessionCore.SCENE_HUB))
	_allow_camera_shortcuts = bool(cfg.get("allow_camera_shortcuts", true))

	var roster: PartyRosterCore = PlayerSessionCore.get_party_roster()
	var active_stats: ClavatStatsCore = roster.get_active_stats()
	if _player != null:
		active_stats.set_visual_port(_player.get_visual_adapter())

	var player_input: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	var cam_core: FollowCameraCore = _camera_adapter.get_camera_core() if _camera_adapter != null else null
	_start_menu_core = StartMenuCore.new(player_input, active_stats, _inventory_core, cam_core)
	_start_menu_core.set_party_roster(roster)
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)

	var host_cfg: Dictionary = cfg.duplicate()
	host_cfg["viewport_owner"] = _owner_level if _owner_level != null else self
	_pause_host = GodotPauseMenuHost.new()
	_pause_host.name = "PauseMenuHost"
	add_child(_pause_host)
	_pause_host.setup(hud_layer, _start_menu_core, _inventory_core, cam_core, host_cfg)
	_pause_host.preferences_changed.connect(func() -> void:
		apply_player_preferences(_player)
		preferences_changed.emit()
	)
	_pause_host.return_requested.connect(func() -> void:
		return_requested.emit()
		if not _return_scene_path.is_empty():
			transition_to(_return_scene_path)
	)
	_pause_host.pause_state_changed.connect(func(open_now: bool) -> void:
		if open_now:
			acquire_ui_block(&"pause_menu")
		else:
			release_ui_block(&"pause_menu")
		pause_state_changed.emit(open_now)
	)

	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)

	if bool(cfg.get("allow_magic", false)):
		_magic_orchestrator = GodotMagicSystemOrchestrator.new()
		_magic_orchestrator.name = "MagicSystemOrchestrator"
		add_child(_magic_orchestrator)
		var magic_world: Node3D = cfg.get("magic_world_node", _owner_level as Node3D) as Node3D
		var magic_style: int = int(cfg.get("magic_visual_style", GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA))
		var cam_3d: Camera3D = _camera_adapter.camera_node if _camera_adapter != null else null
		_magic_orchestrator.setup(
			magic_world,
			player_input,
			cam_3d,
			_combat_arena,
			true,
			magic_style,
			_player
		)

	if bool(cfg.get("allow_party", true)) and _player != null:
		_party_orchestrator = GodotPartyOrchestrator.new()
		_party_orchestrator.name = "PartyOrchestrator"
		_party_orchestrator.spawn_ally_in_scene = bool(cfg.get("spawn_ally_in_scene", true))
		add_child(_party_orchestrator)
		_party_orchestrator.setup(
			_player,
			_player.get_parent() if _player.get_parent() != null else _owner_level,
			_camera_adapter,
			_combat_arena,
			roster
		)
		_party_orchestrator.leader_changed.connect(_on_party_leader_changed)
		_player.set_has_active_party(_party_orchestrator.is_ally_enabled())

	_push_box_orchestrator = GodotPushBoxOrchestrator.new()
	_push_box_orchestrator.name = "PushBoxOrchestrator"
	add_child(_push_box_orchestrator)
	var box_arena_cfg: ArenaLayoutConfig = cfg.get("arena_config", null) as ArenaLayoutConfig
	_push_box_orchestrator.setup(_owner_level, _player, box_arena_cfg, _magic_orchestrator)

	apply_player_preferences(_player)


func _on_party_leader_changed(new_id: String, new_leader: GodotPlayerController) -> void:
	if new_leader != null:
		_player = new_leader
		if _magic_orchestrator != null:
			_magic_orchestrator.rebind_active_player(new_leader)
		if _push_box_orchestrator != null:
			_push_box_orchestrator.rebind_active_player(new_leader)
		apply_player_preferences(new_leader)
		if is_ui_blocked():
			new_leader.cancel_active_actions_for_ui_pause()
			new_leader.enable_auto_physics_step(false)
			var input_adapter: GodotPlayerInputAdapter = new_leader.get_input_adapter()
			if input_adapter != null:
				for source_id: StringName in _ui_block_sources:
					input_adapter.acquire_input_block(source_id)
	leader_changed.emit(new_id, new_leader)


func acquire_ui_block(source_id: StringName = &"default") -> void:
	var was_blocked: bool = is_ui_blocked()
	_ui_block_sources[source_id] = true
	if _player != null and _player.get_input_adapter() != null:
		_player.get_input_adapter().acquire_input_block(source_id)
	if not was_blocked:
		if _player != null:
			_player.cancel_active_actions_for_ui_pause()
			_player.enable_auto_physics_step(false)
		if _party_orchestrator != null:
			_party_orchestrator.set_paused(true)
		if _magic_orchestrator != null:
			_magic_orchestrator.set_input_paused(true)


func release_ui_block(source_id: StringName = &"default") -> void:
	if not _ui_block_sources.has(source_id):
		return
	_ui_block_sources.erase(source_id)
	if _player != null and _player.get_input_adapter() != null:
		_player.get_input_adapter().release_input_block(source_id)
	if not is_ui_blocked():
		if _player != null:
			_player.enable_auto_physics_step(true)
		if _party_orchestrator != null:
			_party_orchestrator.set_paused(false)
		if _magic_orchestrator != null:
			_magic_orchestrator.set_input_paused(false)


func is_ui_blocked() -> bool:
	return not _ui_block_sources.is_empty()


func register_dialogue_ui(dialogue_ui: GodotDialogueFloatingUI) -> void:
	if dialogue_ui == null:
		return
	var on_started: Callable = func() -> void: acquire_ui_block(&"dialogue")
	var on_ended: Callable = func() -> void: release_ui_block(&"dialogue")
	if not dialogue_ui.dialogue_session_started.is_connected(on_started):
		dialogue_ui.dialogue_session_started.connect(on_started)
	if not dialogue_ui.dialogue_session_ended.is_connected(on_ended):
		dialogue_ui.dialogue_session_ended.connect(on_ended)


func register_shop_ui(shop_ui: GodotShopBlacksmithUI) -> void:
	if shop_ui == null:
		return
	var on_opened: Callable = func(_mode: int) -> void: acquire_ui_block(&"shop_blacksmith")
	var on_closed: Callable = func() -> void: release_ui_block(&"shop_blacksmith")
	if not shop_ui.session_opened.is_connected(on_opened):
		shop_ui.session_opened.connect(on_opened)
	if not shop_ui.session_closed.is_connected(on_closed):
		shop_ui.session_closed.connect(on_closed)


func register_quest_journal_hud(journal_hud: GodotQuestJournalHud) -> void:
	if journal_hud == null:
		return
	var on_toggled: Callable = func(is_open: bool) -> void:
		if is_open:
			acquire_ui_block(&"quest_journal")
		else:
			release_ui_block(&"quest_journal")
	if not journal_hud.journal_toggled.is_connected(on_toggled):
		journal_hud.journal_toggled.connect(on_toggled)


func get_push_box_orchestrator() -> GodotPushBoxOrchestrator:
	return _push_box_orchestrator


func reset_push_boxes() -> void:
	if _push_box_orchestrator != null:
		_push_box_orchestrator.reset_all_boxes()


func apply_player_preferences(target_player: GodotPlayerController) -> void:
	if target_player == null or _start_menu_core == null:
		return
	var loco_cfg: PlayerLocomotionConfig = target_player.get_locomotion_config()
	if loco_cfg != null:
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.camera_relative_axes = _start_menu_core.is_camera_relative_axes_enabled()
		if _camera_adapter != null and _camera_adapter.get_camera_core() != null:
			loco_cfg.camera_yaw_offset_rad = deg_to_rad(_camera_adapter.get_camera_core().get_yaw_deg())
	target_player.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()
	var vis_cfg: CharacterVisualConfig = target_player.get_visual_config()
	if vis_cfg != null:
		vis_cfg.animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if "show_debug_hitbox" in target_player:
		target_player.show_debug_hitbox = _start_menu_core.is_showing_debug_hitbox()
	if _party_orchestrator != null:
		_party_orchestrator.set_ally_enabled(_start_menu_core.is_ally_enabled())


func step_frame(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _magic_orchestrator != null:
		_magic_orchestrator.tick_visuals(delta)
	if _party_orchestrator != null:
		_party_orchestrator.step_party(delta)


func handle_unhandled_input(event: InputEvent, input_device: InputDeviceCore = null) -> bool:
	if Engine.is_editor_hint():
		return false
	if input_device != null:
		input_device.process_input_event(event)

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			transition_to(PlayerSessionCore.SCENE_BOOT_SELECTOR)
			return true
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			toggle_pause_menu()
			return true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			toggle_pause_menu()
			return true

	if _pause_host != null and _pause_host.is_open():
		if _pause_host.handle_input(event):
			return true
		return false

	if is_ui_blocked():
		return false

	if _allow_camera_shortcuts and _camera_adapter != null:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_C:
				cycle_camera_preset(1)
				return true
			if event.keycode == KEY_Z:
				cycle_camera_preset(-1)
				return true
		elif event is InputEventJoypadButton and event.pressed:
			if event.button_index == JOY_BUTTON_DPAD_RIGHT:
				cycle_camera_preset(1)
				return true
			if event.button_index == JOY_BUTTON_DPAD_LEFT:
				cycle_camera_preset(-1)
				return true

	return false


func cycle_camera_preset(step_dir: int = 1) -> void:
	if _start_menu_core == null:
		return
	var preset := _start_menu_core.cycle_camera_preset(step_dir)
	PlayerSessionCore.set_active_camera_preset(int(preset))
	if _pause_host != null:
		_pause_host.refresh()
	apply_player_preferences(_player)
	preferences_changed.emit()


func toggle_pause_menu() -> void:
	if _pause_host == null:
		return
	_pause_host.set_open(not _pause_host.is_open())


func is_pause_menu_open() -> bool:
	return _pause_host != null and _pause_host.is_open()


func transition_to(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	if _screen_transition != null and _screen_transition.is_inside_tree():
		_screen_transition.transition_to_scene(scene_path)
	elif is_inside_tree() and get_tree() != null:
		get_tree().change_scene_to_file(scene_path)


func get_active_player() -> GodotPlayerController:
	return _player


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_pause_host() -> GodotPauseMenuHost:
	return _pause_host


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _pause_host.get_config_menu_adapter() if _pause_host != null else null


func get_party_orchestrator() -> GodotPartyOrchestrator:
	return _party_orchestrator


func get_magic_orchestrator() -> GodotMagicSystemOrchestrator:
	return _magic_orchestrator


func get_screen_transition() -> GodotScreenTransitionAdapter:
	return _screen_transition
