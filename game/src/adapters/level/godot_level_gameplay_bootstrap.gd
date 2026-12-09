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
signal colorimetry_preset_changed(preset_data: Dictionary)
signal debug_mode_changed(enabled: bool)

const PIXEL_SCALES: Array[int] = [1, 2, 3, 4, 6, 8]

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
var _allow_sun_control: bool = false
var _allow_colorimetry_shortcuts: bool = false
var _sun_colorimetry_core: SunAndColorimetryControllerCore
var _sun_light: DirectionalLight3D
var _world_environment: WorldEnvironment
var _subviewport_container: SubViewportContainer
var _ui_block_sources: Dictionary = {}
var _debug_mode_enabled: bool = false
var _debug_hud_badge: Label = null
var _debug_col_meshes: Array[MeshInstance3D] = []
var _debug_col_mat: StandardMaterial3D = null
var _audio_adapter: GodotAudioAdapter = null
var _audio_director: AudioDirectorCore = null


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
	_allow_sun_control = bool(cfg.get("allow_sun_control", false))
	_allow_colorimetry_shortcuts = bool(cfg.get("allow_colorimetry_shortcuts", false))
	if _allow_sun_control or _allow_colorimetry_shortcuts:
		_sun_colorimetry_core = SunAndColorimetryControllerCore.new(int(cfg.get("initial_colorimetry_preset", 0)))
		_sun_light = cfg.get("sun_light_node", null) as DirectionalLight3D
		if _sun_light == null and _owner_level != null:
			_sun_light = _owner_level.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
		_world_environment = cfg.get("world_environment_node", null) as WorldEnvironment
		if _world_environment == null and _owner_level != null:
			_world_environment = _owner_level.find_child("WorldEnvironment", true, false) as WorldEnvironment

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
	if host_cfg.get("subviewport_container", null) == null and _owner_level != null:
		var auto_svc: Node = _owner_level.find_child("SubViewportContainer", true, false)
		if auto_svc is SubViewportContainer:
			host_cfg["subviewport_container"] = auto_svc
	_subviewport_container = host_cfg.get("subviewport_container", null) as SubViewportContainer
	if not PlayerSessionCore.is_demo_mode() and _allow_colorimetry_shortcuts and _sun_colorimetry_core != null:
		host_cfg["has_colorimetry"] = true
		host_cfg["colorimetry_value"] = str(_sun_colorimetry_core.get_active_preset().get("name", "Día"))
		if not host_cfg.has("on_environment_adjusted"):
			host_cfg["on_environment_adjusted"] = func(opt_id: String, step_dir: int, m_cfg: Dictionary) -> void:
				if opt_id == "colorimetry":
					var p_data: Dictionary = cycle_colorimetry_preset(step_dir)
					m_cfg["colorimetry_value"] = str(p_data.get("name", _sun_colorimetry_core.get_active_preset().get("name", "Día")))
	_pause_host = GodotPauseMenuHost.new()
	_pause_host.name = "PauseMenuHost"
	add_child(_pause_host)
	_pause_host.setup(hud_layer, _start_menu_core, _inventory_core, cam_core, host_cfg)
	if hud_layer != null:
		_debug_hud_badge = Label.new()
		_debug_hud_badge.name = "DebugModeBadge"
		_debug_hud_badge.text = "DEBUG ON [Tab / Select]"
		_debug_hud_badge.position = Vector2(16, 12)
		_debug_hud_badge.add_theme_color_override("font_color", Color(0.4, 1.0, 0.65, 1.0))
		_debug_hud_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_debug_hud_badge.add_theme_constant_override("outline_size", 3)
		_debug_hud_badge.visible = false
		hud_layer.add_child(_debug_hud_badge)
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

	_audio_adapter = GodotAudioAdapter.new()
	_audio_adapter.name = "AudioAdapter"
	add_child(_audio_adapter)
	_audio_director = AudioDirectorCore.new(_audio_adapter.get_port())
	sync_audio_volumes()

	apply_player_preferences(_player)
	set_debug_mode(false)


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
	if _camera_adapter != null and _camera_adapter.preset != _start_menu_core.get_camera_preset():
		_camera_adapter.apply_preset(_start_menu_core.get_camera_preset(), false)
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
	sync_audio_volumes()


func sync_audio_volumes() -> void:
	if _audio_director == null:
		return
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_MASTER, PlayerSessionCore.get_master_volume_pct())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_SFX, PlayerSessionCore.get_sfx_volume_pct())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_BGM, PlayerSessionCore.get_bgm_volume_pct())


func play_sfx(sfx_id: String) -> bool:
	if _audio_director == null:
		return false
	return _audio_director.play_sfx(sfx_id)


func play_bgm(bgm_id: String) -> bool:
	if _audio_director == null:
		return false
	return _audio_director.play_bgm(bgm_id)


func stop_bgm() -> void:
	if _audio_director != null:
		_audio_director.stop_bgm()


func fade_out_bgm(duration_sec: float = 1.5) -> void:
	if _audio_director != null:
		_audio_director.fade_out_bgm(duration_sec)


func get_audio_director() -> AudioDirectorCore:
	return _audio_director


func step_frame(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _audio_director != null:
		_audio_director.step(delta)
	if _magic_orchestrator != null:
		_magic_orchestrator.tick_visuals(delta)
	if _party_orchestrator != null:
		_party_orchestrator.step_party(delta)
	if _allow_camera_shortcuts and _camera_adapter != null and not is_ui_blocked():
		var yaw_dir: float = 0.0
		var pitch_dir: float = 0.0
		if Input.is_key_pressed(KEY_RIGHT):
			yaw_dir += 1.0
		if Input.is_key_pressed(KEY_LEFT):
			yaw_dir -= 1.0
		if Input.is_key_pressed(KEY_UP):
			pitch_dir += 1.0
		if Input.is_key_pressed(KEY_DOWN):
			pitch_dir -= 1.0
		if yaw_dir != 0.0 or pitch_dir != 0.0:
			step_camera_orbit_input(yaw_dir, pitch_dir, delta)

	if _allow_sun_control and _sun_colorimetry_core != null and not is_ui_blocked():
		var rx: float = 0.0
		var ry: float = 0.0
		if not Input.get_connected_joypads().is_empty():
			rx = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
			ry = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if Input.is_key_pressed(KEY_BRACKETRIGHT):
			rx = 1.0
		elif Input.is_key_pressed(KEY_BRACKETLEFT):
			rx = -1.0
		if Input.is_key_pressed(KEY_EQUAL):
			ry = 1.0
		elif Input.is_key_pressed(KEY_MINUS):
			ry = -1.0
		if _sun_colorimetry_core.step_right_stick(rx, ry, delta) and _sun_light != null:
			_sun_light.rotation_degrees = _sun_colorimetry_core.get_sun_rotation_degrees()


func step_camera_orbit_input(yaw_dir: float, pitch_dir: float, delta: float) -> void:
	if _camera_adapter == null or delta <= 0.0:
		return
	var cam_core: FollowCameraCore = _camera_adapter.get_camera_core()
	if cam_core != null:
		cam_core.orbit_continuous(yaw_dir * 75.0 * delta, pitch_dir * 45.0 * delta)


func handle_unhandled_input(event: InputEvent, input_device: InputDeviceCore = null) -> bool:
	if Engine.is_editor_hint():
		return false
	var shared_device: InputDeviceCore = InputDeviceCore.get_shared()
	shared_device.process_input_event(event)
	if input_device != null and input_device != shared_device:
		input_device.process_input_event(event)

	var demo_mode: bool = PlayerSessionCore.is_demo_mode()

	if event is InputEventKey and event.pressed and not event.echo:
		if not demo_mode and event.keycode == KEY_F1:
			transition_to(PlayerSessionCore.SCENE_BOOT_SELECTOR)
			return true
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			toggle_pause_menu()
			return true
		if not demo_mode and event.keycode == KEY_TAB:
			toggle_debug_mode()
			return not _owner_handles_debug_hud_toggle()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			toggle_pause_menu()
			return true
		if not demo_mode and event.button_index == JOY_BUTTON_BACK:
			toggle_debug_mode()
			return not _owner_handles_debug_hud_toggle()

	if _pause_host != null and _pause_host.is_open():
		if _pause_host.handle_input(event):
			return true
		return false

	if is_ui_blocked():
		return false

	if _player != null:
		var p_input: PlayerInputPort = _player.get_input_adapter()
		if p_input != null and p_input.has_method("notify_mouse_wheel_event"):
			if p_input.call("notify_mouse_wheel_event", event):
				return true

	if not demo_mode and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			set_pixel_scale_index(event.keycode - KEY_1)
			return true

	if _allow_camera_shortcuts and _camera_adapter != null:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_X:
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

	if not PlayerSessionCore.is_demo_mode() and _allow_colorimetry_shortcuts and _sun_colorimetry_core != null:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_PAGEUP:
				cycle_colorimetry_preset(1)
				return true
			if event.keycode == KEY_PAGEDOWN:
				cycle_colorimetry_preset(-1)
				return true
			if event.keycode == KEY_7:
				apply_colorimetry_preset(0)
				return true
			if event.keycode == KEY_8:
				apply_colorimetry_preset(1)
				return true
			if event.keycode == KEY_9:
				apply_colorimetry_preset(2)
				return true
			if event.keycode == KEY_0:
				apply_colorimetry_preset(3)
				return true
			if event.keycode == KEY_G:
				cycle_colorimetry_preset(1)
				return true
		elif event is InputEventJoypadButton and event.pressed:
			if event.button_index == JOY_BUTTON_DPAD_UP:
				cycle_colorimetry_preset(1)
				return true
			if event.button_index == JOY_BUTTON_DPAD_DOWN:
				cycle_colorimetry_preset(-1)
				return true

	return false


func is_debug_mode_enabled() -> bool:
	return _debug_mode_enabled


func _owner_handles_debug_hud_toggle() -> bool:
	return _owner_level != null and (_owner_level.has_method("toggle_hud_visibility") or "_hud_label" in _owner_level)


func toggle_debug_mode() -> void:
	if PlayerSessionCore.is_demo_mode():
		set_debug_mode(false)
		return
	set_debug_mode(not _debug_mode_enabled)


func set_debug_mode(enabled: bool) -> void:
	if PlayerSessionCore.is_demo_mode():
		enabled = false
	_debug_mode_enabled = enabled
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.debug_collisions_hint = enabled
	if _player != null:
		if "show_debug_status" in _player:
			_player.set("show_debug_status", enabled)
		if "show_debug_hitbox" in _player:
			_player.set("show_debug_hitbox", enabled)
		if _player.get_visual_adapter() != null:
			_player.get_visual_adapter().set_show_debug_hitbox(enabled)
	if _start_menu_core != null:
		_start_menu_core.set_show_debug_hitbox(enabled)
	if _debug_hud_badge != null:
		_debug_hud_badge.visible = enabled
	_sync_debug_collision_meshes(enabled)
	debug_mode_changed.emit(enabled)


func _sync_debug_collision_meshes(enabled: bool) -> void:
	if enabled and _owner_level != null:
		if _debug_col_mat == null:
			_debug_col_mat = StandardMaterial3D.new()
			_debug_col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_debug_col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_debug_col_mat.albedo_color = Color(0.1, 0.85, 1.0, 0.35)
			_debug_col_mat.no_depth_test = false
		var stack: Array[Node] = [_owner_level]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is CollisionShape3D:
				var col: CollisionShape3D = cur as CollisionShape3D
				var existing: MeshInstance3D = col.get_node_or_null("_DebugColMesh") as MeshInstance3D
				if existing == null and col.shape != null:
					var dbg_mesh: ArrayMesh = col.shape.get_debug_mesh()
					if dbg_mesh != null:
						existing = MeshInstance3D.new()
						existing.name = "_DebugColMesh"
						existing.mesh = dbg_mesh
						existing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						existing.material_override = _debug_col_mat
						col.add_child(existing)
						_debug_col_meshes.append(existing)
			for ch: Node in cur.get_children():
				stack.push_back(ch)
	for mi: MeshInstance3D in _debug_col_meshes:
		if is_instance_valid(mi):
			mi.visible = enabled


func set_pixel_scale_index(idx: int) -> void:
	var clamped: int = clampi(idx, 0, PIXEL_SCALES.size() - 1)
	var factor: int = PIXEL_SCALES[clamped]
	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = factor
	if _owner_level != null:
		if _owner_level.has_method("set_pixel_scale"):
			_owner_level.set_pixel_scale(factor)
		elif _owner_level.has_method("apply_pixel_scale"):
			_owner_level.apply_pixel_scale(factor)
		if "pixel_scale" in _owner_level:
			_owner_level.set("pixel_scale", factor)
	PlayerSessionCore.set_active_pixel_scale(factor)
	if _pause_host != null:
		_pause_host.refresh()
	preferences_changed.emit()


func cycle_colorimetry_preset(step_dir: int = 1) -> Dictionary:
	if _sun_colorimetry_core == null:
		return {}
	var preset: Dictionary = _sun_colorimetry_core.cycle_preset(step_dir)
	_apply_colorimetry_preset_to_scene(preset)
	return preset


func apply_colorimetry_preset(index: int) -> Dictionary:
	if _sun_colorimetry_core == null:
		return {}
	var preset: Dictionary = _sun_colorimetry_core.apply_preset(index)
	_apply_colorimetry_preset_to_scene(preset)
	return preset


func get_sun_colorimetry_core() -> SunAndColorimetryControllerCore:
	return _sun_colorimetry_core


func _apply_colorimetry_preset_to_scene(preset: Dictionary) -> void:
	if preset.is_empty():
		return
	if _sun_light != null:
		_sun_light.light_color = preset.get("sun_color", _sun_light.light_color)
		_sun_light.light_energy = float(preset.get("sun_energy", _sun_light.light_energy))
		if _sun_colorimetry_core != null and not _sun_colorimetry_core.has_manual_sun_override():
			_sun_light.rotation_degrees = _sun_colorimetry_core.get_sun_rotation_degrees()
	if _world_environment != null and _world_environment.environment != null:
		var env: Environment = _world_environment.environment
		env.ambient_light_color = preset.get("ambient_color", env.ambient_light_color)
		env.ambient_light_energy = float(preset.get("ambient_energy", env.ambient_light_energy))
		env.fog_light_color = preset.get("fog_color", env.fog_light_color)
		env.fog_density = float(preset.get("fog_density", env.fog_density))
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = preset.get("sky_zenith_color", sky_mat.sky_top_color)
			sky_mat.sky_horizon_color = preset.get("sky_horizon_color", sky_mat.sky_horizon_color)
			sky_mat.ground_bottom_color = preset.get("sky_ground_color", sky_mat.ground_bottom_color)
			sky_mat.ground_horizon_color = preset.get("sky_horizon_color", sky_mat.ground_horizon_color)
	colorimetry_preset_changed.emit(preset)


func cycle_camera_preset(step_dir: int = 1) -> void:
	if _start_menu_core == null:
		return
	var preset := _start_menu_core.cycle_camera_preset(step_dir)
	PlayerSessionCore.set_active_camera_preset(int(preset))
	if _camera_adapter != null:
		_camera_adapter.apply_preset(preset, false)
	if _pause_host != null:
		_pause_host.refresh()
	apply_player_preferences(_player)
	set_debug_mode(false)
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
