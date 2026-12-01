@tool
class_name PocSandbox
extends Node3D
## Dedicated Cyclops Test Sandbox (Spec 120).
## Tests all PoC mechanics in one place using ONLY Cyclops geometry and existing 3D models:
## Zone 1 (Aldea/NPCs), Zone 2 (Puzzles & Carryables), Zone 3 (Combat & Bestiary), Zone 4 (Boss Arena).

const PATH_HUB_SCENE: String = "res://levels/hub/hub_level.tscn"
const PATH_CYCLOPS_MAT: String = "res://addons/cyclops_level_builder/materials/grid.tres"

@export_group("Player & Party")
@export var player_node: GodotPlayerController
@export var spawn_ally_in_scene: bool = true

@export_group("Sandbox Zones")
@export var show_zone_labels: bool = true:
	set(v):
		show_zone_labels = v
		_sync_zone_labels_visibility()

@export var boss_enabled: bool = true

@onready var _cyclops_root: Node3D = get_node_or_null("CyclopsGeometry") as Node3D
@onready var _stage_map_root: StageMapRoot = get_node_or_null("StageMapRoot") as StageMapRoot
@onready var _camera: Camera3D = get_node_or_null("Camera3D") as Camera3D
@onready var _perf_label: Label = get_node_or_null("DebugHud/MarginContainer/VBoxContainer/PerfLabel") as Label
@onready var _footer_label: Label = get_node_or_null("DebugHud/MarginContainer/VBoxContainer/FooterLabel") as Label

var _arena_root: Node3D
var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _camera_core: FollowCameraCore
var _perf_monitor: PerformanceMonitorCore
var _input_device: InputDeviceCore
var _screen_transition: GodotScreenTransitionAdapter
var _hub_return_portal: ReturnCrystalPortal
var _hud_accum_sec: float = 0.0

var _layout_config: ArenaLayoutConfig
var _combat_arena_adapter: GodotCombatArenaAdapter
var _combat_resolver: CombatResolverCore
var _loot_config: LootDropConfig
var _inventory_core: InventoryCore
var _loot_system: LootSystemCore
var _lift_carry_core: LiftAndCarryCore
var _clavat_stats: ClavatStatsCore

var _start_menu_core: StartMenuCore
var _start_menu_backdrop: ColorRect
var _start_menu_panel: PanelContainer
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _ff_pause_menu: GodotFfPauseMenuAdapter
var _party_orchestrator: GodotPartyOrchestrator
var _magic_orchestrator: GodotMagicSystemOrchestrator

var _dialogue_core: DialogueCore
var _dialogue_ui: GodotDialogueFloatingUI
var _quest_journal: QuestJournalCore
var _quest_hud: GodotQuestJournalHud
var _shop_core: ShopCore
var _blacksmith_core: BlacksmithCore
var _shop_ui: GodotShopBlacksmithUI
var _npcs: Array[GodotNpcInteractable] = []
var _wyvern_boss: GodotWyvernBoss

var _current_camera_preset: FollowCameraConfig.Preset = FollowCameraConfig.Preset.DEFAULT
var _pixel_scales: Array[int] = [1, 2, 3, 4, 6, 8]
var _current_scale_index: int = 1


func _ready() -> void:
	_ensure_cyclops_2x2_grid()
	_sync_zone_labels_visibility()
	if Engine.is_editor_hint():
		return

	_perf_monitor = PerformanceMonitorCore.new(GodotMetricsProviderAdapter.new())
	_input_device = InputDeviceCore.new()

	_arena_root = get_node_or_null("ArenaActors") as Node3D
	if _arena_root == null:
		_arena_root = Node3D.new()
		_arena_root.name = "ArenaActors"
		add_child(_arena_root)

	_setup_player()
	_setup_camera()
	_setup_stage_and_combat()
	_setup_magic_system()
	_setup_hud_and_menus()
	_setup_party()
	_setup_zone1_npcs()
	_setup_zone4_boss_and_portal()
	_apply_player_preferences()
	_update_footer_label()


func _ensure_cyclops_2x2_grid() -> void:
	if _cyclops_root == null:
		_cyclops_root = get_node_or_null("CyclopsGeometry") as Node3D
	if _cyclops_root == null:
		_cyclops_root = Node3D.new()
		_cyclops_root.name = "CyclopsGeometry"
		add_child(_cyclops_root)

	if not Engine.is_editor_hint():
		var floor_body := _cyclops_root.get_node_or_null("RuntimeFloorCollision") as StaticBody3D
		if floor_body == null:
			floor_body = StaticBody3D.new()
			floor_body.name = "RuntimeFloorCollision"
			floor_body.collision_layer = 1
			floor_body.collision_mask = 1
			var shape := CollisionShape3D.new()
			shape.name = "CollisionShape3D"
			var box := BoxShape3D.new()
			box.size = Vector3(40.0, 1.0, 40.0)
			shape.shape = box
			shape.position = Vector3(0.0, -0.5, 0.0)
			floor_body.add_child(shape)
			_cyclops_root.add_child(floor_body)

	var half_w: float = 20.0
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

	if ResourceLoader.exists(PATH_CYCLOPS_MAT):
		var mat := load(PATH_CYCLOPS_MAT) as Material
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
	var spawn_pos := Vector3(0.0, 0.2, 2.0)
	if _stage_map_root != null:
		var spawn_marker := _stage_map_root.find_child("PlayerSpawnMarker", true, false) as PlayerSpawnMarker
		if spawn_marker != null:
			spawn_pos = spawn_marker.position

	if player_node != null:
		_player = player_node
	else:
		_player = get_node_or_null("PlayerCharacter") as GodotPlayerController
		if _player == null:
			_player = find_child("PlayerCharacter", true, false) as GodotPlayerController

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

	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 34.0
	_camera.current = true
	_camera_adapter = GodotFollowCameraAdapter.new()
	_camera_adapter.name = "FollowCameraAdapter"
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset()
	add_child(_camera_adapter)
	_camera_adapter.setup(_player, _camera)
	_camera_core = _camera_adapter.get_camera_core()
	if _player != null:
		var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)


func _build_stage_definition_from_markers() -> StageDefinition:
	var def := StageDefinition.new()
	def.stage_id = "poc_sandbox"
	def.title = "PoC Cyclops Sandbox"
	def.has_cyclops_geometry = true

	if _stage_map_root != null:
		def.title = _stage_map_root.stage_title
		def.floor_color = _stage_map_root.floor_color
		var all_children := _stage_map_root.find_children("*", "", true, false)
		for child in all_children:
			if child is FloorAreaMarker:
				def.floors.append(child.to_stage_box(child.name))
			elif child is PlayerSpawnMarker and child.spawn_kind == "ENTRY":
				def.has_entry_spawn = true
				def.entry_spawn = child.position
			elif child is CombatTargetMarker:
				def.combat_target_spawns.append(child.to_dict())
			elif child is CarryableMarker:
				def.carryable_spawns.append(child.to_dict())
			elif child is WeightSwitchMarker:
				def.has_weight_switch = true
				def.weight_switch_position = child.position
			elif child is CrystalPedestalMarker:
				def.has_crystal_pedestal = true
				def.crystal_pedestal_position = child.position
			elif child is MagicAltarMarker:
				def.has_magic_altar = true
				def.magic_altar_position = child.position

	if def.floors.is_empty():
		def.floors.append(StageBox.new("SandboxFloor", Vector3(0.0, -0.25, 0.0), Vector3(40.0, 0.5, 40.0), StageBox.SHAPE_BOX))
	return def


func _setup_stage_and_combat() -> void:
	var stage_def: StageDefinition = _build_stage_definition_from_markers()
	_layout_config = ArenaLayoutConfig.new()
	_layout_config.apply_stage_definition(stage_def, true)

	_loot_config = LootDropConfig.new()
	_inventory_core = InventoryCore.new(_loot_config)
	_inventory_core.ensure_minimum_magicite_for_testing(99, true)
	_inventory_core.ensure_starter_consumables_for_testing()

	_combat_arena_adapter = GodotCombatArenaAdapter.new(_arena_root, null)
	_combat_arena_adapter.setup_targets_from_config(_layout_config)

	var push_spot: Node3D = get_node_or_null("Zone2_Puzzles/PushBoxSpot") as Node3D
	if push_spot != null:
		var push_box := PushableBoxCore.new("poc_push_box_1", "Caja de Piedra", push_spot.position, 0.55)
		_combat_arena_adapter.register_pushable_box(push_box)

	_combat_arena_adapter.spawn_bestiary_enemy(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE, "poc_goblin_melee", Vector3(-10.0, 0.0, 10.0), 6.0)
	_combat_arena_adapter.spawn_bestiary_enemy(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE, "poc_goblin_mage", Vector3(-13.5, 0.0, 11.5), 6.0)
	_loot_system = LootSystemCore.new(_loot_config, _combat_arena_adapter.get_loot_feedback_port())
	_combat_arena_adapter.set_loot_system(_loot_system)

	var shared_combat_cfg: MeleeCombatConfig = _player.get_combat_config() if _player != null else MeleeCombatConfig.new()
	_combat_resolver = CombatResolverCore.new(shared_combat_cfg, _combat_arena_adapter)

	var visual_adapter: GodotCharacterVisualAdapter = _player.get_visual_adapter() if _player != null else null
	var roster: PartyRosterCore = PlayerSessionCore.get_party_roster()
	_clavat_stats = roster.get_active_stats()
	_clavat_stats.set_visual_port(visual_adapter)
	if _player != null:
		_player.bind_stats_core(_clavat_stats)
		_player.set_combat_arena(_combat_arena_adapter)

	var player_input: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	_lift_carry_core = LiftAndCarryCore.new(
		LiftCarryConfig.new(),
		player_input,
		_combat_arena_adapter.get_interaction_feedback_port(),
		_combat_arena_adapter
	)
	_combat_arena_adapter.register_carryables_into(_lift_carry_core)
	_lift_carry_core.set_pushable_boxes(_combat_arena_adapter.get_pushable_boxes())


func _setup_magic_system() -> void:
	var p_in: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	_magic_orchestrator = GodotMagicSystemOrchestrator.new()
	_magic_orchestrator.name = "MagicSystemOrchestrator"
	add_child(_magic_orchestrator)
	_magic_orchestrator.setup(
		_arena_root,
		p_in,
		_camera,
		_combat_arena_adapter,
		true,
		GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
		_player
	)
	var caster: MagicCasterCore = _magic_orchestrator.get_magic_caster_core()
	if caster != null and _layout_config != null:
		var stage_def: StageDefinition = _build_stage_definition_from_markers()
		caster.set_altar(stage_def.has_magic_altar, stage_def.magic_altar_position)


func _setup_hud_and_menus() -> void:
	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)

	var player_input: PlayerInputPort = _player.get_input_adapter() if _player != null else null
	_start_menu_core = StartMenuCore.new(player_input, _clavat_stats, _inventory_core, _camera_core)
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)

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
	_start_menu_panel.offset_left = -340.0
	_start_menu_panel.offset_top = -210.0
	_start_menu_panel.offset_right = 340.0
	_start_menu_panel.offset_bottom = 210.0
	_start_menu_panel.custom_minimum_size = Vector2(680.0, 420.0)
	_start_menu_panel.visible = false
	hud_layer.add_child(_start_menu_panel)

	_config_menu_adapter = GodotClassicConfigMenuAdapter.new()
	_config_menu_adapter.name = "ClassicConfigMenuAdapter"
	_config_menu_adapter.option_adjusted.connect(_on_config_row_adjusted)
	_config_menu_adapter.option_activated.connect(_on_config_row_activated)
	_config_menu_adapter.menu_close_requested.connect(func() -> void:
		if _start_menu_core != null:
			_start_menu_core.back_to_root()
			_refresh_start_menu_ui()
	)
	_start_menu_panel.add_child(_config_menu_adapter)

	_ff_pause_menu = GodotFfPauseMenuAdapter.new()
	_ff_pause_menu.setup(_start_menu_core, _config_menu_adapter, PlayerSessionCore.get_party_roster(), null)
	_ff_pause_menu.state_changed.connect(func() -> void:
		if _party_orchestrator != null:
			_party_orchestrator.set_paused(is_start_menu_open())
		elif _player != null:
			_player.enable_auto_physics_step(not is_start_menu_open())
		_refresh_start_menu_ui()
		_update_footer_label()
	)
	hud_layer.add_child(_ff_pause_menu)

	_dialogue_core = DialogueCore.new()
	_dialogue_ui = GodotDialogueFloatingUI.new()
	_dialogue_ui.setup(_dialogue_core, _camera_adapter.camera_node if _camera_adapter != null else null)
	_dialogue_ui.dialogue_session_ended.connect(func() -> void:
		if _player != null and (_shop_ui == null or not _shop_ui.is_open()):
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)
	hud_layer.add_child(_dialogue_ui)

	_setup_quests_and_economy()


func _setup_quests_and_economy() -> void:
	_quest_journal = QuestJournalCore.new()
	_quest_journal.bind_progression(PlayerSessionCore.get_party_roster())
	_quest_journal.bind_inventory(_inventory_core)
	_quest_journal.bind_dialogue(_dialogue_core)
	_quest_journal.register_quest({
		"id": "main_wyvern",
		"title": "Caza del Wyvern",
		"description": "Acepta el encargo del Anciano y derrota al Wyvern en la Zona 4 (SE).",
		"is_main": true,
		"giver_npc_id": "quest_giver",
		"turn_in_npc_id": "quest_giver",
		"objectives": [
			{"id": "kill_wyvern", "type": "KILL", "target_id": "wyvern_boss", "description": "Derrota al Wyvern", "target": 1}
		],
		"rewards": {"xp": 250, "guiles": 500},
	})
	_quest_journal.register_quest({
		"id": "side_goblins",
		"title": "Limpieza de Ruinas",
		"description": "Derrota enemigos en la Zona 3 (SW) para probar el sistema de combate.",
		"is_main": false,
		"giver_npc_id": "quest_giver",
		"turn_in_npc_id": "quest_giver",
		"objectives": [
			{"id": "kill_goblin", "type": "KILL", "target_id": "goblin", "description": "Derrota enemigos en Zona 3", "target": 2}
		],
		"rewards": {"xp": 100, "guiles": 200},
	})
	_quest_journal.quest_accepted.connect(func(_qid: String) -> void: _sync_quest_dialogue_flags())
	_quest_journal.quest_ready_to_turn_in.connect(func(_qid: String) -> void: _sync_quest_dialogue_flags())
	_quest_journal.quest_completed.connect(func(_qid: String, _res: Dictionary) -> void: _sync_quest_dialogue_flags())
	_sync_quest_dialogue_flags()

	_quest_hud = GodotQuestJournalHud.new()
	_quest_hud.setup(_quest_journal)
	_quest_hud.attach_to_owner(self)

	_shop_core = ShopCore.new(_inventory_core)
	_blacksmith_core = BlacksmithCore.new(_inventory_core, PlayerSessionCore.get_party_roster())
	_shop_ui = GodotShopBlacksmithUI.new()
	_shop_ui.setup(_shop_core, _blacksmith_core)
	_shop_ui.connect_dialogue_core(_dialogue_core)
	_shop_ui.session_opened.connect(func(_mode: int) -> void:
		if _player != null:
			_player.combat_enabled = false
			_player.enable_auto_physics_step(false)
			_player.velocity = Vector3.ZERO
	)
	_shop_ui.session_closed.connect(func() -> void:
		if _player != null:
			_player.enable_auto_physics_step(true)
			_player.set_deferred("combat_enabled", true)
	)
	add_child(_shop_ui)


func _sync_quest_dialogue_flags() -> void:
	if _dialogue_core == null or _quest_journal == null:
		return
	var flags: Dictionary = _quest_journal.build_dialogue_context_flags()
	for k: String in flags:
		_dialogue_core.set_context_flag(k, flags[k])


func _setup_party() -> void:
	_party_orchestrator = GodotPartyOrchestrator.new()
	_party_orchestrator.name = "PartyOrchestrator"
	_party_orchestrator.spawn_ally_in_scene = spawn_ally_in_scene
	add_child(_party_orchestrator)
	_party_orchestrator.setup(
		_player,
		_player.get_parent() if _player != null else self,
		_camera_adapter,
		_combat_arena_adapter,
		PlayerSessionCore.get_party_roster()
	)
	_party_orchestrator.leader_changed.connect(func(_id: String, new_leader: GodotPlayerController) -> void:
		if new_leader != null:
			_player = new_leader
			if _magic_orchestrator != null:
				_magic_orchestrator.rebind_active_player(new_leader)
			_update_footer_label()
	)


func _setup_zone1_npcs() -> void:
	var zone1_root: Node3D = get_node_or_null("Zone1_Aldea") as Node3D
	var parent_node: Node = zone1_root if zone1_root != null else self

	var quest_giver := GodotNpcInteractable.new()
	quest_giver.name = "NpcQuestGiver"
	quest_giver.npc_id = "quest_giver"
	quest_giver.npc_name = "ANCIANO DE MISIONES"
	quest_giver.position = Vector3(-13.0, 0.0, -7.0)
	quest_giver.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "ANCIANO DE MISIONES",
			"text": "Bienvenido al Sandbox PoC. ¿Listo para probar las mecánicas?",
			"choices": [
				{"label": "Ver guía de zonas", "next_id": "lore"},
				{
					"label": "Aceptar Misión: Derrotar al Wyvern",
					"next_id": "accepted",
					"action_id": "accept_quest",
					"action_payload": {"quest_id": "main_wyvern"},
					"condition": {"flag": "quest_main_wyvern_available", "equals": true},
				},
				{
					"label": "Entregar Misión: ¡Wyvern derrotado!",
					"next_id": "turned_in",
					"action_id": "complete_quest",
					"action_payload": {"quest_id": "main_wyvern"},
					"condition": {"flag": "quest_main_wyvern_ready", "equals": true},
				},
				{
					"label": "Misión en curso",
					"next_id": "in_progress",
					"condition": {"flag": "quest_main_wyvern_active", "equals": true},
				},
				{
					"label": "Misión completada",
					"next_id": "completed_msg",
					"condition": {"flag": "quest_main_wyvern_completed", "equals": true},
				},
				{
					"label": "Aceptar Misión: Limpieza de Ruinas",
					"next_id": "side_accepted",
					"action_id": "accept_quest",
					"action_payload": {"quest_id": "side_goblins"},
					"condition": {"flag": "quest_side_goblins_available", "equals": true},
				},
				{
					"label": "Entregar Misión: Limpieza de Ruinas",
					"next_id": "side_turned_in",
					"action_id": "complete_quest",
					"action_payload": {"quest_id": "side_goblins"},
					"condition": {"flag": "quest_side_goblins_ready", "equals": true},
				},
				{"label": "Cerrar", "next_id": ""},
			],
		},
		{
			"id": "lore",
			"speaker": "ANCIANO DE MISIONES",
			"text": "NW: Aldea | NE: Puzzles y Cajas | SW: Combate | SE: Jefe Wyvern.",
			"next_id": "greet",
			"choices": [],
		},
		{
			"id": "accepted",
			"speaker": "ANCIANO DE MISIONES",
			"text": "¡Misión aceptada! Dirígete a la Zona 4 (SE) y derrota al Wyvern.",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "in_progress",
			"speaker": "ANCIANO DE MISIONES",
			"text": "Visita al Mercader y al Herrero antes de enfrentar al Wyvern.",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "turned_in",
			"speaker": "ANCIANO DE MISIONES",
			"text": "¡Excelente trabajo! Recibes 250 XP y 500 Guiles de recompensa.",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "completed_msg",
			"speaker": "ANCIANO DE MISIONES",
			"text": "Has completado la cacería del Wyvern. ¡Gracias, héroe!",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "side_accepted",
			"speaker": "ANCIANO DE MISIONES",
			"text": "¡Gracias! Derrota a 2 Goblins en la Zona 3 (SW) y vuelve.",
			"next_id": "",
			"choices": [],
		},
		{
			"id": "side_turned_in",
			"speaker": "ANCIANO DE MISIONES",
			"text": "¡Ruinas despejadas! Recibes 100 XP y 200 Guiles.",
			"next_id": "",
			"choices": [],
		},
	], "greet")
	_register_npc(quest_giver, parent_node)

	var shopkeeper := GodotNpcInteractable.new()
	shopkeeper.name = "NpcShopkeeper"
	shopkeeper.npc_id = "shopkeeper"
	shopkeeper.npc_name = "MERCADER"
	shopkeeper.label_color = Color(0.55, 0.95, 0.65, 1.0)
	shopkeeper.position = Vector3(-7.0, 0.0, -7.0)
	shopkeeper.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "MERCADER",
			"text": "¡Pociones y suministros para tus pruebas!",
			"choices": [
				{"label": "Abrir Tienda", "next_id": "bye", "action_id": "open_shop", "action_payload": {"shop_id": "poc_shop"}},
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
	_register_npc(shopkeeper, parent_node)

	var blacksmith := GodotNpcInteractable.new()
	blacksmith.name = "NpcBlacksmith"
	blacksmith.npc_id = "blacksmith"
	blacksmith.npc_name = "HERRERO"
	blacksmith.label_color = Color(1.0, 0.65, 0.40, 1.0)
	blacksmith.position = Vector3(-10.0, 0.0, -14.0)
	blacksmith.set_dialogue_graph([
		{
			"id": "greet",
			"speaker": "HERRERO",
			"text": "¿Deseas forjar o mejorar tu equipo?",
			"choices": [
				{"label": "Forjar / Mejorar Equipo", "next_id": "bye", "action_id": "open_forge", "action_payload": {"forge_id": "poc_forge"}},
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
	_register_npc(blacksmith, parent_node)


func _register_npc(npc: GodotNpcInteractable, parent_node: Node) -> void:
	parent_node.add_child(npc)
	_npcs.append(npc)
	npc.interaction_started.connect(func(target_npc: GodotNpcInteractable) -> void:
		if _player != null:
			_player.combat_enabled = false
			_player.enable_auto_physics_step(false)
			_player.velocity = Vector3.ZERO
		if _dialogue_ui != null:
			_dialogue_ui.start_npc_dialogue(target_npc)
	)


func _setup_zone4_boss_and_portal() -> void:
	if boss_enabled:
		_wyvern_boss = get_node_or_null("Zone4_Boss/WyvernBoss") as GodotWyvernBoss
		if _wyvern_boss == null:
			_wyvern_boss = find_child("WyvernBoss", true, false) as GodotWyvernBoss
		if _wyvern_boss != null and _combat_arena_adapter != null:
			var target: CombatTargetCore = _wyvern_boss.get_combat_target()
			if target != null:
				_combat_arena_adapter.register_external_target(target, _wyvern_boss)
			if not _wyvern_boss.defeated.is_connected(_on_wyvern_boss_defeated):
				_wyvern_boss.defeated.connect(_on_wyvern_boss_defeated)

	_hub_return_portal = get_node_or_null("Zone4_Boss/ReturnCrystalPortal") as ReturnCrystalPortal
	if _hub_return_portal == null:
		_hub_return_portal = ReturnCrystalPortal.new()
		_hub_return_portal.name = "ReturnCrystalPortal"
		_hub_return_portal.position = Vector3(0.0, 0.0, 16.5)
		_hub_return_portal.portal_color = Color(0.35, 0.85, 1.0, 1.0)
		add_child(_hub_return_portal)
	if not _hub_return_portal.return_requested.is_connected(_return_to_hub):
		_hub_return_portal.return_requested.connect(_return_to_hub)


func _sync_zone_labels_visibility() -> void:
	var labels_root := get_node_or_null("ZoneLabels")
	if labels_root != null:
		labels_root.visible = show_zone_labels


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _player != null:
		if _camera_adapter != null:
			var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
			_camera_adapter.step(delta, p_pos)

		if _combat_resolver != null and _combat_arena_adapter != null:
			var bonus_atk: int = _clavat_stats.get_bonus_melee_damage() if _clavat_stats != null else 0
			_combat_resolver.resolve_active_hitbox(
				_player.global_position,
				_player.get_locomotion_core().get_facing_angle_rad(),
				_player.get_combat_core(),
				_combat_arena_adapter.get_targets(),
				bonus_atk
			)
			_combat_resolver.step_targets(_combat_arena_adapter.get_targets(), delta, _layout_config)
			var move_dpad: Vector2 = _player.get_input_adapter().get_dpad_vector() if _player.get_input_adapter() != null else Vector2.ZERO
			_combat_arena_adapter.step_pushable_boxes(_player.global_position, Vector3(move_dpad.x, 0.0, move_dpad.y), delta, _layout_config)
			_combat_arena_adapter.step_bestiary_ai(delta, _player.global_position, _player.is_player_alive())
			_poll_bestiary_quest_kills()
			if _lift_carry_core != null:
				_lift_carry_core.step_interaction(
					_player.global_position,
					_player.get_locomotion_core().get_facing_angle_rad(),
					_player.get_combat_core().is_in_attack_lock() or _player.get_locomotion_core().is_target_ring_stance(),
					_combat_arena_adapter.get_targets(),
					_combat_arena_adapter.get_puzzle_core(),
					delta,
					_layout_config
				)
				_player.set_carrying_state(_lift_carry_core.is_carrying(), _lift_carry_core.get_move_speed_multiplier())
			if _magic_orchestrator != null:
				var menu_open: bool = is_start_menu_open()
				var carrying: bool = _lift_carry_core != null and _lift_carry_core.is_carrying()
				_magic_orchestrator.step_for_player(_player, delta, _inventory_core, _clavat_stats, _combat_arena_adapter.get_targets(), menu_open, carrying)
			if _loot_system != null and _inventory_core != null:
				_loot_system.step_loot_and_pickups(_player.global_position, _inventory_core, delta, _layout_config)
			_combat_arena_adapter.sync_visuals(delta)

	_hud_accum_sec += delta
	if _hud_accum_sec >= 0.25:
		_hud_accum_sec = 0.0
		_update_perf_label()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if _input_device != null and _input_device.process_input_event(event):
		_update_footer_label()

	if is_start_menu_open():
		if _ff_pause_menu != null and _ff_pause_menu.handle_input(event):
			return
		return

	if _shop_ui != null and _shop_ui.is_open():
		if _shop_ui.handle_input(event):
			return
		return

	if _dialogue_ui != null and _dialogue_ui.handle_input(event):
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_P:
				set_start_menu_open(true)
			KEY_N:
				if _quest_hud != null:
					_quest_hud.toggle_journal()
			KEY_E, KEY_ENTER:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					_return_to_hub()
			KEY_Z:
				cycle_camera_preset(-1)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_START:
				set_start_menu_open(true)
			JOY_BUTTON_B, JOY_BUTTON_X:
				if _hub_return_portal != null and _hub_return_portal.is_player_near():
					_return_to_hub()


var _goblin_alive_prev: Dictionary = {}


func _poll_bestiary_quest_kills() -> void:
	if _combat_arena_adapter == null or _quest_journal == null:
		return
	for t in _combat_arena_adapter.get_targets():
		if t == null:
			continue
		var tid: String = t.get_target_id()
		if not tid.begins_with("poc_goblin_"):
			continue
		var is_alive: bool = not t.is_defeated()
		var was_alive: bool = bool(_goblin_alive_prev.get(tid, true))
		if was_alive and not is_alive:
			_quest_journal.record_enemy_killed("goblin", 1)
		_goblin_alive_prev[tid] = is_alive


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
	if _start_menu_core == null or _start_menu_backdrop == null or _start_menu_panel == null:
		return
	var is_open: bool = _start_menu_core.is_open()
	var in_options: bool = is_open and _start_menu_core.get_current_screen() == StartMenuCore.Screen.OPTIONS
	_start_menu_backdrop.visible = in_options
	_start_menu_panel.visible = in_options
	if is_open and _config_menu_adapter != null:
		_config_menu_adapter.set_active_device_is_gamepad(_input_device != null and _input_device.is_gamepad())
		_config_menu_adapter.set_feedback_message(_start_menu_core.get_last_action_message())
		_config_menu_adapter.setup_options(_build_config_options_list())
		_config_menu_adapter.set_cursor_index(_start_menu_core.get_cursor_index())
	if _ff_pause_menu != null:
		_ff_pause_menu.refresh()


func _build_config_options_list() -> Array[Dictionary]:
	var cam_name: String = FollowCameraConfig.get_preset_name(_current_camera_preset)
	return [
		{"title": "Escala de Pixelado", "value": "%dx" % _pixel_scales[_current_scale_index], "is_action": false, "disabled": false},
		{"title": "Tipo de Cámara", "value": cam_name, "is_action": false, "disabled": false},
		{"title": "Movimiento del Stick", "value": "Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones", "is_action": false, "disabled": false},
		{"title": "Giro del Personaje", "value": "Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo", "is_action": false, "disabled": false},
		{"title": "Animación Clásica DS", "value": "15 FPS" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS", "is_action": false, "disabled": false},
		{"title": "Volver al Hub", "value": "[ Regresar a la Aldea Central ]", "is_action": true, "disabled": false},
	]


func _on_config_row_adjusted(idx: int, dir: int) -> void:
	match idx:
		0:
			_current_scale_index = clampi(_current_scale_index + dir, 0, _pixel_scales.size() - 1)
			var scale_val: int = _pixel_scales[_current_scale_index]
			PlayerSessionCore.set_active_pixel_scale(scale_val)
			if is_inside_tree() and get_viewport() != null:
				get_viewport().scaling_3d_scale = clampf(1.0 / float(scale_val), 0.25, 1.0)
			_start_menu_core.set_last_action_message("Pixelado: %dx" % scale_val)
		1:
			cycle_camera_preset(dir)
			_start_menu_core.set_last_action_message("Cámara: %s" % FollowCameraConfig.get_preset_name(_current_camera_preset))
		2:
			_start_menu_core.set_free_360_movement(not _start_menu_core.is_free_360_movement_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_player_preferences()
		3:
			_start_menu_core.set_smooth_character_turn(not _start_menu_core.is_smooth_character_turn_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_player_preferences()
		4:
			_start_menu_core.set_stepped_15fps(not _start_menu_core.is_stepped_15fps_enabled())
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			_apply_player_preferences()
		5:
			_return_to_hub()


func _on_config_row_activated(idx: int) -> void:
	if idx == 5:
		_return_to_hub()
	else:
		_on_config_row_adjusted(idx, 1)


func _apply_player_preferences() -> void:
	if _player == null or _start_menu_core == null:
		return
	if _player.get_visual_config() != null:
		_player.get_visual_config().animation_fps = 15.0 if _start_menu_core.is_stepped_15fps_enabled() else 60.0
	if _player.get_locomotion_config() != null:
		var loco_cfg := _player.get_locomotion_config()
		loco_cfg.quantize_8_directions = not _start_menu_core.is_free_360_movement_enabled()
		loco_cfg.smooth_character_turn = _start_menu_core.is_smooth_character_turn_enabled()
		loco_cfg.camera_relative_axes = _start_menu_core.is_camera_relative_axes_enabled()
		if _camera_core != null:
			loco_cfg.camera_yaw_offset_rad = deg_to_rad(_camera_core.get_yaw_deg())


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


func _return_to_hub() -> void:
	if _screen_transition != null:
		_screen_transition.transition_to_scene(PATH_HUB_SCENE, ScreenTransitionCore.Preset.DIAMOND_WIPE)
	else:
		get_tree().change_scene_to_file(PATH_HUB_SCENE)


func _update_perf_label() -> void:
	if _perf_label == null or _perf_monitor == null:
		return
	_perf_label.text = "POC CYCLOPS SANDBOX | %s" % _perf_monitor.format_telemetry_line()


func _update_footer_label() -> void:
	if _footer_label == null or _input_device == null:
		return
	if _input_device.is_gamepad():
		_footer_label.text = "[Stick L] Mover | [A] Atacar | [B] Saltar | [X] Cargar | [Y] Magia | [Start] Menú"
	else:
		_footer_label.text = "[WASD] Mover | [J] Atacar | [Espacio] Saltar | [F] Cargar | [U] Magia | [ESC] Menú"


func get_cyclops_root() -> Node3D:
	return _cyclops_root


func get_stage_map_root() -> StageMapRoot:
	return _stage_map_root


func get_player() -> GodotPlayerController:
	return _player


func get_camera() -> Camera3D:
	return _camera


func get_camera_adapter() -> GodotFollowCameraAdapter:
	return _camera_adapter


func get_party_orchestrator() -> GodotPartyOrchestrator:
	return _party_orchestrator


func get_magic_orchestrator() -> GodotMagicSystemOrchestrator:
	return _magic_orchestrator


func get_combat_arena_adapter() -> GodotCombatArenaAdapter:
	return _combat_arena_adapter


func get_ff_pause_menu() -> GodotFfPauseMenuAdapter:
	return _ff_pause_menu


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_menu_adapter


func get_dialogue_core() -> DialogueCore:
	return _dialogue_core


func get_npcs() -> Array[GodotNpcInteractable]:
	return _npcs


func get_wyvern_boss() -> GodotWyvernBoss:
	return _wyvern_boss


func _on_wyvern_boss_defeated(_boss_pos: Vector3, _drops: Array[Dictionary]) -> void:
	if _quest_journal != null:
		_quest_journal.record_enemy_killed("wyvern_boss", 1)


func get_quest_journal() -> QuestJournalCore:
	return _quest_journal


func get_quest_hud() -> GodotQuestJournalHud:
	return _quest_hud


func get_shop_ui() -> GodotShopBlacksmithUI:
	return _shop_ui


func get_return_portal() -> ReturnCrystalPortal:
	return _hub_return_portal
