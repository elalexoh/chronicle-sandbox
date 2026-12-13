@tool
class_name PocDungeonLevel
extends Node3D
## Controlador @tool de la Maqueta de Mazmorra PoC (4 Stages Cyclops enlazados por puertas y puzzles).
## Sigue el estándar level-creation-and-parity con GodotLevelGameplayBootstrap y GodotPuzzleOrchestrator.

const PATH_POC_DUNGEON_SEQ: String = "res://levels/poc_dungeon/poc_dungeon.tres"
const PATH_PLAYER_SCENE: String = "res://src/scenes/player/player_character.tscn"

@export_group("Fondo de Escena")
@export_enum("Color Sólido", "Cielo") var background_style: int = 0:
	set(value):
		background_style = value
		_apply_environment_settings()
@export var background_color: Color = Color(0.04, 0.04, 0.06, 1.0):
	set(value):
		background_color = value
		_apply_environment_settings()
@export var fog_enabled_in_scene: bool = false:
	set(value):
		fog_enabled_in_scene = value
		_apply_environment_settings()

@export_group("Materiales de Mazmorra (NDS)")
@export var floor_material: Material = preload("res://assets/materials/dungeon/mat_dungeon_floor.tres")
@export var ledge_material: Material = preload("res://assets/materials/dungeon/mat_dungeon_ledge.tres")

@export_group("Modo de Entorno (Dev / Prod)")
@export_enum("Auto (Por Export)", "Forzar Dev", "Forzar Prod (Demo)") var environment_mode: int = 0:
	set(value):
		environment_mode = clampi(value, 0, 2)
		if not Engine.is_editor_hint():
			_apply_environment_mode_override()

@onready var _subviewport_container: SubViewportContainer = get_node_or_null("SubViewportContainer") as SubViewportContainer
@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
@onready var _sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
@onready var _camera_adapter: GodotFollowCameraAdapter = get_node_or_null("FollowCamera") as GodotFollowCameraAdapter
@onready var _hub_return_portal: ReturnCrystalPortal = get_node_or_null("HubReturnPortal") as ReturnCrystalPortal

var _player: GodotPlayerController = null
var _arena_root: Node3D = null
var _clock_adapter: GodotClockAdapter = null
var _stage_map_reader: GodotStageMapReader = null
var _stage_loader: GodotStageLoader = null
var _stages: Array[StageDefinition] = []
var _current_stage_idx: int = 0
var _layout_config: ArenaLayoutConfig = null
var _builder_adapter: GodotArenaBuilderAdapter = null
var _arena_director: ArenaDirector = null
var _inventory_core: InventoryCore = null
var _bootstrap_gameplay: GodotLevelGameplayBootstrap = null
var _puzzle_orchestrator: GodotPuzzleOrchestrator = null

var _hud_layer: CanvasLayer = null
var _stage_info_label: Label = null
var _magic_hud_panel: PanelContainer = null
var _magic_hud_label: Label = null
var _transition_fade_rect: ColorRect = null
var _gate_tween: Tween = null
var _hud_pop_tween: Tween = null
var _last_magic_hud_text: String = ""
var _is_stage_transitioning: bool = false
var _stage_puzzle_states: Dictionary = {} ## stage_idx: int -> Dictionary
var _perimeter_walls_visible: bool = false
var _dialogue_core: DialogueCore = null
var _dialogue_ui: GodotDialogueFloatingUI = null
var _ending_banner_panel: PanelContainer = null
var _ending_dimmer_rect: ColorRect = null
var _ending_quit_button: Button = null
var _ending_tween: Tween = null
var _ending_input_ready: bool = false
var _ending_shown: bool = false
var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]


func _ready() -> void:
	_apply_environment_settings()
	if Engine.is_editor_hint():
		return
	_apply_environment_mode_override()
	if PlayerSessionCore.is_demo_mode() and not PlayerSessionCore.consume_skip_demo_title_once():
		_redirect_to_demo_title_if_needed.call_deferred()
		if get_tree() != null:
			return

	_clock_adapter = GodotClockAdapter.new()
	_stage_map_reader = GodotStageMapReader.new()
	_arena_root = get_node_or_null("ArenaGeometry") as Node3D
	if _arena_root == null:
		_arena_root = Node3D.new()
		_arena_root.name = "ArenaGeometry"
		add_child(_arena_root)
	_stage_loader = GodotStageLoader.new(_arena_root)

	if _stages.is_empty() and ResourceLoader.exists(PATH_POC_DUNGEON_SEQ):
		var seq: StageSequence = load(PATH_POC_DUNGEON_SEQ) as StageSequence
		if seq != null:
			_stages = _stage_map_reader.read_sequence(seq)

	if _stages.is_empty():
		push_error("PocDungeonLevel: No se pudieron cargar los stages de %s" % PATH_POC_DUNGEON_SEQ)
		return

	_current_stage_idx = 0
	_layout_config = ArenaLayoutConfig.new()
	_layout_config.apply_stage_definition(_get_current_definition(), false)

	_setup_hud()
	_setup_player()
	_setup_camera()

	_builder_adapter = GodotArenaBuilderAdapter.new(_arena_root, null, null, _layout_config)
	_arena_director = ArenaDirector.new(_layout_config, _builder_adapter, _clock_adapter)
	_arena_director.build_arena()
	_stage_loader.load_decor(_stage_map_reader.take_decor(0))
	_apply_dungeon_floor_materials()

	_setup_inventory_and_bootstrap()
	_setup_puzzle_orchestrator()
	_apply_stage_state(0, true)
	_play_entry_fade_in()


func _play_entry_fade_in() -> void:
	if not is_inside_tree() or _transition_fade_rect == null:
		return
	_transition_fade_rect.color = Color(0.02, 0.02, 0.04, 1.0)
	_transition_fade_rect.visible = true
	if _stage_info_label != null:
		_stage_info_label.modulate.a = 0.0
	if _magic_hud_panel != null:
		_magic_hud_panel.modulate.a = 0.0
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.acquire_ui_block(&"entry_fade")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_transition_fade_rect, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _stage_info_label != null:
		tw.tween_property(_stage_info_label, "modulate:a", 1.0, 0.32).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _magic_hud_panel != null:
		tw.tween_property(_magic_hud_panel, "modulate:a", 1.0, 0.32).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(_transition_fade_rect):
			_transition_fade_rect.visible = false
		if _bootstrap_gameplay != null and is_instance_valid(_bootstrap_gameplay):
			_bootstrap_gameplay.release_ui_block(&"entry_fade")
	)


func _setup_hud() -> void:
	_hud_layer = get_node_or_null("GameplayHud") as CanvasLayer
	if _hud_layer == null:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "GameplayHud"
		add_child(_hud_layer)

	_stage_info_label = Label.new()
	_stage_info_label.name = "StageInfoLabel"
	_stage_info_label.position = Vector2(18, 16)
	_stage_info_label.add_theme_font_size_override("font_size", 18)
	_stage_info_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 1.0))
	_stage_info_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.92))
	_stage_info_label.add_theme_constant_override("outline_size", 4)
	_hud_layer.add_child(_stage_info_label)

	var magic_panel := PanelContainer.new()
	magic_panel.name = "MagicHudPanel"
	_magic_hud_panel = magic_panel
	magic_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	magic_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	magic_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	magic_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	magic_panel.offset_left = -250.0
	magic_panel.offset_top = -78.0
	magic_panel.offset_right = -16.0
	magic_panel.offset_bottom = -14.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.78)
	style.border_color = Color(0.35, 0.45, 0.62, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	magic_panel.add_theme_stylebox_override("panel", style)
	_hud_layer.add_child(magic_panel)

	_magic_hud_label = Label.new()
	_magic_hud_label.name = "MagicHudLabel"
	_magic_hud_label.add_theme_font_size_override("font_size", 14)
	_magic_hud_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0, 1.0))
	magic_panel.add_child(_magic_hud_label)

	_transition_fade_rect = ColorRect.new()
	_transition_fade_rect.name = "StageTransitionFade"
	_transition_fade_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	_transition_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_fade_rect.visible = false
	_hud_layer.add_child(_transition_fade_rect)


func _setup_player() -> void:
	_player = get_node_or_null("PlayerCharacter") as GodotPlayerController
	if _player == null and ResourceLoader.exists(PATH_PLAYER_SCENE):
		var packed: PackedScene = load(PATH_PLAYER_SCENE) as PackedScene
		if packed != null:
			_player = packed.instantiate() as GodotPlayerController
			_player.name = "PlayerCharacter"
			add_child(_player)

	if _player != null:
		_player.setup(null, 1.4, 0.35)
		var session_path: String = PlayerSessionCore.get_active_model_path()
		if session_path != "":
			_player.switch_model(session_path)
		_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	var cam_node: Camera3D = find_child("MainCamera3D", true, false) as Camera3D
	if _camera_adapter != null and _player != null and cam_node != null:
		_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
		_camera_adapter.setup(_player, cam_node)
		_camera_adapter.snap_to_target(_player.global_position)


func _setup_inventory_and_bootstrap() -> void:
	_inventory_core = InventoryCore.new()
	NacarFountainCore.refill_element(_inventory_core, LootDropConfig.ITEM_MAGICITE_PYRA, 3)
	NacarFountainCore.refill_element(_inventory_core, LootDropConfig.ITEM_MAGICITE_CRIO, 3)
	NacarFountainCore.refill_element(_inventory_core, LootDropConfig.ITEM_MAGICITE_FULGOR, 3)

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "GodotLevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(
		self,
		_player,
		_camera_adapter,
		null,
		_inventory_core,
		_hud_layer,
		{
			"allow_party": true,
			"spawn_ally_in_scene": true,
			"allow_magic": true,
			"return_scene_path": PlayerSessionCore.SCENE_HUB,
			"allow_camera_shortcuts": true,
			"allow_sun_control": false,
			"allow_colorimetry_shortcuts": true,
			"sun_light_node": _sun_light,
			"world_environment_node": _world_env
		}
	)
	_bootstrap_gameplay.leader_changed.connect(_on_leader_changed)
	_bootstrap_gameplay.pause_state_changed.connect(_on_pause_state_changed)
	_bootstrap_gameplay.debug_mode_changed.connect(_on_debug_mode_changed)

	_dialogue_core = DialogueCore.new()
	_dialogue_ui = GodotDialogueFloatingUI.new()
	var cam_node: Camera3D = _camera_adapter.camera_node if _camera_adapter != null else null
	_dialogue_ui.setup(_dialogue_core, cam_node)
	_dialogue_ui.dialogue_session_ended.connect(func() -> void:
		if not _ending_shown and _current_stage_idx == _stages.size() - 1:
			_ending_shown = true
			_play_ending_sequence()
			return
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)
	if _hud_layer != null:
		_hud_layer.add_child(_dialogue_ui)
	else:
		add_child(_dialogue_ui)
	_bootstrap_gameplay.register_dialogue_ui(_dialogue_ui)
	_bootstrap_gameplay.play_bgm("bgm_dungeon")


func _setup_puzzle_orchestrator() -> void:
	_puzzle_orchestrator = GodotPuzzleOrchestrator.new()
	_puzzle_orchestrator.name = "GodotPuzzleOrchestrator"
	add_child(_puzzle_orchestrator)
	_puzzle_orchestrator.set_audio_director(_bootstrap_gameplay.get_audio_director())
	_puzzle_orchestrator.gate_output_changed.connect(_on_gate_output_changed)
	_puzzle_orchestrator.puzzle_summary_changed.connect(_on_puzzle_summary_changed)

	var magic_orch: GodotMagicSystemOrchestrator = _bootstrap_gameplay.get_magic_orchestrator() if _bootstrap_gameplay.has_method("get_magic_orchestrator") else find_child("GodotMagicSystemOrchestrator", true, false) as GodotMagicSystemOrchestrator
	if magic_orch != null:
		magic_orch.infinite_magicite_for_testing = false
		var caster: MagicCasterCore = magic_orch.get_magic_caster_core()
		if caster != null and caster.get_config() != null:
			caster.get_config().elemental_altar_enabled = false
	_puzzle_orchestrator.setup(_arena_root, _player, _inventory_core, magic_orch, null)


func _apply_stage_state(stage_idx: int, is_forward: bool) -> void:
	var def: StageDefinition = _get_current_definition()
	if def == null:
		return

	if _player != null:
		var spawn_pos: Vector3 = def.entry_spawn if is_forward else def.return_spawn
		_player.global_position = spawn_pos + Vector3(0.0, 0.15, 0.0)
		_player.velocity = Vector3.ZERO
		if _camera_adapter != null:
			_camera_adapter.snap_to_target(_player.global_position)

	var is_demo: bool = PlayerSessionCore.is_demo_mode()
	var stage_portal: ReturnCrystalPortal = _arena_root.find_child("HubReturnPortal", true, false) as ReturnCrystalPortal if _arena_root != null else null
	if stage_portal != null:
		stage_portal.set_portal_enabled(not is_demo)
		stage_portal.visible = not is_demo
	if _hub_return_portal != null:
		var enable_root_portal: bool = (not is_demo) and stage_idx == 0 and stage_portal == null
		_hub_return_portal.set_portal_enabled(enable_root_portal)
		_hub_return_portal.visible = enable_root_portal

	if _puzzle_orchestrator != null:
		_puzzle_orchestrator.set_arena_layout_config(_layout_config)
		_puzzle_orchestrator.refresh_stage_elements()
		for carry_def in def.carryable_spawns:
			var kind_str: String = str(carry_def.get("kind", LiftCarryConfig.KIND_BARREL))
			var id_str: String = str(carry_def.get("id", "carry_item"))
			var name_str: String = str(carry_def.get("display_name", "Objeto"))
			var pos_v: Vector3 = carry_def.get("position", Vector3.ZERO)
			var ent := CarryableEntityCore.new(id_str, name_str, kind_str, pos_v)
			_puzzle_orchestrator.register_carryable(ent, pos_v)

		if _stage_puzzle_states.has(stage_idx):
			_puzzle_orchestrator.import_stage_state(_stage_puzzle_states[stage_idx] as Dictionary)

		var north_open: bool = _puzzle_orchestrator.is_output_open("north_gate")
		_apply_north_gate_visual(north_open)
		_apply_optional_chest_visual(_puzzle_orchestrator.is_output_open("optional_chest"))
	if _bootstrap_gameplay != null:
		var push_orch: GodotPushBoxOrchestrator = _bootstrap_gameplay.get("_push_box_orchestrator") as GodotPushBoxOrchestrator
		if push_orch != null:
			push_orch.set_audio_director(_bootstrap_gameplay.get_audio_director())
			push_orch.refresh_scene_elements()
	_ensure_reset_boxes_tile_visual()
	_ensure_south_gate_visual(def)
	_wire_stage_npcs()
	StageMapRoot.set_node_perimeter_walls_visible(_arena_root, _perimeter_walls_visible)

	if _bootstrap_gameplay != null:
		if stage_idx == _stages.size() - 1:
			_bootstrap_gameplay.fade_out_bgm(1.8)
		elif not _ending_shown:
			_bootstrap_gameplay.play_bgm("bgm_dungeon")

	_update_stage_banner("")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player == null or _stages.is_empty():
		return
	if _bootstrap_gameplay != null and _bootstrap_gameplay.is_ui_blocked():
		return

	if _puzzle_orchestrator != null:
		_puzzle_orchestrator.set_external_combat_suppress(_is_player_near_open_chest())

	if _camera_adapter != null:
		_camera_adapter.step(delta, _player.global_position)

	if _bootstrap_gameplay != null:
		var magic_orch: GodotMagicSystemOrchestrator = _bootstrap_gameplay.get_magic_orchestrator()
		if magic_orch != null:
			var empty_targets: Array[CombatTargetCore] = []
			var is_carrying: bool = _puzzle_orchestrator != null and _puzzle_orchestrator.is_carrying()
			magic_orch.step_for_player(_player, delta, _inventory_core, null, empty_targets, false, is_carrying)

	if not _is_stage_transitioning:
		_check_gate_transitions()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.step_frame(delta)
	_update_magic_hud()


func _update_magic_hud() -> void:
	if _magic_hud_label == null or _inventory_core == null:
		return
	var selected_id: String = LootDropConfig.ITEM_MAGICITE_PYRA
	var selected_name: String = "Pyra"
	var selected_count: int = _inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_PYRA)
	var is_stacking: bool = false
	if _bootstrap_gameplay != null:
		var magic_orch: GodotMagicSystemOrchestrator = _bootstrap_gameplay.get_magic_orchestrator()
		if magic_orch != null:
			var caster: MagicCasterCore = magic_orch.get_magic_caster_core()
			if caster != null:
				selected_id = caster.get_selected_magicite_id()
				selected_name = caster.get_selected_magicite_name()
				selected_count = _inventory_core.get_magicite_count(selected_id)
				is_stacking = caster.is_channeling() and caster.get_locked_rings().size() >= 1

	var hud_col: Color = GodotMagicVisualAdapter.resolve_fusion_color() if is_stacking else GodotMagicVisualAdapter.resolve_element_color(selected_id)
	_magic_hud_label.add_theme_color_override("font_color", hud_col.lightened(0.20))

	var pyra_c: int = _inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_PYRA)
	var crio_c: int = _inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_CRIO)
	var fulgor_c: int = _inventory_core.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FULGOR)
	var total_c: int = _inventory_core.get_total_magicite_count()
	var cycle_prompt: String = InputDeviceCore.get_shared().get_prompt("cycle_magic")
	var next_text: String = "▶ [%s] %s (%d)\nPyra:%d  Crio:%d  Fulgor:%d  [%d/10]" % [
		cycle_prompt, selected_name, selected_count, pyra_c, crio_c, fulgor_c, total_c
	]
	if next_text != _last_magic_hud_text:
		_last_magic_hud_text = next_text
		_magic_hud_label.text = next_text


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if _ending_banner_panel != null and _ending_banner_panel.visible:
		if _handle_ending_banner_input(event):
			var vp_end := get_viewport()
			if vp_end != null:
				vp_end.set_input_as_handled()
			return
	if _dialogue_ui != null and _dialogue_ui.handle_input(event):
		var vp_dlg := get_viewport()
		if vp_dlg != null:
			vp_dlg.set_input_as_handled()
		return
	if _is_prop_interact_event(event):
		if _try_interact_stage_props():
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			return
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.handle_unhandled_input(event)


func _is_prop_interact_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		return key_ev.pressed and not key_ev.echo and key_ev.keycode in [KEY_E, KEY_J]
	if event is InputEventMouseButton:
		var mb_ev := event as InputEventMouseButton
		return mb_ev.pressed and mb_ev.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventJoypadButton:
		var joy_ev := event as InputEventJoypadButton
		return joy_ev.pressed and not joy_ev.is_echo() and joy_ev.button_index in [
			JOY_BUTTON_RIGHT_SHOULDER,
			JOY_BUTTON_Y,
			JOY_BUTTON_B
		]
	return false


func _check_gate_transitions() -> void:
	var def: StageDefinition = _get_current_definition()
	if def == null:
		return
	var p_pos: Vector3 = _player.global_position

	## Puerta Norte -> siguiente stage
	if def.has_north_gate and _puzzle_orchestrator != null and _puzzle_orchestrator.is_output_open("north_gate"):
		var n_pos: Vector3 = def.north_gate.get("position", Vector3.ZERO)
		var n_gap: float = float(def.north_gate.get("gap_width", StageDefinition.DEFAULT_GATE_GAP_WIDTH))
		var dist_n: float = Vector2(p_pos.x - n_pos.x, p_pos.z - n_pos.z).length()
		if dist_n <= (n_gap * 0.5 + 0.35) and (_current_stage_idx + 1) < _stages.size():
			_transition_to_stage(_current_stage_idx + 1, true)
			return

	## Puerta Sur -> stage anterior
	if def.has_south_gate and _current_stage_idx > 0:
		var s_pos: Vector3 = def.south_gate.get("position", Vector3.ZERO)
		var s_gap: float = float(def.south_gate.get("gap_width", StageDefinition.DEFAULT_GATE_GAP_WIDTH))
		var dist_s: float = Vector2(p_pos.x - s_pos.x, p_pos.z - s_pos.z).length()
		if dist_s <= (s_gap * 0.5 + 0.35):
			_transition_to_stage(_current_stage_idx - 1, false)
			return


func _transition_to_stage(next_idx: int, is_forward: bool) -> void:
	_is_stage_transitioning = true
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.acquire_ui_block(&"stage_transition")
		_bootstrap_gameplay.play_sfx("sfx_portal_enter")
	if _player != null:
		_player.velocity = Vector3.ZERO
	if is_inside_tree() and _transition_fade_rect != null:
		_transition_fade_rect.visible = true
		_transition_fade_rect.color.a = 0.0
		var tw_out := create_tween()
		tw_out.tween_property(_transition_fade_rect, "color:a", 1.0, 0.16)
		await tw_out.finished
	if _puzzle_orchestrator != null:
		_stage_puzzle_states[_current_stage_idx] = _puzzle_orchestrator.export_stage_state()
	_current_stage_idx = clampi(next_idx, 0, maxi(0, _stages.size() - 1))
	var next_def: StageDefinition = _get_current_definition()
	_layout_config.apply_stage_definition(next_def, false)
	_arena_director.build_arena()
	_stage_loader.load_decor(_stage_map_reader.take_decor(_current_stage_idx))
	_apply_dungeon_floor_materials()
	_apply_stage_state(_current_stage_idx, is_forward)
	if is_inside_tree() and _transition_fade_rect != null:
		var tw_in := create_tween()
		tw_in.tween_property(_transition_fade_rect, "color:a", 0.0, 0.16)
		await tw_in.finished
		if is_instance_valid(_transition_fade_rect):
			_transition_fade_rect.visible = false
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.release_ui_block(&"stage_transition")
	_is_stage_transitioning = false


func _get_current_definition() -> StageDefinition:
	if _current_stage_idx >= 0 and _current_stage_idx < _stages.size():
		return _stages[_current_stage_idx]
	return null


func _on_gate_output_changed(output_id: String, is_open: bool) -> void:
	if output_id == "north_gate":
		_apply_north_gate_visual(is_open)
	elif output_id == "optional_chest":
		_apply_optional_chest_visual(is_open)


func _apply_north_gate_visual(is_open: bool) -> void:
	if _builder_adapter != null and _builder_adapter.has_method("set_north_gate_open"):
		_builder_adapter.set_north_gate_open(is_open)
	if _arena_root == null:
		return
	var def: StageDefinition = _get_current_definition()
	var gate_node: Node3D = _arena_root.get_node_or_null("PocNorthGateVisual") as Node3D
	if def == null or not def.has_north_gate:
		if gate_node != null:
			gate_node.visible = false
			var col_off: CollisionShape3D = gate_node.get_node_or_null("BarrierBody/CollisionShape3D") as CollisionShape3D
			if col_off != null:
				col_off.disabled = true
		return
	var n_pos: Vector3 = def.north_gate.get("position", Vector3(0.0, 0.0, -4.9))
	var n_gap: float = float(def.north_gate.get("gap_width", 1.8))
	if gate_node == null:
		gate_node = _create_gate_visual_node("PocNorthGateVisual", n_gap)
		_arena_root.add_child(gate_node)
	gate_node.visible = true
	gate_node.position = n_pos

	var barrier_mesh: MeshInstance3D = gate_node.get_node_or_null("BarrierMesh") as MeshInstance3D
	var barrier_col: CollisionShape3D = gate_node.get_node_or_null("BarrierBody/CollisionShape3D") as CollisionShape3D
	var lbl: Label3D = gate_node.get_node_or_null("GateLabel") as Label3D
	if barrier_col != null:
		barrier_col.disabled = is_open
	if barrier_mesh != null:
		if is_open:
			if barrier_mesh.visible and is_inside_tree():
				if _gate_tween != null and _gate_tween.is_valid():
					_gate_tween.kill()
				if _camera_adapter != null:
					_camera_adapter.trigger_shake(0.08, 0.16)
				_gate_tween = create_tween()
				_gate_tween.set_parallel(true)
				_gate_tween.tween_property(barrier_mesh, "scale:y", 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				_gate_tween.tween_property(barrier_mesh, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_gate_tween.chain().tween_callback(func() -> void:
					if is_instance_valid(barrier_mesh):
						barrier_mesh.visible = false
						barrier_mesh.scale = Vector3.ONE
						barrier_mesh.position.y = 1.1
				)
			else:
				barrier_mesh.visible = false
		else:
			if _gate_tween != null and _gate_tween.is_valid():
				_gate_tween.kill()
			barrier_mesh.scale = Vector3.ONE
			barrier_mesh.position.y = 1.1
			barrier_mesh.visible = true
	if lbl != null:
		if _current_stage_idx == _stages.size() - 1:
			lbl.text = "FIN DE MAQUETA\n[ARENA WYVERN PRÓXIMAMENTE]"
			lbl.modulate = Color(0.95, 0.82, 0.35, 1.0)
		else:
			lbl.text = "PUERTA NORTE\n[ABIERTA]" if is_open else "PUERTA NORTE\n[CERRADA]"
			lbl.modulate = Color(0.35, 1.0, 0.55, 1.0) if is_open else Color(1.0, 0.35, 0.35, 1.0)


func _ensure_south_gate_visual(def: StageDefinition) -> void:
	if _arena_root == null:
		return
	var existing: Node3D = _arena_root.get_node_or_null("PocSouthGateVisual") as Node3D
	if def == null or not def.has_south_gate:
		if existing != null:
			existing.visible = false
		return
	if existing == null:
		var s_gap: float = float(def.south_gate.get("gap_width", 1.8))
		existing = _create_gate_visual_node("PocSouthGateVisual", s_gap)
		_arena_root.add_child(existing)
	existing.visible = true
	existing.position = def.south_gate.get("position", Vector3(0.0, 0.0, 4.9))
	var barrier_mesh: MeshInstance3D = existing.get_node_or_null("BarrierMesh") as MeshInstance3D
	var barrier_col: CollisionShape3D = existing.get_node_or_null("BarrierBody/CollisionShape3D") as CollisionShape3D
	var lbl: Label3D = existing.get_node_or_null("GateLabel") as Label3D
	if barrier_mesh != null:
		barrier_mesh.visible = false
	if barrier_col != null:
		barrier_col.disabled = true
	if lbl != null:
		lbl.text = "PUERTA SUR\n[REGRESO]"
		lbl.modulate = Color(0.55, 0.85, 1.0, 1.0)


func _create_gate_visual_node(node_name: String, gap_width: float) -> Node3D:
	var root := Node3D.new()
	root.name = node_name

	var mat_frame := StandardMaterial3D.new()
	mat_frame.albedo_color = Color(0.35, 0.38, 0.44, 1.0)
	mat_frame.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX

	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3(0.45, 2.6, 0.45)
	for side_sign in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = pillar_mesh
		p.material_override = mat_frame
		p.position = Vector3(side_sign * (gap_width * 0.5 + 0.25), 1.3, 0.0)
		root.add_child(p)

	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(gap_width + 0.95, 0.4, 0.5)
	var beam := MeshInstance3D.new()
	beam.mesh = beam_mesh
	beam.material_override = mat_frame
	beam.position = Vector3(0.0, 2.6, 0.0)
	root.add_child(beam)

	var mat_barrier := StandardMaterial3D.new()
	mat_barrier.albedo_color = Color(0.9, 0.22, 0.22, 0.72)
	mat_barrier.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_barrier.emission_enabled = true
	mat_barrier.emission = Color(0.85, 0.18, 0.18, 1.0)
	var barrier_mesh := MeshInstance3D.new()
	barrier_mesh.name = "BarrierMesh"
	var b_box := BoxMesh.new()
	b_box.size = Vector3(gap_width, 2.2, 0.25)
	barrier_mesh.mesh = b_box
	barrier_mesh.material_override = mat_barrier
	barrier_mesh.position = Vector3(0.0, 1.1, 0.0)
	root.add_child(barrier_mesh)

	var body := StaticBody3D.new()
	body.name = "BarrierBody"
	root.add_child(body)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var col_box := BoxShape3D.new()
	col_box.size = Vector3(gap_width, 2.2, 0.35)
	col.shape = col_box
	col.position = Vector3(0.0, 1.1, 0.0)
	body.add_child(col)

	var lbl := Label3D.new()
	lbl.name = "GateLabel"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lbl.pixel_size = 0.005
	lbl.font_size = 22
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, 3.25, 0.0)
	root.add_child(lbl)

	return root


func _apply_optional_chest_visual(is_open: bool) -> void:
	if _arena_root == null:
		return
	var chest: Node3D = _arena_root.find_child("OptionalChest", true, false) as Node3D
	if chest != null:
		var lbl: Label3D = chest.get_node_or_null("DebugLabel") as Label3D
		if lbl != null:
			if bool(chest.get_meta("looted", false)):
				lbl.text = "Cofre Opcional\n[ABIERTO]"
				lbl.modulate = Color(0.65, 0.85, 0.95, 1.0)
			else:
				var open_prompt: String = InputDeviceCore.get_shared().format_action_prompt("interact", "ABRIR")
				lbl.text = "Cofre Opcional\n(%s)" % open_prompt if is_open else "Cofre Opcional\n(CERRADO)"
				lbl.modulate = Color(0.45, 1.0, 0.55, 1.0) if is_open else Color(0.95, 0.85, 0.45, 1.0)


func _ensure_reset_boxes_tile_visual() -> void:
	if _arena_root == null:
		return
	var reset_pt: Node3D = _arena_root.find_child("ResetBoxesPoint", true, false) as Node3D
	if reset_pt == null:
		return
	var tile_mesh: MeshInstance3D = reset_pt.get_node_or_null("ResetTileMesh") as MeshInstance3D
	if tile_mesh == null:
		tile_mesh = MeshInstance3D.new()
		tile_mesh.name = "ResetTileMesh"
		var box := BoxMesh.new()
		box.size = Vector3(1.35, 0.10, 1.35)
		tile_mesh.mesh = box
		tile_mesh.position = Vector3(0.0, 0.05, 0.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.albedo_color = Color(0.28, 0.56, 0.88, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.10, 0.25, 0.45, 1.0)
		tile_mesh.material_override = mat
		reset_pt.add_child(tile_mesh)

	var lbl: Label3D = reset_pt.get_node_or_null("DebugLabel") as Label3D
	if lbl == null:
		lbl = Label3D.new()
		lbl.name = "DebugLabel"
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		lbl.pixel_size = 0.005
		lbl.font_size = 22
		lbl.outline_size = 6
		reset_pt.add_child(lbl)
	lbl.position = Vector3(0.0, 0.75, 0.0)
	lbl.text = InputDeviceCore.get_shared().format_action_prompt("interact", "Reiniciar cajas")
	lbl.modulate = Color(0.55, 0.85, 1.0, 1.0)


func _is_player_near_open_chest() -> bool:
	if _player == null or _arena_root == null or _puzzle_orchestrator == null:
		return false
	if not _puzzle_orchestrator.is_output_open("optional_chest"):
		return false
	var chest: Node3D = _arena_root.find_child("OptionalChest", true, false) as Node3D
	if chest == null or bool(chest.get_meta("looted", false)):
		return false
	var p_pos: Vector3 = _player.global_position
	return Vector2(p_pos.x - chest.global_position.x, p_pos.z - chest.global_position.z).length() <= 1.65


func _try_interact_stage_props() -> bool:
	if _player == null or _arena_root == null:
		return false
	if _player.has_method("is_push_box_active") and _player.is_push_box_active():
		return false
	var p_pos: Vector3 = _player.global_position

	if _puzzle_orchestrator != null and _puzzle_orchestrator.try_interact_fountains(p_pos) > 0:
		_pop_magic_hud()
		return true

	var reset_pt: Node3D = _arena_root.find_child("ResetBoxesPoint", true, false) as Node3D
	if reset_pt != null and Vector2(p_pos.x - reset_pt.global_position.x, p_pos.z - reset_pt.global_position.z).length() <= 1.05:
		if _bootstrap_gameplay != null:
			var push_orch: GodotPushBoxOrchestrator = _bootstrap_gameplay.get("_push_box_orchestrator") as GodotPushBoxOrchestrator
			if push_orch != null:
				push_orch.reset_all_boxes()
				return true

	var chest: Node3D = _arena_root.find_child("OptionalChest", true, false) as Node3D
	if chest != null and _puzzle_orchestrator != null and _puzzle_orchestrator.is_output_open("optional_chest"):
		if Vector2(p_pos.x - chest.global_position.x, p_pos.z - chest.global_position.z).length() <= 1.65:
			var already_looted: bool = bool(chest.get_meta("looted", false))
			chest.set_meta("looted", true)
			if not already_looted:
				_trigger_chest_open_juice(chest)
			if _bootstrap_gameplay != null:
				_bootstrap_gameplay.play_sfx("sfx_loot_pickup")
			_apply_optional_chest_visual(true)
			return true
	return false


func _pop_magic_hud() -> void:
	if _magic_hud_panel == null or not is_inside_tree():
		return
	if _hud_pop_tween != null and _hud_pop_tween.is_valid():
		_hud_pop_tween.kill()
	_magic_hud_panel.pivot_offset = _magic_hud_panel.size * 0.5
	_magic_hud_panel.scale = Vector2(1.14, 1.14)
	_hud_pop_tween = create_tween()
	_hud_pop_tween.tween_property(_magic_hud_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _trigger_chest_open_juice(chest: Node3D) -> void:
	if chest == null or not is_instance_valid(chest) or not is_inside_tree():
		return
	chest.scale = Vector3(1.25, 0.78, 1.25)
	var tw := chest.create_tween()
	tw.tween_property(chest, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lid := chest.find_child("ChestLid", true, false) as Node3D
	if lid != null:
		var lid_tw := lid.create_tween()
		lid_tw.tween_property(lid, "rotation_degrees:x", -90.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = 18
	p.lifetime = 0.72
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 42.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.8
	p.gravity = Vector3(0.0, -6.5, 0.0)
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.16
	var m := CylinderMesh.new()
	m.top_radius = 0.55
	m.bottom_radius = 0.55
	m.height = 0.18
	m.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.albedo_color = Color(0.88, 0.92, 0.98, 1.0)
	mat.emission = Color(0.65, 0.75, 0.90, 1.0)
	m.material = mat
	p.mesh = m
	p.position = Vector3(0.0, 0.52, 0.0)
	chest.add_child(p)
	p.emitting = true


func _on_debug_mode_changed(enabled: bool) -> void:
	_perimeter_walls_visible = enabled
	StageMapRoot.set_node_perimeter_walls_visible(_arena_root, _perimeter_walls_visible)


func _wire_stage_npcs() -> void:
	if _arena_root == null:
		return
	for node in _arena_root.find_children("*", "", true, false):
		if node is GodotNpcInteractable:
			var npc := node as GodotNpcInteractable
			if not npc.interaction_started.is_connected(_on_stage_npc_interaction_started):
				npc.interaction_started.connect(_on_stage_npc_interaction_started)


func _on_stage_npc_interaction_started(target_npc: GodotNpcInteractable) -> void:
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.play_sfx("sfx_dialogue_blip")
	if _player != null:
		_player.combat_enabled = false
		_player.enable_auto_physics_step(false)
		_player.velocity = Vector3.ZERO
	if _dialogue_ui != null:
		_dialogue_ui.start_npc_dialogue(target_npc)


func _play_ending_sequence() -> void:
	_ending_input_ready = false
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.acquire_ui_block(&"ending_banner")
	if _player != null:
		_player.velocity = Vector3.ZERO
	_trigger_cake_celebration_juice()
	if is_inside_tree():
		var tree: SceneTree = get_tree()
		if tree != null:
			await tree.create_timer(0.24).timeout
	if not is_instance_valid(self):
		return
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.play_sfx("sfx_pedestal_unlock")
		_bootstrap_gameplay.play_bgm("bgm_ending_jingle")
	_show_thank_you_banner()


func _trigger_cake_celebration_juice() -> void:
	if _arena_root == null or not is_inside_tree():
		return
	var cake_node: Node3D = _arena_root.find_child("TORTA", true, false) as Node3D
	if cake_node == null or not is_instance_valid(cake_node):
		return
	cake_node.scale = Vector3(1.18, 0.86, 1.18)
	var tw := cake_node.create_tween()
	tw.tween_property(cake_node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = 20
	p.lifetime = 0.85
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 48.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0.0, -5.0, 0.0)
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.14
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.albedo_color = Color(1.0, 0.92, 0.48, 1.0)
	mat.emission = Color(1.0, 0.82, 0.30, 1.0)
	m.material = mat
	p.mesh = m
	p.position = Vector3(0.0, 0.55, 0.0)
	cake_node.add_child(p)
	p.emitting = true


func _show_thank_you_banner() -> void:
	if _hud_layer == null:
		return
	if _ending_dimmer_rect == null:
		_ending_dimmer_rect = ColorRect.new()
		_ending_dimmer_rect.name = "EndingDimmerRect"
		_ending_dimmer_rect.color = Color(0.02, 0.03, 0.06, 0.0)
		_ending_dimmer_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ending_dimmer_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hud_layer.add_child(_ending_dimmer_rect)

	if _ending_banner_panel == null:
		_ending_banner_panel = PanelContainer.new()
		_ending_banner_panel.name = "ThankYouBannerPanel"
		_ending_banner_panel.set_anchors_preset(Control.PRESET_CENTER)
		_ending_banner_panel.custom_minimum_size = Vector2(460.0, 200.0)
		_ending_banner_panel.offset_left = -230.0
		_ending_banner_panel.offset_top = -100.0
		_ending_banner_panel.offset_right = 230.0
		_ending_banner_panel.offset_bottom = 100.0

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.10, 0.16, 0.94)
		style.border_color = Color(0.95, 0.85, 0.45, 0.98)
		style.set_border_width_all(3)
		style.set_corner_radius_all(8)
		style.content_margin_left = 24.0
		style.content_margin_right = 24.0
		style.content_margin_top = 20.0
		style.content_margin_bottom = 20.0
		_ending_banner_panel.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 12)
		_ending_banner_panel.add_child(vbox)

		var title_lbl := Label.new()
		title_lbl.name = "ThankYouTitleLabel"
		title_lbl.text = "¡Gracias por jugar!"
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_font_size_override("font_size", 28)
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.58, 1.0))
		title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08, 0.95))
		title_lbl.add_theme_constant_override("outline_size", 4)
		vbox.add_child(title_lbl)

		var hint_lbl := Label.new()
		hint_lbl.name = "ThankYouHintLabel"
		hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_lbl.add_theme_font_size_override("font_size", 14)
		hint_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
		vbox.add_child(hint_lbl)

		_ending_quit_button = Button.new()
		_ending_quit_button.name = "ThankYouQuitButton"
		_ending_quit_button.text = "Volver al menú inicial"
		_ending_quit_button.custom_minimum_size = Vector2(230.0, 38.0)
		_ending_quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_ending_quit_button.pressed.connect(_return_to_demo_title)
		vbox.add_child(_ending_quit_button)

		_hud_layer.add_child(_ending_banner_panel)

	var is_demo_end: bool = PlayerSessionCore.is_demo_mode()
	var hint_node: Label = _ending_banner_panel.find_child("ThankYouHintLabel", true, false) as Label
	if hint_node != null:
		if is_demo_end:
			hint_node.text = "Completaste la demo técnica."
		else:
			hint_node.text = "Completaste la maqueta de CoralBone.\n[Enter / Espacio] Volver al Hub   |   [Esc] Seguir aquí"
		hint_node.modulate.a = 0.0
	if _ending_quit_button != null:
		_ending_quit_button.visible = is_demo_end
		_ending_quit_button.modulate.a = 0.0
		_ending_quit_button.disabled = true

	if _ending_dimmer_rect != null:
		_ending_dimmer_rect.visible = true
		_ending_dimmer_rect.color.a = 0.0
	_ending_banner_panel.visible = true
	_ending_banner_panel.pivot_offset = _ending_banner_panel.custom_minimum_size * 0.5
	_ending_banner_panel.scale = Vector2(0.84, 0.84)
	_ending_banner_panel.modulate.a = 0.0
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.acquire_ui_block(&"ending_banner")

	if is_inside_tree():
		if _ending_tween != null and _ending_tween.is_valid():
			_ending_tween.kill()
		_ending_tween = create_tween()
		_ending_tween.set_parallel(true)
		if _ending_dimmer_rect != null:
			_ending_tween.tween_property(_ending_dimmer_rect, "color:a", 0.55, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_ending_tween.tween_property(_ending_banner_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_ending_tween.tween_property(_ending_banner_panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_ending_tween.chain().tween_interval(0.10)
		var sub_tw := _ending_tween.chain()
		sub_tw.set_parallel(true)
		if hint_node != null:
			sub_tw.tween_property(hint_node, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if is_demo_end and _ending_quit_button != null:
			sub_tw.tween_property(_ending_quit_button, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_ending_tween.chain().tween_callback(func() -> void:
			_ending_input_ready = true
			if PlayerSessionCore.is_demo_mode() and _ending_quit_button != null and is_instance_valid(_ending_quit_button):
				_ending_quit_button.disabled = false
				_ending_quit_button.grab_focus()
		)
	else:
		_ending_banner_panel.scale = Vector2.ONE
		_ending_banner_panel.modulate.a = 1.0
		if hint_node != null:
			hint_node.modulate.a = 1.0
		if is_demo_end and _ending_quit_button != null:
			_ending_quit_button.modulate.a = 1.0
			_ending_quit_button.disabled = false
			_ending_quit_button.grab_focus()
		_ending_input_ready = true


func _handle_ending_banner_input(event: InputEvent) -> bool:
	if not _ending_input_ready:
		return true
	var confirm_pressed: bool = false
	var cancel_pressed: bool = false
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			confirm_pressed = k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
			cancel_pressed = k.keycode in [KEY_ESCAPE, KEY_BACKSPACE]
	elif event is InputEventJoypadButton:
		var j := event as InputEventJoypadButton
		if j.pressed and not j.is_echo():
			confirm_pressed = j.button_index == JOY_BUTTON_A
			cancel_pressed = j.button_index == JOY_BUTTON_B

	if PlayerSessionCore.is_demo_mode():
		if confirm_pressed:
			_return_to_demo_title()
		return true

	if confirm_pressed:
		_ending_banner_panel.visible = false
		if _ending_dimmer_rect != null:
			_ending_dimmer_rect.visible = false
		if _bootstrap_gameplay != null:
			_bootstrap_gameplay.release_ui_block(&"ending_banner")
			_bootstrap_gameplay.transition_to(PlayerSessionCore.SCENE_HUB)
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
		return true
	if cancel_pressed:
		_ending_banner_panel.visible = false
		if _ending_dimmer_rect != null:
			_ending_dimmer_rect.visible = false
		if _bootstrap_gameplay != null:
			_bootstrap_gameplay.release_ui_block(&"ending_banner")
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
		return true
	return false


func _on_puzzle_summary_changed(summary_text: String) -> void:
	_update_stage_banner(summary_text)


func _update_stage_banner(summary_text: String) -> void:
	if _stage_info_label == null or _stages.is_empty():
		return
	var def: StageDefinition = _get_current_definition()
	if def == null:
		return
	var dynamic_title: String = StageDefinition.format_dynamic_stage_title(def.title, _current_stage_idx, _stages.size())
	var text: String = "%s\n%s" % [dynamic_title, def.objective_text]
	if summary_text != "":
		text += "\n[%s]" % summary_text
	_stage_info_label.text = text


func _on_leader_changed(_new_id: String, new_leader: GodotPlayerController) -> void:
	_player = new_leader
	if _puzzle_orchestrator != null:
		_puzzle_orchestrator.rebind_player(_player)


func _on_pause_state_changed(is_open: bool) -> void:
	if _player != null:
		_player.enable_auto_physics_step(not is_open)


func _return_to_demo_title() -> void:
	if _ending_banner_panel != null:
		_ending_banner_panel.visible = false
	if _ending_dimmer_rect != null:
		_ending_dimmer_rect.visible = false
	if _bootstrap_gameplay != null:
		_bootstrap_gameplay.release_ui_block(&"ending_banner")
		_bootstrap_gameplay.transition_to("res://src/scenes/demo_title_screen.tscn")
	elif is_inside_tree():
		get_tree().change_scene_to_file("res://src/scenes/demo_title_screen.tscn")


func _redirect_to_demo_title_if_needed() -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene == self:
		tree.change_scene_to_file("res://src/scenes/demo_title_screen.tscn")


func _apply_environment_mode_override() -> void:
	match environment_mode:
		1:
			PlayerSessionCore.set_demo_mode_override(0)
		2:
			PlayerSessionCore.set_demo_mode_override(1)
		_:
			PlayerSessionCore.set_demo_mode_override(-1)


func _apply_environment_settings() -> void:
	if _world_env == null:
		_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.background_mode = Environment.BG_SKY if background_style == 1 else Environment.BG_COLOR
		_world_env.environment.background_color = background_color
		_world_env.environment.fog_enabled = fog_enabled_in_scene


func _apply_dungeon_floor_materials() -> void:
	if _arena_root == null or not is_instance_valid(_arena_root):
		return
	for node in _arena_root.find_children("*", "", true, false):
		if node is CyclopsBlock:
			var blk := node as CyclopsBlock
			var is_floor: bool = blk.name.contains("Floor") or blk.name == "Block_0"
			var target_mat: Material = floor_material if is_floor else ledge_material
			if target_mat == null:
				continue
			blk.materials = [target_mat]
			for child in blk.find_children("*", "MeshInstance3D", true, false):
				var mi := child as MeshInstance3D
				if mi != null:
					mi.material_override = target_mat
		elif node is MeshInstance3D and node.name == "FloorMesh":
			var floor_mi := node as MeshInstance3D
			if floor_material != null:
				floor_mi.material_override = floor_material
