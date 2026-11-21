@tool
class_name TutorialLevel
extends Node3D
## Controlador oficial del Nivel Mazmorra Tutorial (5 Stages Modulares).
## Orquesta progresión de salas, puertas Norte/Sur, combate, drops, puzzles y magia
## utilizando el adaptador universal de cámara GodotFollowCameraAdapter y la técnica
## de pixelado retro estandarizada con SubViewportContainer.

const PATH_TUTORIAL_DUNGEON: String = "res://levels/tutorial/tutorial_dungeon.tres"
const PATH_HUB_SCENE: String = "res://levels/hub/hub_level.tscn"
const PATH_BOOT_SELECTOR: String = "res://src/scenes/boot_selector.tscn"

@export_group("Player Character")
@export var player_node: GodotPlayerController

@onready var _subviewport_container: SubViewportContainer = get_node_or_null("SubViewportContainer")
@onready var _subviewport: SubViewport = get_node_or_null("SubViewportContainer/SubViewport")
@onready var _arena_root: Node3D = get_node_or_null("SubViewportContainer/SubViewport/ArenaGeometry") if get_node_or_null("SubViewportContainer/SubViewport/ArenaGeometry") != null else get_node_or_null("ArenaGeometry")
@onready var _camera: Camera3D = get_node_or_null("SubViewportContainer/SubViewport/Camera3D") if get_node_or_null("SubViewportContainer/SubViewport/Camera3D") != null else get_node_or_null("Camera3D")
@onready var _hud_layer: CanvasLayer = get_node_or_null("DebugHud")
@onready var _hud_label: Label = get_node_or_null("DebugHud/MarginContainer/DebugLabel")

var _player: GodotPlayerController
var _clock_adapter: GodotClockAdapter
var _bootstrap: GameBootstrap
var _arena_director: ArenaDirector
var _builder_adapter: GodotArenaBuilderAdapter
var _combat_arena_adapter: GodotCombatArenaAdapter
var _stage_map_reader: GodotStageMapReader
var _stage_loader: GodotStageLoader
var _combat_resolver: CombatResolverCore
var _lift_carry_core: LiftAndCarryCore
var _magic_caster_core: MagicCasterCore
var _magic_visual_adapter: GodotMagicVisualAdapter
var _chronicle_prop: GodotChronicleProp
var _loot_config: LootDropConfig
var _inventory_core: InventoryCore
var _loot_system: LootSystemCore
var _clavat_stats: ClavatStatsCore
var _start_menu_core: StartMenuCore
var _tutorial_director: TutorialStageDirectorCore
var _layout_config: ArenaLayoutConfig
var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _minimap_core: MinimapCore
var _hud_accum_sec: float = 0.0
var _perf_monitor := PerformanceMonitorCore.new()
var _input_device := InputDeviceCore.new()
var _screen_transition: GodotScreenTransitionAdapter
var _hub_return_portal: ReturnCrystalPortal
var _is_near_crystal_altar: bool = false
var _menu_stick_nav_y: bool = false
var _menu_stick_nav_x: bool = false

var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]
var _current_scale_index: int = 1 ## 2x por defecto

## Nodos UI del HUD Limpio de Ring of Fates y del Menú Modal START
var _rof_hud_label: Label
var _rof_vit_label: Label
var _rof_vit_bar: ColorRect
var _rof_ph_label: Label
var _rof_ph_bar: ColorRect
var _minimap_player_dot: ColorRect
var _minimap_north_portal_dot: ColorRect
var _minimap_south_portal_dot: ColorRect
var _minimap_diamond_pivot: Control
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter


func _ready() -> void:
	_clock_adapter = GodotClockAdapter.new()
	_bootstrap = GameBootstrap.new(_clock_adapter)

	_stage_map_reader = GodotStageMapReader.new()
	_stage_loader = GodotStageLoader.new(self)

	var stages: Array[StageDefinition] = []
	if ResourceLoader.exists(PATH_TUTORIAL_DUNGEON):
		var seq: Resource = load(PATH_TUTORIAL_DUNGEON)
		if seq != null:
			stages = _stage_map_reader.read_sequence(seq)

	if stages.is_empty():
		for i in range(5):
			stages.append(StageDefinitionBuilder.tutorial_stage(i))

	_tutorial_director = TutorialStageDirectorCore.new(stages, 0)
	var current_def: StageDefinition = _tutorial_director.get_current_definition()

	_layout_config = ArenaLayoutConfig.new()
	_layout_config.apply_stage_definition(current_def, _tutorial_director.is_north_gate_open())

	_setup_camera_and_adapter()

	if _arena_root == null:
		_arena_root = Node3D.new()
		_arena_root.name = "ArenaGeometry"
		if _subviewport != null:
			_subviewport.add_child(_arena_root)
		else:
			add_child(_arena_root)

	_builder_adapter = GodotArenaBuilderAdapter.new(_arena_root, _camera, _hud_label, _layout_config)
	_arena_director = ArenaDirector.new(_layout_config, _builder_adapter, _clock_adapter)
	_arena_director.build_arena()
	_stage_loader.load_decor(_stage_map_reader.take_decor(0))

	# Aplicar modelo de sesión global si está disponible
	var player: GodotPlayerController = player_node
	if player == null:
		player = _builder_adapter.get_player_controller()
	if player == null:
		player = get_node_or_null("SubViewportContainer/SubViewport/ArenaGeometry/PlayerCharacter") as GodotPlayerController
	if player == null:
		player = find_child("PlayerCharacter", true, false) as GodotPlayerController
	_player = player
	if player != null:
		var session_model := PlayerSessionCore.get_active_model_path()
		if session_model != "":
			player.switch_model(session_model)
		player.enable_auto_physics_step(true)
		if _camera_adapter != null:
			_camera_adapter.setup(player, _camera)

	_loot_config = LootDropConfig.new()
	_inventory_core = InventoryCore.new(_loot_config)
	_inventory_core.ensure_starter_consumables_for_testing()

	_combat_arena_adapter = GodotCombatArenaAdapter.new(_arena_root, null)
	_combat_arena_adapter.set_tutorial_stage_state(
		_tutorial_director.get_current_stage(),
		_tutorial_director.is_north_gate_open()
	)
	_combat_arena_adapter.setup_targets_from_config(_layout_config)
	_register_stage_wyvern_bosses()
	_loot_system = LootSystemCore.new(_loot_config, _combat_arena_adapter.get_loot_feedback_port())
	_combat_arena_adapter.set_loot_system(_loot_system)
	var shared_combat_cfg: MeleeCombatConfig = player.get_combat_config() if player != null else MeleeCombatConfig.new()
	_combat_resolver = CombatResolverCore.new(shared_combat_cfg, _combat_arena_adapter)

	var player_input: PlayerInputPort = null
	var visual_adapter: GodotCharacterVisualAdapter = null
	if player != null:
		player_input = player.get_input_adapter()
		visual_adapter = player.get_visual_adapter()

	_clavat_stats = ClavatStatsCore.new(visual_adapter)
	if player != null:
		player.bind_stats_core(_clavat_stats)
	_start_menu_core = StartMenuCore.new(player_input, _clavat_stats, _inventory_core, _camera_core)
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)

	_lift_carry_core = LiftAndCarryCore.new(
		LiftCarryConfig.new(),
		player_input,
		_combat_arena_adapter.get_interaction_feedback_port(),
		_combat_arena_adapter
	)
	_combat_arena_adapter.register_carryables_into(_lift_carry_core)

	_magic_caster_core = MagicCasterCore.new(
		MagicSpellConfig.new(),
		player_input,
		_combat_arena_adapter.get_magic_feedback_port(),
		_combat_arena_adapter
	)
	_magic_caster_core.set_altar(current_def.has_magic_altar, current_def.magic_altar_position)
	_combat_arena_adapter.set_magic_caster(_magic_caster_core)
	_magic_visual_adapter = GodotMagicVisualAdapter.new(_arena_root, _magic_caster_core)
	_magic_visual_adapter.set_visibility_mode(PlayerSessionCore.get_glyph_visibility_mode() as GodotMagicVisualAdapter.GlyphVisibilityMode)
	_combat_arena_adapter.set_magic_visual_adapter(_magic_visual_adapter)
	_magic_visual_adapter.spell_cast_occurred.connect(_on_magic_spell_cast)

	_build_rof_clean_hud_and_start_menu()

	_bootstrap.initialize()

	_apply_debug_preferences_from_menu()
	_refresh_rof_hud()
	_combat_arena_adapter.sync_visuals(0.0)

	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)

	_setup_hub_return_portal()

	set_pixel_scale(PlayerSessionCore.get_active_pixel_scale())


func _setup_camera_and_adapter() -> void:
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.current = true
		if _subviewport != null:
			_subviewport.add_child(_camera)
		else:
			add_child(_camera)

	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 32.0

	_camera_adapter = GodotFollowCameraAdapter.new()
	_camera_adapter.name = "FollowCameraAdapter"
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset()
	add_child(_camera_adapter)
	_camera_adapter.setup(null, _camera)
	_camera_core = _camera_adapter.get_camera_core()
	_minimap_core = MinimapCore.new(_layout_config.get_bounds_rect(), _camera_core.get_yaw_deg())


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
	else:
		var vp := get_viewport()
		if vp != null:
			vp.scaling_3d_scale = 1.0 / float(factor)


func _unhandled_input(event: InputEvent) -> void:
	_input_device.process_input_event(event)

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
				KEY_ENTER, KEY_KP_ENTER, KEY_J, KEY_SPACE:
					if _config_menu_adapter != null:
						_config_menu_adapter.activate_current_option()
					_refresh_start_menu_ui()
				KEY_ESCAPE, KEY_B:
					set_start_menu_open(false)
			return

		return

	# 2. Entrada Normal de Gameplay
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E, KEY_ENTER:
				_handle_interaction()
			KEY_ESCAPE, KEY_F1:
				set_start_menu_open(true)
			KEY_TAB:
				if _hud_label != null:
					_hud_label.visible = not _hud_label.visible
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
			KEY_EQUAL:
				set_pixel_scale_index(_current_scale_index + 1)
			KEY_C:
				cycle_camera_preset(1)
			KEY_Z:
				cycle_camera_preset(-1)

	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B, JOY_BUTTON_X:
				_handle_interaction()
			JOY_BUTTON_BACK:
				if _hud_label != null:
					_hud_label.visible = not _hud_label.visible
			JOY_BUTTON_START:
				set_start_menu_open(true)
			JOY_BUTTON_DPAD_RIGHT:
				cycle_camera_preset(1)
			JOY_BUTTON_DPAD_LEFT:
				cycle_camera_preset(-1)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _player == null:
		_player = player_node
		if _player == null and _builder_adapter != null:
			_player = _builder_adapter.get_player_controller()
		if _player == null:
			_player = find_child("PlayerCharacter", true, false) as GodotPlayerController

	var player: GodotPlayerController = _player
	if _start_menu_core != null and _start_menu_core.is_open():
		if player != null and player.auto_physics_step:
			player.enable_auto_physics_step(false)
		return

	if player != null and not player.auto_physics_step:
		player.enable_auto_physics_step(true)

	if (
		player != null
		and player.get_input_adapter() != null
	):
		var in_port := player.get_input_adapter()
		if in_port.is_camera_preset_next_just_pressed():
			cycle_camera_preset(1)
		elif in_port.is_camera_preset_prev_just_pressed():
			cycle_camera_preset(-1)

	if (
		_start_menu_core != null
		and _start_menu_core.is_camera_snap_enabled()
		and player != null
		and player.get_input_adapter() != null
		and _camera_core != null
	):
		var cam_snap: Vector2i = player.get_input_adapter().get_camera_snap_step_vector()
		if cam_snap != Vector2i.ZERO:
			if cam_snap.x != 0:
				_camera_core.snap_yaw_by_steps(cam_snap.x)
			if cam_snap.y != 0:
				_camera_core.snap_pitch_by_steps(cam_snap.y)
			_apply_debug_preferences_from_menu()
			if _camera != null:
				_camera_core.apply_to_godot_camera(_camera)
				var p_pos: Vector3 = player.global_position if player.is_inside_tree() else player.position
				var snapped_cam: Vector3 = _camera_core.snap_to_target(p_pos)
				_camera.look_at_from_position(snapped_cam, _camera_core.get_look_target_from_camera(snapped_cam), Vector3.UP)
			_refresh_rof_hud()

	if _bootstrap != null and _bootstrap.is_initialized():
		_bootstrap.step()

	if player != null and _camera_adapter != null:
		var p_pos: Vector3 = player.global_position if player.is_inside_tree() else player.position
		_camera_adapter.step(delta, p_pos)

	if player != null and _combat_resolver != null and _combat_arena_adapter != null:
		var bonus_atk: int = _clavat_stats.get_bonus_melee_damage() if _clavat_stats != null else 0
		_combat_resolver.resolve_active_hitbox(
			player.global_position,
			player.get_locomotion_core().get_facing_angle_rad(),
			player.get_combat_core(),
			_combat_arena_adapter.get_targets(),
			bonus_atk
		)
		_combat_resolver.step_targets(_combat_arena_adapter.get_targets(), delta, _layout_config)
		if _lift_carry_core != null:
			_lift_carry_core.step_interaction(
				player.global_position,
				player.get_locomotion_core().get_facing_angle_rad(),
				player.get_combat_core().is_in_attack_lock() or player.get_locomotion_core().is_target_ring_stance(),
				_combat_arena_adapter.get_targets(),
				_combat_arena_adapter.get_puzzle_core(),
				delta,
				_layout_config
			)
			player.set_carrying_state(_lift_carry_core.is_carrying(), _lift_carry_core.get_move_speed_multiplier())
		if _magic_caster_core != null and _inventory_core != null:
			var loco_cfg: PlayerLocomotionConfig = player.get_locomotion_config()
			_magic_caster_core.step_magic(
				player.global_position,
				player.get_locomotion_core().get_facing_angle_rad(),
				player.is_on_floor(),
				player.get_combat_core().is_in_attack_lock() or (_lift_carry_core != null and _lift_carry_core.is_carrying()),
				_inventory_core,
				_combat_arena_adapter.get_targets(),
				delta,
				_layout_config,
				_clavat_stats,
				loco_cfg.quantize_8_directions if loco_cfg != null else true,
				loco_cfg.camera_relative_axes if loco_cfg != null else false,
				loco_cfg.camera_yaw_offset_rad if loco_cfg != null else 0.0
			)
		if _loot_system != null and _inventory_core != null:
			_loot_system.step_loot_and_pickups(player.global_position, _inventory_core, delta, _layout_config)

		_step_tutorial_stage_progression(player)
		_combat_arena_adapter.sync_visuals(delta)

	_refresh_rof_hud()

	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.1:
		_hud_accum_sec = 0.0
		if player != null:
			_refresh_optional_debug_telemetry(player)


func cycle_camera_preset(dir: int = 1) -> FollowCameraConfig.Preset:
	var next_p: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT
	if _start_menu_core != null:
		next_p = _start_menu_core.cycle_camera_preset(dir)
	PlayerSessionCore.set_active_camera_preset(next_p)
	if _camera_adapter != null:
		_camera_adapter.apply_preset(next_p, false)
	_refresh_rof_hud()
	return next_p


func _step_tutorial_stage_progression(player: GodotPlayerController) -> void:
	if _tutorial_director == null or _combat_arena_adapter == null or _layout_config == null or player == null:
		return

	var p_pos: Vector3 = player.global_position if player.is_inside_tree() else player.position
	var is_on_floor: bool = player.is_on_floor() if player.is_inside_tree() else true
	var active_targets: Array[CombatTargetCore] = _combat_arena_adapter.get_targets()
	var puzzle_core: DungeonPuzzleCore = _combat_arena_adapter.get_puzzle_core()

	var transition: Dictionary = _tutorial_director.evaluate_stage_progress(
		p_pos,
		is_on_floor,
		active_targets,
		_inventory_core,
		puzzle_core,
		_magic_caster_core
	)

	var gate_is_open: bool = _tutorial_director.is_north_gate_open()
	if _layout_config.is_north_gate_open() != gate_is_open:
		_layout_config.set_north_gate_open(gate_is_open)
		_combat_arena_adapter.set_tutorial_stage_state(_tutorial_director.get_current_stage(), gate_is_open)

	if bool(transition.get("changed", false)):
		var new_stage_idx: int = int(transition.get("new_stage", 0))
		var new_def: StageDefinition = _tutorial_director.get_current_definition()
		var new_spawn: Vector3 = transition.get("spawn_position", new_def.get_entry_spawn())

		var do_stage_swap := func() -> void:
			_layout_config.apply_stage_definition(new_def, _tutorial_director.is_north_gate_open())
			_arena_director.rebuild_level()
			_stage_loader.load_decor(_stage_map_reader.take_decor(new_stage_idx))
			_combat_arena_adapter.set_tutorial_stage_state(new_stage_idx, _tutorial_director.is_north_gate_open())
			_combat_arena_adapter.setup_targets_from_config(_layout_config)
			_register_stage_wyvern_bosses()
			if player != null and player.get_combat_config() != null:
				_combat_resolver = CombatResolverCore.new(player.get_combat_config(), _combat_arena_adapter)

			if _magic_caster_core != null:
				_magic_caster_core.set_altar(new_def.has_magic_altar, new_def.magic_altar_position)

			var player_input: PlayerInputPort = player.get_input_adapter()
			_lift_carry_core = LiftAndCarryCore.new(
				LiftCarryConfig.new(),
				player_input,
				_combat_arena_adapter.get_interaction_feedback_port(),
				_combat_arena_adapter
			)
			_combat_arena_adapter.register_carryables_into(_lift_carry_core)

			player.position = new_spawn
			player.velocity = Vector3.ZERO
			player.enable_auto_physics_step(true)
			if _camera_adapter != null:
				_camera_adapter.snap_to_target(new_spawn)

			if _minimap_core != null:
				_minimap_core.set_world_bounds(_layout_config.get_bounds_rect())

			_setup_hub_return_portal()
			_refresh_rof_hud()

		if _screen_transition != null:
			_screen_transition.transition_action(do_stage_swap, ScreenTransitionCore.Preset.DIAMOND_WIPE)
		else:
			do_stage_swap.call()


func _apply_debug_preferences_from_menu() -> void:
	if _start_menu_core == null:
		return

	if _hud_label != null:
		_hud_label.visible = _start_menu_core.is_showing_debug_telemetry()

	if _combat_arena_adapter != null:
		_combat_arena_adapter.set_show_target_labels(_start_menu_core.is_showing_world_labels())
		_combat_arena_adapter.sync_visuals(0.0)

	if _builder_adapter != null:
		var player: GodotPlayerController = _builder_adapter.get_player_controller()
		if player != null:
			if player.get_visual_adapter() != null:
				player.get_visual_adapter().set_show_debug_hitbox(_start_menu_core.is_showing_debug_hitbox())
			if player.get_visual_config() != null:
				player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
			if player.get_locomotion_config() != null:
				var loco_cfg: PlayerLocomotionConfig = player.get_locomotion_config()
				loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
				loco_cfg.camera_relative_axes = _start_menu_core.is_camera_relative_axes_enabled()
				loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()
				if _camera_core != null:
					loco_cfg.camera_yaw_offset_rad = atan2(-_camera_core.offset.x, _camera_core.offset.z)


func _refresh_rof_hud() -> void:
	if _rof_hud_label == null:
		return

	var stage_idx: int = _tutorial_director.get_current_stage() + 1 if _tutorial_director != null else 1
	var stage_name: String = _tutorial_director.get_stage_title() if _tutorial_director != null else "Tutorial"
	var cam_name: String = _start_menu_core.get_camera_preset_name() if _start_menu_core != null else "NDS"

	var prompt_magic: String = "[RB]" if _input_device.is_gamepad() else "[E/R]"
	var prompt_menu: String = "[Start]" if _input_device.is_gamepad() else "[ESC]"

	_rof_hud_label.text = "⚔️ [STAGE %d/5: %s] | Cámara: %s | Magia %s | %s: Menú" % [
		stage_idx,
		stage_name.to_upper(),
		cam_name,
		prompt_magic,
		prompt_menu
	]


func _refresh_optional_debug_telemetry(player: GodotPlayerController) -> void:
	if _hud_label == null:
		return
	if _start_menu_core != null and not _start_menu_core.is_showing_debug_telemetry():
		_hud_label.visible = false
		return
	_hud_label.visible = true
	var p_pos: Vector3 = player.global_position if player.is_inside_tree() else player.position
	_hud_label.text = "[TELEMETRÍA] Pos: (%.1f, %.1f, %.1f) | %s" % [
		p_pos.x, p_pos.y, p_pos.z,
		_perf_monitor.format_telemetry_line()
	]


func _build_rof_clean_hud_and_start_menu() -> void:
	if _hud_layer == null:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "DebugHud"
		add_child(_hud_layer)

	_rof_hud_label = Label.new()
	_rof_hud_label.name = "RofHudLabel"
	_rof_hud_label.anchor_left = 0.0
	_rof_hud_label.anchor_top = 0.0
	_rof_hud_label.anchor_right = 1.0
	_rof_hud_label.offset_left = 16.0
	_rof_hud_label.offset_top = 8.0
	_rof_hud_label.offset_right = -16.0
	_rof_hud_label.offset_bottom = 36.0
	_hud_layer.add_child(_rof_hud_label)

	_start_menu_backdrop = ColorRect.new()
	_start_menu_backdrop.name = "StartMenuBackdrop"
	_start_menu_backdrop.color = Color(0.0, 0.0, 0.0, 0.65)
	_start_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_menu_backdrop.visible = false
	_hud_layer.add_child(_start_menu_backdrop)

	_start_menu_panel = PanelContainer.new()
	_start_menu_panel.name = "StartMenuPanel"
	_start_menu_panel.anchor_left = 0.5
	_start_menu_panel.anchor_top = 0.5
	_start_menu_panel.anchor_right = 0.5
	_start_menu_panel.anchor_bottom = 0.5
	_start_menu_panel.offset_left = -340.0
	_start_menu_panel.offset_top = -210.0
	_start_menu_panel.offset_right = 340.0
	_start_menu_panel.offset_bottom = 210.0
	_start_menu_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_start_menu_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_start_menu_panel.custom_minimum_size = Vector2(680.0, 420.0)
	_start_menu_panel.visible = false
	_hud_layer.add_child(_start_menu_panel)

	_config_menu_adapter = GodotClassicConfigMenuAdapter.new()
	_config_menu_adapter.name = "ClassicConfigMenuAdapter"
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
	_config_menu_adapter.option_adjusted.connect(_on_config_row_adjusted)
	_config_menu_adapter.option_activated.connect(_on_config_row_activated)
	_start_menu_panel.add_child(_config_menu_adapter)


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null:
		return
	var is_open: bool = _start_menu_core.is_open()
	if _start_menu_backdrop != null:
		_start_menu_backdrop.visible = is_open
	if _start_menu_panel != null:
		_start_menu_panel.visible = is_open

	if is_open and _config_menu_adapter != null:
		var is_gamepad: bool = _input_device != null and _input_device.is_gamepad()
		_config_menu_adapter.set_active_device_is_gamepad(is_gamepad)
		_config_menu_adapter.setup_options(_build_config_options_list())
		_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())
		if _start_menu_core.get_last_action_message() != "":
			_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())


func _build_config_options_list() -> Array[Dictionary]:
	var glyph_name: String = GodotMagicVisualAdapter.get_visibility_mode_name(_magic_visual_adapter.get_visibility_mode()) if _magic_visual_adapter != null else "Rayos X (Encima)"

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
			"value": glyph_name,
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Tipo de Cámara",
			"value": _start_menu_core.get_camera_preset_name(),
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
			"value": "Sí" if _start_menu_core.is_showing_debug_hitbox() else "No",
			"is_action": false,
			"disabled": false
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
		0:
			set_pixel_scale_index(_current_scale_index + dir)
			_start_menu_core.set_last_action_message("Pixelado: %dx" % get_current_pixel_scale())
		3:
			if _magic_visual_adapter != null:
				if dir > 0:
					_magic_visual_adapter.cycle_visibility_mode()
				else:
					_magic_visual_adapter.prev_visibility_mode()
				PlayerSessionCore.set_glyph_visibility_mode(_magic_visual_adapter.get_visibility_mode())
				var m_name: String = GodotMagicVisualAdapter.get_visibility_mode_name(_magic_visual_adapter.get_visibility_mode())
				_start_menu_core.set_last_action_message("Glifo: %s" % m_name)
		4:
			cycle_camera_preset(dir)
			_start_menu_core.set_last_action_message("Cámara: %s" % _start_menu_core.get_camera_preset_name())
		5:
			_start_menu_core._free_360_movement = not _start_menu_core._free_360_movement
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_debug_preferences_from_menu()
			_start_menu_core.set_last_action_message("Caminata: %s" % ("Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones"))
		6:
			_start_menu_core._smooth_character_turn = not _start_menu_core._smooth_character_turn
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_debug_preferences_from_menu()
			_start_menu_core.set_last_action_message("Giro: %s" % ("Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo"))
		7:
			_start_menu_core._stepped_15fps = not _start_menu_core._stepped_15fps
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_debug_preferences_from_menu()
			_start_menu_core.set_last_action_message("Animación: %s" % ("15 FPS (DS)" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS (Fluido)"))
		8:
			_start_menu_core._show_debug_hitbox = not _start_menu_core._show_debug_hitbox
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_debug_preferences_from_menu()
			_start_menu_core.set_last_action_message("Área de espada: %s" % ("Visible" if _start_menu_core.is_showing_debug_hitbox() else "Oculta"))
		9:
			_start_menu_core._show_debug_telemetry = not _start_menu_core._show_debug_telemetry
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_debug_preferences_from_menu()
			_start_menu_core.set_last_action_message("Telemetría: %s" % ("Visible" if _start_menu_core.is_showing_debug_telemetry() else "Oculta"))
		10:
			_return_to_hub()


func _on_config_row_activated(idx: int) -> void:
	if idx == 10:
		_return_to_hub()
	else:
		_on_config_row_adjusted(idx, 1)


func _return_to_hub() -> void:
	var target_scene := PATH_HUB_SCENE if ResourceLoader.exists(PATH_HUB_SCENE) else PATH_BOOT_SELECTOR
	if _screen_transition != null:
		_screen_transition.transition_to_scene(target_scene, ScreenTransitionCore.Preset.DIAMOND_WIPE)
	else:
		get_tree().change_scene_to_file(target_scene)


func _setup_hub_return_portal() -> void:
	if _arena_root == null:
		return
	var existing: Node = _arena_root.get_node_or_null("HubReturnPortal")
	if existing != null:
		existing.queue_free()

	_hub_return_portal = ReturnCrystalPortal.new()
	_hub_return_portal.name = "HubReturnPortal"
	_hub_return_portal.position = Vector3(0.0, 0.0, 7.5)
	_hub_return_portal.return_requested.connect(_on_return_portal_triggered)
	_arena_root.add_child(_hub_return_portal)


func _on_return_portal_triggered() -> void:
	_return_to_hub()


func _handle_interaction() -> void:
	if _hub_return_portal != null and _hub_return_portal.is_player_near():
		_return_to_hub()
		return
	var player: GodotPlayerController = _builder_adapter.get_player_controller() if _builder_adapter != null else null
	if player != null:
		if _chronicle_prop == null and _combat_arena_adapter != null:
			_chronicle_prop = _combat_arena_adapter.get_altar_chronicle_prop()
		if _chronicle_prop != null:
			var cpos: Vector3 = _chronicle_prop.global_position if _chronicle_prop.is_inside_tree() else _chronicle_prop.position
			var ppos: Vector3 = player.global_position if player.is_inside_tree() else player.position
			if ppos.distance_to(cpos) <= 2.8:
				_return_to_hub()
				return


func is_start_menu_open() -> bool:
	return _start_menu_core != null and _start_menu_core.is_open()


func set_start_menu_open(opened: bool) -> void:
	if _start_menu_core == null:
		return
	_start_menu_core.set_open(opened)
	if opened:
		_start_menu_core.set_active_tab(StartMenuCore.TAB_OPTIONS)
		_start_menu_core.set_custom_options_count(11)
	if _player != null:
		_player.enable_auto_physics_step(not opened)
		if opened:
			_player.velocity = Vector3.ZERO
	_menu_stick_nav_y = false
	_menu_stick_nav_x = false
	_apply_debug_preferences_from_menu()
	_refresh_start_menu_ui()
	_refresh_rof_hud()


func get_start_menu_panel() -> Control:
	return _start_menu_panel


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_menu_adapter


func get_input_device() -> InputDeviceCore:
	return _input_device


func get_rof_hud_label() -> Label:
	return _rof_hud_label


func get_debug_hud_label() -> Label:
	return _hud_label


func get_current_pixel_scale() -> int:
	if _current_scale_index >= 0 and _current_scale_index < _pixel_scales.size():
		return _pixel_scales[_current_scale_index]
	return 2


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_magic_visual_adapter() -> GodotMagicVisualAdapter:
	return _magic_visual_adapter


func get_chronicle_prop() -> GodotChronicleProp:
	return _chronicle_prop


func get_camera_core() -> FollowCameraCore:
	return _camera_core


func get_camera() -> Camera3D:
	return _camera


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func _on_magic_spell_cast(spell_data: Dictionary, pos: Vector3, _stacked_count: int) -> void:
	if _chronicle_prop == null and _combat_arena_adapter != null:
		_chronicle_prop = _combat_arena_adapter.get_altar_chronicle_prop()
	if _chronicle_prop != null:
		var radius: float = float(spell_data.get("radius", 2.0))
		var elem: String = str(spell_data.get("element", "PYRA"))
		var cpos: Vector3 = _chronicle_prop.global_position if _chronicle_prop.is_inside_tree() else _chronicle_prop.position
		if pos.distance_to(cpos) <= (radius + 1.2):
			_chronicle_prop.receive_magic_impact(elem, pos)


func _register_stage_wyvern_bosses() -> void:
	if _combat_arena_adapter == null or _stage_loader == null:
		return
	var decor_root: Node3D = _stage_loader.get_level_decor_node()
	if decor_root == null:
		return
	for node in decor_root.find_children("*", "", true, false):
		if node is GodotWyvernBoss:
			var boss := node as GodotWyvernBoss
			var target: CombatTargetCore = boss.get_combat_target()
			if target != null:
				_combat_arena_adapter.register_external_target(target, boss)


func get_player() -> GodotPlayerController:
	return _player


func clean_up() -> void:
	if _magic_visual_adapter != null:
		_magic_visual_adapter.clean_up()
	if _builder_adapter != null:
		_builder_adapter.clear_arena()
