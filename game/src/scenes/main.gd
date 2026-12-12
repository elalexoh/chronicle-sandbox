@tool
extends Node3D
## Escena principal del Entorno de Pruebas 3D (Test Arena Sandbox) para FFCC: Ring of Fates.
## Integra GameBootstrap, ArenaDirector, FollowCameraCore, CombatResolverCore, LootSystemCore,
## LiftAndCarryCore, MagicCasterCore, ClavatStatsCore y el Menú Principal START con Pausa.

const PATH_TUTORIAL_DUNGEON: String = "res://levels/tutorial/tutorial_dungeon.tres"

@onready var _arena_root: Node3D = $ArenaGeometry
@onready var _camera: Camera3D = $Camera3D
@onready var _hud_layer: CanvasLayer = $DebugHud
@onready var _hud_label: Label = $DebugHud/MarginContainer/DebugLabel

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
var _loot_config: LootDropConfig
var _inventory_core: InventoryCore
var _loot_system: LootSystemCore
var _clavat_stats: ClavatStatsCore
var _start_menu_core: StartMenuCore
var _ff_pause_menu: GodotFfPauseMenuAdapter
var _party_orchestrator: GodotPartyOrchestrator
var _tutorial_director: TutorialStageDirectorCore
var _layout_config: ArenaLayoutConfig
var _camera_core: FollowCameraCore
var _chronicle_prop: GodotChronicleProp
var _camera_adapter: GodotFollowCameraAdapter
var _hud_accum_sec: float = 0.0
var _input_device := InputDeviceCore.new()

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
var _tab_buttons: Array[Button] = []
var _menu_content_vbox: VBoxContainer
var _menu_footer_label: Label
var _bootstrap_gameplay: GodotLevelGameplayBootstrap


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_clock_adapter = GodotClockAdapter.new()
	_bootstrap = GameBootstrap.new(_clock_adapter)
	_bootstrap.initialize()

	_stage_map_reader = GodotStageMapReader.new()
	_stage_loader = GodotStageLoader.new(_arena_root)

	var stages: Array[StageDefinition] = []
	if ResourceLoader.exists(PATH_TUTORIAL_DUNGEON):
		var seq: StageSequence = load(PATH_TUTORIAL_DUNGEON) as StageSequence
		if seq != null and not seq.stages.is_empty():
			stages = _stage_map_reader.read_sequence(seq)

	if stages.is_empty():
		for i in range(5):
			stages.append(StageDefinitionBuilder.tutorial_stage(i))

	_tutorial_director = TutorialStageDirectorCore.new(stages, 0)
	var current_def: StageDefinition = _tutorial_director.get_current_definition()

	_layout_config = ArenaLayoutConfig.new()
	_layout_config.apply_stage_definition(current_def, _tutorial_director.is_north_gate_open())

	_camera_core = FollowCameraCore.new()
	_layout_config.camera_fov = _camera_core.fov
	_layout_config.camera_position = _camera_core.snap_to_target(_layout_config.spawn_position)
	_layout_config.camera_target = _camera_core.get_look_target_from_camera(_layout_config.camera_position)

	_builder_adapter = GodotArenaBuilderAdapter.new(_arena_root, _camera, _hud_label, _layout_config)
	_arena_director = ArenaDirector.new(_layout_config, _builder_adapter, _clock_adapter)
	_arena_director.build_arena()
	_stage_loader.load_decor(_stage_map_reader.take_decor(0))

	_loot_config = LootDropConfig.new()
	_inventory_core = InventoryCore.new(_loot_config)
	_inventory_core.ensure_minimum_magicite_for_testing(2)
	_inventory_core.ensure_starter_consumables_for_testing()

	_combat_arena_adapter = GodotCombatArenaAdapter.new(_arena_root, null)
	_combat_arena_adapter.set_tutorial_stage_state(
		_tutorial_director.get_current_stage(),
		_tutorial_director.is_north_gate_open()
	)
	_combat_arena_adapter.setup_targets_from_config(_layout_config)
	_loot_system = LootSystemCore.new(_loot_config, _combat_arena_adapter.get_loot_feedback_port())
	_combat_arena_adapter.set_loot_system(_loot_system)

	var player_ctrl: GodotPlayerController = _builder_adapter.get_player_controller()
	var shared_combat_cfg: MeleeCombatConfig = player_ctrl.get_combat_config() if player_ctrl != null else MeleeCombatConfig.new()
	_combat_resolver = CombatResolverCore.new(shared_combat_cfg, _combat_arena_adapter)
	var player_input: PlayerInputPort = player_ctrl.get_input_adapter() if player_ctrl != null else null
	var visual_adapter: GodotCharacterVisualAdapter = player_ctrl.get_visual_adapter() if player_ctrl != null else null

	var roster: PartyRosterCore = PlayerSessionCore.get_party_roster()
	_clavat_stats = roster.get_active_stats()
	_clavat_stats.set_visual_port(visual_adapter)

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
	_combat_arena_adapter.set_magic_visual_adapter(_magic_visual_adapter)

	if _chronicle_prop == null and _combat_arena_adapter != null:
		_chronicle_prop = _combat_arena_adapter.get_altar_chronicle_prop()
	if _chronicle_prop == null:
		_chronicle_prop = GodotChronicleProp.new()
		_chronicle_prop.name = "ChronicleProp"
		_chronicle_prop.position = Vector3(0.0, 0.0, -3.5)
		if _arena_root != null:
			_arena_root.add_child(_chronicle_prop)
		else:
			add_child(_chronicle_prop)

	if _camera_adapter == null:
		_camera_adapter = GodotFollowCameraAdapter.new()
		_camera_adapter.name = "FollowCameraAdapter"
		add_child(_camera_adapter)
		if player_ctrl != null and _camera != null:
			_camera_adapter.setup(player_ctrl, _camera)

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(self, player_ctrl, _camera_adapter, _combat_arena_adapter, _inventory_core, _hud_layer, {
		"allow_party": true,
		"spawn_ally_in_scene": true,
		"allow_magic": false,
		"show_pixel_scale": false,
		"show_debug_hitbox": true,
		"show_debug_telemetry": true,
		"show_return_option": true,
		"return_label": "Salir al Selector",
		"return_scene_path": "res://src/scenes/boot_selector.tscn",
	})
	_bootstrap_gameplay.preferences_changed.connect(func() -> void:
		_apply_debug_preferences_from_menu()
		_refresh_rof_hud()
	)
	_bootstrap_gameplay.pause_state_changed.connect(func(open_now: bool) -> void:
		if _party_orchestrator != null:
			_party_orchestrator.set_paused(open_now)
		_refresh_rof_hud()
	)

	_start_menu_core = _bootstrap_gameplay.get_start_menu_core()
	_party_orchestrator = _bootstrap_gameplay.get_party_orchestrator()
	if _bootstrap_gameplay.get_pause_host() != null:
		_start_menu_backdrop = _bootstrap_gameplay.get_pause_host().get_start_menu_backdrop()
		_start_menu_panel = _bootstrap_gameplay.get_pause_host().get_start_menu_panel()

	## Aplicar estado limpio por defecto (sin etiquetas 3D invasivas ni telemetría)
	_apply_debug_preferences_from_menu()
	_combat_arena_adapter.sync_visuals(0.0)

	if not Engine.is_editor_hint():
		_build_rof_clean_hud_and_start_menu()
		_refresh_rof_hud()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	_input_device.process_input_event(event)
	if _bootstrap_gameplay != null and _bootstrap_gameplay.handle_unhandled_input(event, _input_device):
		_refresh_rof_hud()
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_BACK:
			if _hud_label != null:
				_hud_label.visible = not _hud_label.visible
		_refresh_rof_hud()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var player: GodotPlayerController = _builder_adapter.get_player_controller() if _builder_adapter != null else null

	## Evaluar apertura/cierre y navegación del Menú Principal START
	if _start_menu_core != null:
		var was_open: bool = _start_menu_core.is_open()
		var prev_tab: int = _start_menu_core.get_active_tab()
		var prev_cursor: int = _start_menu_core.get_cursor_index()
		var prev_msg: String = _start_menu_core.get_last_action_message()
		var now_open: bool = _start_menu_core.step_menu()

		if (
			was_open != now_open
			or prev_tab != _start_menu_core.get_active_tab()
			or prev_cursor != _start_menu_core.get_cursor_index()
			or prev_msg != _start_menu_core.get_last_action_message()
		):
			_apply_debug_preferences_from_menu()
			_refresh_start_menu_ui()
			_refresh_rof_hud()

		## Si el Menú START está abierto, el mundo permanece en PAUSA
		if now_open:
			return

	## Permitir ajustar con Snap (±5°) la cámara en vivo SOLO si el usuario lo habilitó en START -> Opciones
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
				var snapped_cam: Vector3 = _camera_core.snap_to_target(player.global_position)
				_camera.look_at_from_position(snapped_cam, _camera_core.get_look_target_from_camera(snapped_cam), Vector3.UP)
			if _combat_arena_adapter != null:
				_combat_arena_adapter._spawn_floating_text(
					"Cámara -> Horizontal: %d° | Vertical: %d°" % [
						int(roundf(_camera_core.get_yaw_deg())),
						int(roundf(_camera_core.get_pitch_deg()))
					],
					player.global_position + Vector3(0.0, 2.15, 0.0),
					Color(0.45, 0.95, 1.0, 1.0),
					32
				)
			_refresh_rof_hud()

	if _bootstrap != null and _bootstrap.is_initialized():
		_bootstrap.step()

	if player != null:
		if _lift_carry_core != null:
			player.set_carrying_state(_lift_carry_core.is_carrying(), _lift_carry_core.get_move_speed_multiplier())
		player.step_physics(delta, true)
		if _combat_resolver != null and _combat_arena_adapter != null:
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
				if _lift_carry_core.consume_throw_trigger():
					player.trigger_lift_throw_animation()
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

		if _camera != null and _camera_core != null:
			var next_cam_pos: Vector3 = _camera_core.step_camera(_camera.global_position, player.global_position, delta)
			var look_target: Vector3 = _camera_core.get_look_target_from_camera(next_cam_pos)
			_camera.look_at_from_position(next_cam_pos, look_target, Vector3.UP)

	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.15:
		_hud_accum_sec = 0.0
		_refresh_rof_hud()
		_refresh_optional_debug_telemetry(player)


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
					## Rotación positiva (+33.7° / +45°) para que Arriba mueva en la Diagonal Superior Derecha de tu pantalla
					loco_cfg.camera_yaw_offset_rad = atan2(-_camera_core.offset.x, _camera_core.offset.z)


func _refresh_rof_hud() -> void:
	if _rof_hud_label == null or _clavat_stats == null or _inventory_core == null:
		return

	var mag_name: String = _magic_caster_core.get_selected_magicite_name() if _magic_caster_core != null else "Fire"
	var mag_id: String = _magic_caster_core.get_selected_magicite_id() if _magic_caster_core != null else LootDropConfig.ITEM_MAGICITE_FIRE
	var mag_count: int = _inventory_core.get_magicite_count(mag_id)
	var pot_count: int = _inventory_core.get_item_count(LootDropConfig.ITEM_POTION)
	var weap_info: Dictionary = ClavatEquipmentCatalog.get_item_data(_clavat_stats.get_equipped_weapon_id())
	var stage_title: String = _tutorial_director.get_stage_title() if _tutorial_director != null else ""
	var stage_obj: String = _tutorial_director.get_stage_objective_text() if _tutorial_director != null else ""

	var cam_info_suffix: String = ""
	if _start_menu_core != null and _start_menu_core.is_camera_snap_enabled() and _camera_core != null:
		cam_info_suffix = "  |  Cámara: %d° / %d°" % [
			int(roundf(_camera_core.get_yaw_deg())),
			int(roundf(_camera_core.get_pitch_deg()))
		]

	var prompt_magic: String = "[RB]" if _input_device.is_gamepad() else "[E/R]"
	var prompt_menu: String = "[Start]: Menú" if _input_device.is_gamepad() else "[ESC]: Menú"

	_rof_hud_label.text = (
		"%s — %s\nMagia %s: %s (%d)   |   Pociones: %d   |   Guiles: %d   |   Arma: %s%s   |   %s"
		% [
			stage_title,
			stage_obj,
			prompt_magic,
			mag_name,
			mag_count,
			pot_count,
			_inventory_core.get_gil(),
			str(weap_info.get("display_name", "Bronze Sword")),
			cam_info_suffix,
			prompt_menu
		]
	)

	var cur_hp: int = _clavat_stats.get_current_hp()
	var max_hp: int = max(1, _clavat_stats.get_max_hp())
	var cur_sp: int = _clavat_stats.get_current_sp()
	var max_sp: int = max(1, _clavat_stats.get_max_sp())

	if _rof_vit_label != null:
		_rof_vit_label.text = "VIT     %3d/%3d" % [cur_hp, max_hp]
	if _rof_vit_bar != null:
		_rof_vit_bar.size.x = 188.0 * clampf(float(cur_hp) / float(max_hp), 0.0, 1.0)
	if _rof_ph_label != null:
		_rof_ph_label.text = "PH      %3d/%3d" % [cur_sp, max_sp]
	if _rof_ph_bar != null:
		_rof_ph_bar.size.x = 188.0 * clampf(float(cur_sp) / float(max_sp), 0.0, 1.0)

	## Actualizar Minimapa de Diamante en la esquina superior derecha
	if _minimap_north_portal_dot != null and _tutorial_director != null:
		_minimap_north_portal_dot.color = Color(0.28, 0.92, 1.0, 1.0) if _tutorial_director.is_north_gate_open() else Color(0.95, 0.35, 0.28, 0.95)
	if _minimap_south_portal_dot != null and _tutorial_director != null:
		_minimap_south_portal_dot.visible = _tutorial_director.can_return_south()
	if _minimap_diamond_pivot != null and _camera_core != null:
		_minimap_diamond_pivot.rotation = deg_to_rad(-_camera_core.get_yaw_deg())
	if _minimap_player_dot != null and _builder_adapter != null and _builder_adapter.get_player_controller() != null and _layout_config != null:
		var ppos: Vector3 = _builder_adapter.get_player_controller().global_position
		var bounds: Rect2 = _layout_config.get_bounds_rect()
		var half_w: float = maxf(1.0, bounds.size.x * 0.5)
		var half_h: float = maxf(1.0, bounds.size.y * 0.5)
		var center_x: float = bounds.position.x + half_w
		var center_z: float = bounds.position.y + half_h
		var nx: float = clampf((ppos.x - center_x) / half_w, -1.0, 1.0)
		var nz: float = clampf((ppos.z - center_z) / half_h, -1.0, 1.0)
		_minimap_player_dot.position = Vector2(36.0 + (nx * 24.0), 36.0 + (nz * 24.0))


func _step_tutorial_stage_progression(player: GodotPlayerController) -> void:
	if _tutorial_director == null or _combat_arena_adapter == null or _layout_config == null or player == null:
		return

	var was_gate_open: bool = _tutorial_director.is_north_gate_open()
	var trans: Dictionary = _tutorial_director.evaluate_stage_progress(
		player.global_position,
		player.is_on_floor(),
		_combat_arena_adapter.get_targets(),
		_inventory_core,
		_combat_arena_adapter.get_puzzle_core(),
		_magic_caster_core
	)
	var now_gate_open: bool = _tutorial_director.is_north_gate_open()

	if bool(trans.get("changed", false)):
		var new_stage: int = int(trans.get("new_stage", 0))
		var new_def: StageDefinition = _tutorial_director.get_current_definition()
		var new_spawn: Vector3 = trans.get("spawn_position", new_def.get_entry_spawn())
		_layout_config.apply_stage_definition(new_def, _tutorial_director.is_north_gate_open())
		_arena_director.rebuild_level()
		_stage_loader.load_decor(_stage_map_reader.take_decor(new_stage))
		_combat_arena_adapter.set_tutorial_stage_state(new_stage, _tutorial_director.is_north_gate_open())
		_combat_arena_adapter.setup_targets_from_config(_layout_config)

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
		_apply_debug_preferences_from_menu()

		player.global_position = new_spawn
		player.velocity = Vector3.ZERO
		if _camera != null and _camera_core != null:
			var cam_pos: Vector3 = _camera_core.snap_to_target(new_spawn)
			_camera.look_at_from_position(cam_pos, _camera_core.get_look_target_from_camera(cam_pos), Vector3.UP)
		_refresh_rof_hud()
		return

	if was_gate_open != now_gate_open:
		_layout_config.set_north_gate_open(now_gate_open)
		_combat_arena_adapter.set_tutorial_stage_state(_tutorial_director.get_current_stage(), now_gate_open)
		_refresh_rof_hud()


func _refresh_optional_debug_telemetry(player: GodotPlayerController) -> void:
	if _hud_label == null or _start_menu_core == null or not _start_menu_core.is_showing_debug_telemetry():
		return
	if _arena_director == null or player == null:
		return

	var current_fps: int = int(Engine.get_frames_per_second())
	var base_hud: String = _arena_director.refresh_debug_hud(current_fps)
	var pos: Vector3 = player.global_position
	var deg: int = int(roundf(rad_to_deg(player.get_locomotion_core().get_facing_angle_rad())))
	var combat_state: String = player.get_combat_core().get_state()
	var carry_info: String = ("CARRY(%s)" % _lift_carry_core.get_carried_entity().get_display_name()) if (_lift_carry_core != null and _lift_carry_core.is_carrying()) else ""
	var stance: String = carry_info if carry_info != "" else ("RING-HOLD(Y)" if player.get_locomotion_core().is_target_ring_stance() else (combat_state if combat_state != "IDLE" else ("GROUND" if player.is_on_floor() else "AIR")))
	var puzzle_summary: String = _combat_arena_adapter.get_puzzle_core().format_hud_status() if (_combat_arena_adapter != null and _combat_arena_adapter.get_puzzle_core() != null) else ""
	var magic_summary: String = _magic_caster_core.format_hud_status(_inventory_core) if _magic_caster_core != null else ""

	_hud_label.text = "%s\nPos: (%.1f, %.2f, %.1f) | Dir: %d° | Estado: %s | [%s] | [%s]" % [
		base_hud,
		pos.x,
		pos.y,
		pos.z,
		deg,
		stance,
		magic_summary,
		puzzle_summary
	]


func _build_rof_clean_hud_and_start_menu() -> void:
	if _hud_layer == null:
		return

	## Mover el DebugLabel opcional más abajo por si el usuario lo activa desde START -> Opciones
	if _hud_label != null and _hud_label.get_parent() is Control:
		var margin_ctrl := _hud_label.get_parent() as Control
		margin_ctrl.offset_top = 82.0
		margin_ctrl.offset_bottom = 140.0
		_hud_label.visible = false

	## 1. Banner Superior de Stage / Reto Tutorial
	var rof_panel := PanelContainer.new()
	rof_panel.name = "RofCleanHudPanel"
	rof_panel.offset_left = 14.0
	rof_panel.offset_top = 10.0
	rof_panel.offset_right = 880.0
	rof_panel.offset_bottom = 64.0

	var rof_style := StyleBoxFlat.new()
	rof_style.bg_color = Color(0.06, 0.10, 0.18, 0.84)
	rof_style.border_width_left = 2
	rof_style.border_width_top = 2
	rof_style.border_width_right = 2
	rof_style.border_width_bottom = 2
	rof_style.border_color = Color(0.72, 0.64, 0.36, 0.95)
	rof_style.corner_radius_top_left = 6
	rof_style.corner_radius_top_right = 6
	rof_style.corner_radius_bottom_left = 6
	rof_style.corner_radius_bottom_right = 6
	rof_style.content_margin_left = 12.0
	rof_style.content_margin_right = 12.0
	rof_style.content_margin_top = 5.0
	rof_style.content_margin_bottom = 5.0
	rof_panel.add_theme_stylebox_override("panel", rof_style)

	_rof_hud_label = Label.new()
	_rof_hud_label.name = "RofHudSummaryLabel"
	_rof_hud_label.modulate = Color(0.98, 0.96, 0.88, 1.0)
	rof_panel.add_child(_rof_hud_label)
	_hud_layer.add_child(rof_panel)

	## 1B. Barras Clásicas VIT (Naranja) y PH (Cian) en la Esquina Inferior Izquierda (Fiel a las capturas de NDS)
	var vit_ph_box := Control.new()
	vit_ph_box.name = "RofBottomLeftGauges"
	vit_ph_box.anchor_left = 0.0
	vit_ph_box.anchor_top = 1.0
	vit_ph_box.anchor_right = 0.0
	vit_ph_box.anchor_bottom = 1.0
	vit_ph_box.offset_left = 16.0
	vit_ph_box.offset_top = -82.0
	vit_ph_box.offset_right = 220.0
	vit_ph_box.offset_bottom = -12.0
	_hud_layer.add_child(vit_ph_box)

	_rof_vit_label = Label.new()
	_rof_vit_label.text = "VIT     120/120"
	_rof_vit_label.position = Vector2(0.0, 0.0)
	_rof_vit_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_rof_vit_label.add_theme_constant_override("outline_size", 6)
	vit_ph_box.add_child(_rof_vit_label)

	var vit_bg := ColorRect.new()
	vit_bg.position = Vector2(0.0, 22.0)
	vit_bg.size = Vector2(192.0, 10.0)
	vit_bg.color = Color(0.08, 0.08, 0.10, 0.95)
	vit_ph_box.add_child(vit_bg)

	_rof_vit_bar = ColorRect.new()
	_rof_vit_bar.position = Vector2(2.0, 24.0)
	_rof_vit_bar.size = Vector2(188.0, 6.0)
	_rof_vit_bar.color = Color(1.0, 0.68, 0.12, 1.0)
	vit_ph_box.add_child(_rof_vit_bar)

	_rof_ph_label = Label.new()
	_rof_ph_label.text = "PH      100/100"
	_rof_ph_label.position = Vector2(0.0, 36.0)
	_rof_ph_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_rof_ph_label.add_theme_constant_override("outline_size", 6)
	vit_ph_box.add_child(_rof_ph_label)

	var ph_bg := ColorRect.new()
	ph_bg.position = Vector2(0.0, 58.0)
	ph_bg.size = Vector2(192.0, 10.0)
	ph_bg.color = Color(0.08, 0.08, 0.10, 0.95)
	vit_ph_box.add_child(ph_bg)

	_rof_ph_bar = ColorRect.new()
	_rof_ph_bar.position = Vector2(2.0, 60.0)
	_rof_ph_bar.size = Vector2(188.0, 6.0)
	_rof_ph_bar.color = Color(0.12, 0.92, 0.96, 1.0)
	vit_ph_box.add_child(_rof_ph_bar)

	## 1C. Minimapa de Diamante en la Esquina Superior Derecha (Fiel a las capturas de NDS)
	var minimap_holder := Control.new()
	minimap_holder.name = "RofDiamondMinimap"
	minimap_holder.anchor_left = 1.0
	minimap_holder.anchor_top = 0.0
	minimap_holder.anchor_right = 1.0
	minimap_holder.anchor_bottom = 0.0
	minimap_holder.offset_left = -125.0
	minimap_holder.offset_top = 22.0
	minimap_holder.offset_right = -25.0
	minimap_holder.offset_bottom = 122.0
	_hud_layer.add_child(minimap_holder)

	_minimap_diamond_pivot = Control.new()
	_minimap_diamond_pivot.position = Vector2(50.0, 12.0)
	_minimap_diamond_pivot.rotation = deg_to_rad(35.0)
	minimap_holder.add_child(_minimap_diamond_pivot)

	var map_border := ColorRect.new()
	map_border.size = Vector2(82.0, 82.0)
	map_border.color = Color(0.68, 0.84, 0.76, 0.85)
	_minimap_diamond_pivot.add_child(map_border)

	var map_bg := ColorRect.new()
	map_bg.position = Vector2(3.0, 3.0)
	map_bg.size = Vector2(76.0, 76.0)
	map_bg.color = Color(0.24, 0.36, 0.34, 0.88)
	_minimap_diamond_pivot.add_child(map_bg)

	_minimap_north_portal_dot = ColorRect.new()
	_minimap_north_portal_dot.position = Vector2(35.0, -3.0)
	_minimap_north_portal_dot.size = Vector2(12.0, 8.0)
	_minimap_north_portal_dot.color = Color(0.28, 0.92, 1.0, 1.0)
	_minimap_diamond_pivot.add_child(_minimap_north_portal_dot)

	_minimap_south_portal_dot = ColorRect.new()
	_minimap_south_portal_dot.position = Vector2(35.0, 77.0)
	_minimap_south_portal_dot.size = Vector2(12.0, 8.0)
	_minimap_south_portal_dot.color = Color(0.28, 0.92, 1.0, 1.0)
	_minimap_diamond_pivot.add_child(_minimap_south_portal_dot)

	_minimap_player_dot = ColorRect.new()
	_minimap_player_dot.position = Vector2(36.0, 50.0)
	_minimap_player_dot.size = Vector2(8.0, 8.0)
	_minimap_player_dot.color = Color(0.55, 0.52, 1.0, 1.0)
	_minimap_diamond_pivot.add_child(_minimap_player_dot)

	## 2. Fondo Oscurecido + Ventana Modal del Menú Principal START (Oculto por defecto)
	_start_menu_backdrop = ColorRect.new()
	_start_menu_backdrop.name = "StartMenuBackdrop"
	_start_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_menu_backdrop.color = Color(0.02, 0.03, 0.06, 0.62)
	_start_menu_backdrop.visible = false
	_hud_layer.add_child(_start_menu_backdrop)

	_start_menu_panel = PanelContainer.new()
	_start_menu_panel.name = "StartMenuWindow"
	_start_menu_panel.anchor_left = 0.5
	_start_menu_panel.anchor_top = 0.5
	_start_menu_panel.anchor_right = 0.5
	_start_menu_panel.anchor_bottom = 0.5
	_start_menu_panel.offset_left = -360.0
	_start_menu_panel.offset_top = -230.0
	_start_menu_panel.offset_right = 360.0
	_start_menu_panel.offset_bottom = 230.0
	_start_menu_panel.visible = false

	var win_style := StyleBoxFlat.new()
	win_style.bg_color = Color(0.09, 0.14, 0.28, 0.96)
	win_style.border_width_left = 3
	win_style.border_width_top = 3
	win_style.border_width_right = 3
	win_style.border_width_bottom = 3
	win_style.border_color = Color(0.86, 0.76, 0.42, 1.0)
	win_style.corner_radius_top_left = 8
	win_style.corner_radius_top_right = 8
	win_style.corner_radius_bottom_left = 8
	win_style.corner_radius_bottom_right = 8
	win_style.content_margin_left = 18.0
	win_style.content_margin_right = 18.0
	win_style.content_margin_top = 14.0
	win_style.content_margin_bottom = 14.0
	_start_menu_panel.add_theme_stylebox_override("panel", win_style)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	_start_menu_panel.add_child(main_vbox)

	var header := Label.new()
	header.text = "MENÚ DE AVENTURA"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.modulate = Color(1.0, 0.92, 0.52, 1.0)
	main_vbox.add_child(header)

	var tabs_hbox := HBoxContainer.new()
	tabs_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(tabs_hbox)

	var tab_titles: Array[String] = [
		"⚔ Equipo",
		"🎒 Bolsa",
		"🛡 Héroe",
		"⚙ Ajustes",
		"🌿 Habilidades"
	]
	_tab_buttons.clear()
	for i in range(tab_titles.size()):
		var btn := Button.new()
		btn.text = tab_titles[i]
		btn.focus_mode = Control.FOCUS_NONE
		var tab_idx: int = i
		btn.pressed.connect(func() -> void:
			if _start_menu_core != null:
				_start_menu_core.set_active_tab(tab_idx)
				_refresh_start_menu_ui()
		)
		tabs_hbox.add_child(btn)
		_tab_buttons.append(btn)

	var sep_top := HSeparator.new()
	main_vbox.add_child(sep_top)

	_menu_content_vbox = VBoxContainer.new()
	_menu_content_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_menu_content_vbox.add_theme_constant_override("separation", 6)
	main_vbox.add_child(_menu_content_vbox)

	var sep_bot := HSeparator.new()
	main_vbox.add_child(sep_bot)

	_menu_footer_label = Label.new()
	_menu_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_footer_label.modulate = Color(0.75, 0.92, 1.0, 1.0)
	main_vbox.add_child(_menu_footer_label)

	_hud_layer.add_child(_start_menu_panel)
	_ff_pause_menu = GodotFfPauseMenuAdapter.new()
	_ff_pause_menu.setup(_start_menu_core, null, PlayerSessionCore.get_party_roster(), _inventory_core)
	_ff_pause_menu.state_changed.connect(func() -> void:
		_refresh_start_menu_ui()
		_refresh_rof_hud()
	)
	_hud_layer.add_child(_ff_pause_menu)
	_refresh_start_menu_ui()


func _refresh_start_menu_ui() -> void:
	if _start_menu_core == null or _start_menu_panel == null or _start_menu_backdrop == null:
		return

	var open_state: bool = _start_menu_core.is_open()
	var in_options: bool = open_state and _start_menu_core.get_current_screen() == StartMenuCore.Screen.OPTIONS
	_start_menu_backdrop.visible = in_options
	_start_menu_panel.visible = in_options
	if _ff_pause_menu != null:
		_ff_pause_menu.refresh()
	if not in_options:
		return

	var active_tab: int = _start_menu_core.get_active_tab()
	var cursor: int = _start_menu_core.get_cursor_index()

	for i in range(_tab_buttons.size()):
		var b: Button = _tab_buttons[i]
		b.modulate = Color(1.0, 0.92, 0.38, 1.0) if i == active_tab else Color(0.78, 0.82, 0.90, 0.85)

	for child in _menu_content_vbox.get_children():
		child.queue_free()

	match active_tab:
		StartMenuCore.TAB_EQUIPMENT:
			_populate_equipment_tab(cursor)
		StartMenuCore.TAB_INVENTORY:
			_populate_inventory_tab(cursor)
		StartMenuCore.TAB_STATUS:
			_populate_status_tab()
		StartMenuCore.TAB_OPTIONS:
			_populate_options_tab(cursor)
		StartMenuCore.TAB_SKILLS:
			_populate_skills_tab(cursor)

	if _menu_footer_label != null:
		_menu_footer_label.text = "%s\n[Arriba/Abajo: Elegir  |  A: Confirmar  |  L / R: Cambiar Pestaña  |  B o START: Cerrar]" % _start_menu_core.get_last_action_message()


func _populate_equipment_tab(cursor: int) -> void:
	if _clavat_stats == null:
		return

	var stats_header := Label.new()
	stats_header.text = "Ataque: %d     Defensa: %d     Magia: %d     Vida Máxima: %d" % [
		_clavat_stats.get_total_atk(),
		_clavat_stats.get_total_def(),
		_clavat_stats.get_total_mag(),
		_clavat_stats.get_max_hp()
	]
	stats_header.modulate = Color(0.60, 0.98, 0.72, 1.0)
	_menu_content_vbox.add_child(stats_header)

	var slot_labels: Dictionary = {
		"WEAPON": "Espada",
		"SHIELD": "Escudo",
		"ARMOR": "Casco"
	}

	var all_ids: Array[String] = ClavatEquipmentCatalog.get_all_equipment_ids()
	for i in range(all_ids.size()):
		var eid: String = all_ids[i]
		var info: Dictionary = ClavatEquipmentCatalog.get_item_data(eid)
		var equipped: bool = _clavat_stats.is_item_equipped(eid)
		var slot_es: String = str(slot_labels.get(str(info.get("slot", "")), "Equipo"))
		var row_btn := Button.new()
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.focus_mode = Control.FOCUS_NONE
		var prefix: String = "▶ " if i == cursor else "   "
		var eq_tag: String = "  ✓ Equipado" if equipped else ""
		row_btn.text = "%s%s: %s%s   —   %s" % [
			prefix,
			slot_es,
			str(info.get("display_name", eid)),
			eq_tag,
			str(info.get("description", ""))
		]
		row_btn.modulate = Color(1.0, 0.92, 0.42, 1.0) if i == cursor else (Color(0.55, 1.0, 0.65, 1.0) if equipped else Color.WHITE)
		var idx: int = i
		row_btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx)
			_start_menu_core.activate_current_selection()
			_refresh_start_menu_ui()
			_refresh_rof_hud()
		)
		_menu_content_vbox.add_child(row_btn)


func _populate_inventory_tab(cursor: int) -> void:
	if _inventory_core == null or _clavat_stats == null:
		return

	var bag_summary := Label.new()
	bag_summary.text = (
		"Esferas Mágicas (%d/%d):   🔥 Fuego: %d   |   ❄ Hielo: %d   |   ⚡ Rayo: %d   |   💚 Cura: %d\nMateriales:   Bronce: %d   |   Cristal: %d   |   💰 Guiles: %d"
		% [
			_inventory_core.get_total_magicite_count(),
			_inventory_core.get_max_magicite_capacity(),
			_inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE),
			_inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_BLIZZARD),
			_inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_THUNDER),
			_inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_CURE),
			_inventory_core.get_item_count(LootDropConfig.ITEM_BRONZE_SHARD),
			_inventory_core.get_item_count(LootDropConfig.ITEM_CRYSTAL_ORE),
			_inventory_core.get_gil()
		]
	)
	bag_summary.modulate = Color(0.84, 0.94, 1.0, 1.0)
	_menu_content_vbox.add_child(bag_summary)

	var items: Array[Dictionary] = [
		{
			"name": "Poción",
			"count": _inventory_core.get_item_count(LootDropConfig.ITEM_POTION),
			"desc": "Recupera 45 puntos de vida."
		},
		{
			"name": "Superpoción",
			"count": _inventory_core.get_item_count(LootDropConfig.ITEM_HI_POTION),
			"desc": "Recupera 100 puntos de vida."
		}
	]

	for i in range(items.size()):
		var entry: Dictionary = items[i]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		var prefix: String = "▶ " if i == cursor else "   "
		btn.text = "%s%s  (x%d)   —   %s" % [
			prefix,
			str(entry["name"]),
			int(entry["count"]),
			str(entry["desc"])
		]
		btn.modulate = Color(1.0, 0.92, 0.42, 1.0) if i == cursor else Color.WHITE
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx)
			_start_menu_core.activate_current_selection()
			_refresh_start_menu_ui()
			_refresh_rof_hud()
		)
		_menu_content_vbox.add_child(btn)


func _populate_status_tab() -> void:
	var roster: PartyRosterCore = _start_menu_core.get_party_roster() if _start_menu_core != null else null
	var stats: ClavatStatsCore = roster.get_member_stats(_start_menu_core.get_selected_character_id()) if (roster != null and _start_menu_core != null) else _clavat_stats
	if stats == null:
		return

	var switch_btn := Button.new()
	switch_btn.focus_mode = Control.FOCUS_NONE
	switch_btn.text = "◀  Personaje: %s (Pulsa ◀/▶ o clic para cambiar)  ▶" % stats.get_role_name()
	switch_btn.modulate = Color(0.75, 0.92, 1.0, 1.0)
	switch_btn.pressed.connect(func() -> void:
		if _start_menu_core != null:
			_start_menu_core.cycle_selected_character()
			_refresh_start_menu_ui()
	)
	_menu_content_vbox.add_child(switch_btn)

	var weap_info: Dictionary = ClavatEquipmentCatalog.get_item_data(stats.get_equipped_weapon_id())
	var shld_info: Dictionary = ClavatEquipmentCatalog.get_item_data(stats.get_equipped_shield_id())
	var arm_info: Dictionary = ClavatEquipmentCatalog.get_item_data(stats.get_equipped_armor_id())

	var status_lbl := Label.new()
	status_lbl.text = (
		"%s  —  Nivel %d  (XP: %d / %d)  |  SP Árbol: %d\n\n"
		+ "• Vida (VIT):          %d / %d\n"
		+ "• Espíritu (PH):       %d / %d\n"
		+ "• Ataque:              %d\n"
		+ "• Defensa:             %d\n"
		+ "• Magia:               %d\n\n"
		+ "Equipo llevado:\n"
		+ "  • Espada:   %s\n"
		+ "  • Escudo:   %s\n"
		+ "  • Casco:    %s"
	) % [
		stats.get_role_name(),
		stats.get_level(),
		stats.get_xp(),
		stats.get_xp_for_next_level(),
		stats.get_available_skill_points(),
		stats.get_current_hp(),
		stats.get_max_hp(),
		stats.get_current_sp(),
		stats.get_max_sp(),
		stats.get_total_atk(),
		stats.get_total_def(),
		stats.get_total_mag(),
		str(weap_info.get("display_name", "")),
		str(shld_info.get("display_name", "")),
		str(arm_info.get("display_name", ""))
	]
	_menu_content_vbox.add_child(status_lbl)


func _populate_skills_tab(cursor: int) -> void:
	if _start_menu_core == null:
		return
	var roster: PartyRosterCore = _start_menu_core.get_party_roster()
	var stats: ClavatStatsCore = roster.get_member_stats(_start_menu_core.get_selected_character_id()) if roster != null else _clavat_stats
	if stats == null:
		return

	var header_btn := Button.new()
	header_btn.focus_mode = Control.FOCUS_NONE
	header_btn.text = "◀  %s (Nv.%d | XP: %d/%d | SP: %d)  ▶" % [
		stats.get_role_name(),
		stats.get_level(),
		stats.get_xp(),
		stats.get_xp_for_next_level(),
		stats.get_available_skill_points()
	]
	header_btn.modulate = Color(0.75, 0.92, 1.0, 1.0)
	header_btn.pressed.connect(func() -> void:
		_start_menu_core.cycle_selected_character()
		_refresh_start_menu_ui()
	)
	_menu_content_vbox.add_child(header_btn)

	var items: Array[Dictionary] = _start_menu_core.get_skill_tree_view_items()
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var unlocked: bool = bool(item.get("unlocked", false))
		var can_unlock: bool = bool(item.get("can_unlock", false))
		var prefix: String = "▶ " if i == cursor else "   "
		var tag: String = "✓ Desbloqueado" if unlocked else ("✦ Disponible (%d SP)" % int(item.get("cost_sp", 1)) if can_unlock else "🔒 Bloqueado")

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s[%s T%d] %s  —  %s  (%s)" % [
			prefix,
			str(item.get("branch", "")),
			int(item.get("tier", 1)),
			str(item.get("title", "")),
			str(item.get("description", "")),
			tag
		]
		if unlocked:
			btn.modulate = Color(0.55, 1.0, 0.65, 1.0) if i != cursor else Color(0.80, 1.0, 0.72, 1.0)
		elif can_unlock:
			btn.modulate = Color(1.0, 0.92, 0.42, 1.0) if i == cursor else Color.WHITE
		else:
			btn.modulate = Color(0.60, 0.62, 0.68, 0.85) if i != cursor else Color(0.85, 0.85, 0.90, 1.0)

		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx)
			_start_menu_core.activate_current_selection()
			_refresh_start_menu_ui()
			_refresh_rof_hud()
		)
		_menu_content_vbox.add_child(btn)


func _populate_options_tab(cursor: int) -> void:
	if _start_menu_core == null:
		return

	var opts: Array[Dictionary] = [
		{
			"title": "Datos Técnicos (FPS)",
			"value": "Sí" if _start_menu_core.is_showing_debug_telemetry() else "No",
			"desc": "Muestra FPS y coordenadas arriba a la izquierda.",
			"active": _start_menu_core.is_showing_debug_telemetry()
		},
		{
			"title": "Nombres en el Mundo",
			"value": "Sí" if _start_menu_core.is_showing_world_labels() else "No",
			"desc": "Muestra textos flotantes sobre enemigos y objetos.",
			"active": _start_menu_core.is_showing_world_labels()
		},
		{
			"title": "Área de Espada",
			"value": "Sí" if _start_menu_core.is_showing_debug_hitbox() else "No",
			"desc": "Dibuja el alcance del golpe al atacar.",
			"active": _start_menu_core.is_showing_debug_hitbox()
		},
		{
			"title": "Animación Clásica DS",
			"value": "15 FPS" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS",
			"desc": "Estilo retro de Nintendo DS o animación fluida.",
			"active": _start_menu_core.is_stepped_15fps_enabled()
		},
		{
			"title": "Movimiento del Stick",
			"value": "Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones",
			"desc": "Caminar en cualquier ángulo o como cruceta clásica.",
			"active": _start_menu_core.is_free_360_movement_enabled()
		},
		{
			"title": "Dirección al Ir Arriba",
			"value": "Diagonal Sala" if _start_menu_core.is_camera_relative_axes_enabled() else "Sin Rotar",
			"desc": "Alinea el control con la inclinación del mapa.",
			"active": _start_menu_core.is_camera_relative_axes_enabled()
		},
		{
			"title": "Giro del Personaje",
			"value": "Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo",
			"desc": "Suaviza la rotación del héroe al cambiar de dirección.",
			"active": _start_menu_core.is_smooth_character_turn_enabled()
		},
		{
			"title": "Ajustar Cámara en Vivo",
			"value": "Habilitado" if _start_menu_core.is_camera_snap_enabled() else "Fija (-35° / 25°)",
			"desc": "Desbloquea mover el ángulo de cámara con Stick Der / Flechas.",
			"active": _start_menu_core.is_camera_snap_enabled()
		}
	]

	if _start_menu_core.is_camera_snap_enabled():
		var yaw_val: int = int(roundf(_camera_core.get_yaw_deg())) if _camera_core != null else -35
		var pitch_val: int = int(roundf(_camera_core.get_pitch_deg())) if _camera_core != null else 25
		opts.append({
			"title": "  ↳ Giro Horizontal (Yaw)",
			"value": "◀ %d° ▶" % yaw_val,
			"desc": "Cambia de 5° en 5° con Izquierda / Derecha.",
			"active": true
		})
		opts.append({
			"title": "  ↳ Inclinación Vertical (Pitch)",
			"value": "◀ %d° ▶" % pitch_val,
			"desc": "Cambia de 5° en 5° con Izquierda / Derecha.",
			"active": true
		})

	for i in range(opts.size()):
		var opt: Dictionary = opts[i]
		var on: bool = bool(opt["active"])
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		var prefix: String = "▶ " if i == cursor else "   "
		btn.text = "%s%s:  [%s]   —   %s" % [
			prefix,
			str(opt["title"]),
			str(opt["value"]),
			str(opt["desc"])
		]
		btn.modulate = Color(1.0, 0.92, 0.42, 1.0) if i == cursor else (Color(0.58, 0.98, 0.68, 1.0) if on else Color(0.82, 0.84, 0.90, 1.0))
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx)
			_start_menu_core.activate_current_selection()
			_apply_debug_preferences_from_menu()
			_refresh_start_menu_ui()
			_refresh_rof_hud()
		)
		_menu_content_vbox.add_child(btn)


func get_chronicle_prop() -> GodotChronicleProp:
	return _chronicle_prop


func get_camera() -> Camera3D:
	return _camera


func get_camera_core() -> FollowCameraCore:
	return _camera_core


func get_input_device() -> InputDeviceCore:
	return _input_device


func get_rof_hud_label() -> Label:
	return _rof_hud_label


func get_debug_hud_label() -> Label:
	return _hud_label


func get_current_pixel_scale() -> int:
	return 2


func get_start_menu_core() -> StartMenuCore:
	return _start_menu_core


func get_magic_visual_adapter() -> GodotMagicVisualAdapter:
	return _magic_visual_adapter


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
			"title": "Visibilidad del Glifo",
			"value": glyph_name,
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Tipo de Cámara",
			"value": _start_menu_core.get_camera_preset_name() if _start_menu_core != null else "NDS",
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
			"value": "15 FPS" if (_start_menu_core != null and _start_menu_core.is_stepped_15fps_enabled()) else "60 FPS",
			"is_action": false,
			"disabled": false
		},
		{
			"title": "Área de Espada (Hitbox)",
			"value": "Sí" if (_start_menu_core != null and _start_menu_core.is_showing_debug_hitbox()) else "No",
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
		}
	]

