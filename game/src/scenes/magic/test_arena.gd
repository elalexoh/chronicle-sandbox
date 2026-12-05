@tool
extends Node3D
## Arena de Prueba del Compilador Modular de Hechizos (Noita × FFCC).
## Integración 1:1 con Durazno (GodotPlayerController), cámara universal (GodotFollowCameraAdapter),
## geometría Cyclops (CyclopsBlocks) y enemigos reales (GodotCombatArenaAdapter).

const PATH_HUB_SCENE: String = "res://levels/hub/hub_level.tscn"
const PATH_CYCLOPS_MAT: String = "res://assets/materials/cyclops_grid_custom.tres"

@export_group("Mazo Activo (Editable en Inspector)")
@export var active_deck: Array[SpellCard] = []

@export_group("Personaje Jugable")
@export var player_node: GodotPlayerController

@onready var _cyclops_root: Node3D = get_node_or_null("CyclopsGeometry") as Node3D
@onready var _stage_map_root: StageMapRoot = get_node_or_null("StageMapRoot") as StageMapRoot
@onready var _camera: Camera3D = get_node_or_null("Camera3D") as Camera3D
@onready var _hud_label: Label = get_node_or_null("DebugHud/MarginContainer/InfoLabel") as Label

var _arena_root: Node3D
var _player: GodotPlayerController
var _camera_adapter: GodotFollowCameraAdapter
var _layout_config: ArenaLayoutConfig
var _combat_arena_adapter: GodotCombatArenaAdapter
var _combat_resolver: CombatResolverCore
var _loot_config: LootDropConfig
var _inventory_core: InventoryCore
var _loot_system: LootSystemCore
var _clavat_stats: ClavatStatsCore
var _bootstrap_gameplay: GodotLevelGameplayBootstrap
var _magic_orchestrator: GodotMagicSystemOrchestrator
var _hub_return_portal: ReturnCrystalPortal
var _combo_index: int = 0
var _was_r_pressed: bool = false
var _deck_tuning: SpellDeckTuning = SpellDeckTuning.new()
var _wave_core: MagicArenaWaveCore = MagicArenaWaveCore.new()
var _progression_core: SpellRoguelikeProgressionCore = SpellRoguelikeProgressionCore.new()
var _wizard_ui: GodotMagicWizardUI
var _level_up_ui: GodotRoguelikeLevelUpUI
var _instant_cast_mode: bool = false
var _counted_dead_ids: Dictionary = {}


func _ready() -> void:
	_ensure_cyclops_floor()
	if Engine.is_editor_hint():
		return

	_arena_root = get_node_or_null("ArenaActors") as Node3D
	if _arena_root == null:
		_arena_root = Node3D.new()
		_arena_root.name = "ArenaActors"
		add_child(_arena_root)

	_setup_player()
	_setup_camera()
	_setup_stage_and_combat()
	_setup_hud_and_bootstrap()
	_setup_wizard_npc_and_waves()
	_setup_return_portal()
	_init_default_tuning()
	_apply_deck_to_magic_core(null)


func _ensure_cyclops_floor() -> void:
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
			floor_body.add_to_group("ground")
			floor_body.collision_layer = 1
			floor_body.collision_mask = 1
			var shape := CollisionShape3D.new()
			shape.name = "CollisionShape3D"
			var box := BoxShape3D.new()
			box.size = Vector3(28.0, 1.0, 28.0)
			shape.shape = box
			shape.position = Vector3(0.0, -0.5, 0.0)
			floor_body.add_child(shape)
			_cyclops_root.add_child(floor_body)

	var half_w: float = 14.0
	var depth_y: float = 1.0
	var quadrants: Dictionary = {
		"Block_NW": AABB(Vector3(-half_w, -depth_y, -half_w), Vector3(half_w, depth_y, half_w)),
		"Block_NE": AABB(Vector3(0.0, -depth_y, -half_w), Vector3(half_w, depth_y, half_w)),
		"Block_SW": AABB(Vector3(-half_w, -depth_y, 0.0), Vector3(half_w, depth_y, half_w)),
		"Block_SE": AABB(Vector3(0.0, -depth_y, 0.0), Vector3(half_w, depth_y, half_w)),
	}
	var mat: Material = load(PATH_CYCLOPS_MAT) as Material if ResourceLoader.exists(PATH_CYCLOPS_MAT) else null
	for b_name in quadrants.keys():
		if _cyclops_root.get_node_or_null(str(b_name)) != null:
			continue
		var bounds: AABB = quadrants[b_name]
		var block := CyclopsBlock.new()
		block.name = str(b_name)
		block.collision_type = 0 as Collision.Type
		block.collision_layer = 1
		block.collision_mask = 1
		if mat != null:
			block.materials = [mat]
		var mesh := ConvexVolume.new()
		var mat_idx: int = 0 if not block.materials.is_empty() else -1
		mesh.init_block(bounds, Transform2D.IDENTITY, mat_idx)
		mesh.translate(-bounds.position)
		block.mesh_vector_data = mesh.to_mesh_vector_data()
		block.position = bounds.position
		_cyclops_root.add_child(block)


func _setup_player() -> void:
	var spawn_pos := Vector3(0.0, 0.2, 4.0)
	if _stage_map_root != null:
		var spawn_marker := _stage_map_root.find_child("PlayerSpawnMarker", true, false) as PlayerSpawnMarker
		if spawn_marker != null:
			spawn_pos = spawn_marker.position

	_player = player_node if player_node != null else (find_child("PlayerCharacter", true, false) as GodotPlayerController)
	if _player == null:
		_player = GodotPlayerController.new()
		_player.name = "PlayerCharacter"
		add_child(_player)

	if _player.get_locomotion_core() == null:
		_player.setup()

	var session_path: String = PlayerSessionCore.get_active_model_path()
	if session_path != "":
		_player.switch_model(session_path)
	_player.set_combat_enabled(false)
	_player.position = spawn_pos
	_player.enable_auto_physics_step(true)


func _setup_camera() -> void:
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 34.0
	_camera.current = true

	_camera_adapter = GodotFollowCameraAdapter.new()
	_camera_adapter.name = "FollowCameraAdapter"
	_camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
	add_child(_camera_adapter)
	_camera_adapter.setup(_player, _camera)
	if _player != null:
		var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		_camera_adapter.snap_to_target(p_pos)


func _setup_stage_and_combat() -> void:
	var def := StageDefinition.new()
	def.stage_id = "spell_compiler_arena"
	def.title = "Arena de Hechizos (Noita × FFCC)"
	def.has_cyclops_geometry = true
	if _stage_map_root != null:
		for child in _stage_map_root.find_children("*", "", true, false):
			if child is FloorAreaMarker:
				def.floors.append(child.to_stage_box(child.name))
			elif child is PlayerSpawnMarker and child.spawn_kind == "ENTRY":
				def.has_entry_spawn = true
				def.entry_spawn = child.position
			elif child is CombatTargetMarker:
				def.combat_target_spawns.append(child.to_dict())
	if def.floors.is_empty():
		def.floors.append(StageBox.new("ArenaFloor", Vector3(0.0, -0.25, 0.0), Vector3(28.0, 0.5, 28.0), StageBox.SHAPE_BOX))

	_layout_config = ArenaLayoutConfig.new()
	_layout_config.apply_stage_definition(def, true)

	_loot_config = LootDropConfig.new()
	_inventory_core = InventoryCore.new(_loot_config)
	_inventory_core.ensure_minimum_magicite_for_testing(99, true)

	_combat_arena_adapter = GodotCombatArenaAdapter.new(_arena_root, null)
	_combat_arena_adapter.suppress_standard_loot = true
	_combat_arena_adapter.set_cyclops_puzzle_visuals(true)
	_combat_arena_adapter.setup_targets_from_config(_layout_config)

	_loot_system = LootSystemCore.new(_loot_config, _combat_arena_adapter.get_loot_feedback_port())
	_combat_arena_adapter.set_loot_system(_loot_system)

	var shared_combat_cfg: MeleeCombatConfig = _player.get_combat_config() if _player != null else MeleeCombatConfig.new()
	_combat_resolver = CombatResolverCore.new(shared_combat_cfg, _combat_arena_adapter)

	var roster: PartyRosterCore = PlayerSessionCore.get_party_roster()
	_clavat_stats = roster.get_active_stats()
	_clavat_stats.set_visual_port(_player.get_visual_adapter() if _player != null else null)
	if _player != null:
		_player.bind_stats_core(_clavat_stats)
		_player.set_combat_arena(_combat_arena_adapter)


func _setup_hud_and_bootstrap() -> void:
	var hud_layer: CanvasLayer = get_node_or_null("DebugHud") as CanvasLayer
	if hud_layer == null:
		hud_layer = CanvasLayer.new()
		hud_layer.name = "DebugHud"
		add_child(hud_layer)

	_bootstrap_gameplay = GodotLevelGameplayBootstrap.new()
	_bootstrap_gameplay.name = "LevelGameplayBootstrap"
	add_child(_bootstrap_gameplay)
	_bootstrap_gameplay.setup(self, _player, _camera_adapter, _combat_arena_adapter, _inventory_core, hud_layer, {
		"allow_party": false,
		"allow_magic": true,
		"magic_world_node": _arena_root,
		"magic_visual_style": GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA,
		"show_pixel_scale": true,
		"show_return_option": true,
		"return_label": "Volver al Hub",
		"return_scene_path": PATH_HUB_SCENE,
		"arena_config": _layout_config,
	})
	_magic_orchestrator = _bootstrap_gameplay.get_magic_orchestrator()
	if _magic_orchestrator != null and _magic_orchestrator.get_magic_visual_adapter() != null:
		_magic_orchestrator.get_magic_visual_adapter().modular_spell_cast_requested.connect(
			func(cast_state: CastState, _origin: Vector3, _target: Vector3, _dir: Vector3) -> void:
				_apply_deck_to_magic_core(cast_state)
		)


func _setup_return_portal() -> void:
	_hub_return_portal = get_node_or_null("ReturnCrystalPortal") as ReturnCrystalPortal
	if _hub_return_portal != null:
		_hub_return_portal.target_scene_path = PATH_HUB_SCENE
		_hub_return_portal.label_text = "VOLVER AL HUB"


func _init_default_tuning() -> void:
	if active_deck.is_empty():
		_load_combo_1_triple_fire()
	else:
		_deck_tuning.set_cards(active_deck)


func _setup_wizard_npc_and_waves() -> void:
	_wizard_ui = GodotMagicWizardUI.new()
	_wizard_ui.name = "MagicWizardUI"
	add_child(_wizard_ui)

	_level_up_ui = GodotRoguelikeLevelUpUI.new()
	_level_up_ui.name = "RoguelikeLevelUpUI"
	add_child(_level_up_ui)
	_level_up_ui.upgrade_selected.connect(func(choice_id: String) -> void:
		_progression_core.apply_upgrade_choice(choice_id, _deck_tuning)
		_progression_core.consume_pending_level_up()
		if _progression_core.pending_level_ups > 0:
			_level_up_ui.open_choices(_progression_core.level, _progression_core.generate_three_upgrade_choices())
		elif _bootstrap_gameplay != null:
			_bootstrap_gameplay.release_ui_block(&"level_up_ui")
		_apply_deck_to_magic_core(null)
	)

	_wizard_ui.instant_cast_toggled.connect(func(enabled: bool) -> void:
		_instant_cast_mode = enabled
		if _magic_orchestrator != null and _magic_orchestrator.get_magic_caster_core() != null:
			_magic_orchestrator.get_magic_caster_core().set_instant_cast_mode(enabled, true)
		_apply_deck_to_magic_core(null)
	)
	_wizard_ui.config_changed.connect(func() -> void:
		_apply_deck_to_magic_core(null)
	)
	_wizard_ui.start_wave_requested.connect(func() -> void:
		_wave_core.start_next_wave()
		_apply_deck_to_magic_core(null)
	)
	_wizard_ui.reset_waves_requested.connect(func() -> void:
		_wave_core.reset_arena()
		_progression_core.reset()
		_counted_dead_ids.clear()
		_apply_deck_to_magic_core(null)
	)
	_wizard_ui.ui_closed.connect(func() -> void:
		if _bootstrap_gameplay != null:
			_bootstrap_gameplay.release_ui_block(&"wizard_ui")
		var npc := get_node_or_null("NpcMago") as GodotNpcInteractable
		if npc != null:
			npc.end_interaction()
	)

	var npc_mago := get_node_or_null("NpcMago") as GodotNpcInteractable
	if npc_mago != null:
		npc_mago.interaction_started.connect(func(_npc: GodotNpcInteractable) -> void:
			if _bootstrap_gameplay != null:
				_bootstrap_gameplay.acquire_ui_block(&"wizard_ui")
			if _wizard_ui != null:
				_wizard_ui.open_with_state(_deck_tuning, _instant_cast_mode)
		)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player != null:
		var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		if _camera_adapter != null:
			_camera_adapter.step(delta, p_pos)
		if _combat_resolver != null and _combat_arena_adapter != null:
			var bonus_atk: int = _clavat_stats.get_bonus_melee_damage() if _clavat_stats != null else 0
			_combat_resolver.resolve_active_hitbox(
				p_pos,
				_player.get_locomotion_core().get_facing_angle_rad(),
				_player.get_combat_core(),
				_combat_arena_adapter.get_targets(),
				bonus_atk
			)
			_combat_resolver.step_targets(_combat_arena_adapter.get_targets(), delta, _layout_config)
			_combat_arena_adapter.step_bestiary_ai(delta, p_pos, _player.is_player_alive())
			if _magic_orchestrator != null:
				var menu_open: bool = _bootstrap_gameplay != null and _bootstrap_gameplay.is_ui_blocked()
				_magic_orchestrator.step_for_player(
					_player,
					delta,
					_inventory_core,
					_clavat_stats,
					_combat_arena_adapter.get_targets(),
					menu_open,
					false
				)
			_combat_arena_adapter.sync_visuals(delta)
		var ui_blocked: bool = _bootstrap_gameplay != null and _bootstrap_gameplay.is_ui_blocked()
		if not ui_blocked:
			var spawns: Array[Dictionary] = _wave_core.step(delta, p_pos, 11.5)
			for s in spawns:
				_combat_arena_adapter.spawn_horde_enemy(
					str(s["archetype_id"]),
					str(s["id"]),
					s["position"],
					9999.0
				)
			for t in _combat_arena_adapter.get_targets():
				if t != null and t.is_defeated():
					var tid: String = t.get_target_id()
					if tid.begins_with("wave_") and not _counted_dead_ids.has(tid):
						_counted_dead_ids[tid] = true
						_wave_core.register_enemy_killed()
						_spawn_xp_shard_at(t.get_current_position(), maxi(15, t.get_xp_reward()))
		var input_port: PlayerInputPort = _player.get_input_adapter()
		if input_port != null:
			var r_pressed: bool = input_port.is_button_r_just_pressed()
			if r_pressed and not _was_r_pressed:
				_cycle_next_combo()
			_was_r_pressed = r_pressed


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_1:
			_load_combo_1_triple_fire()
		elif key_ev.keycode == KEY_2:
			_load_combo_2_trigger_heavy()
		elif key_ev.keycode == KEY_3:
			_load_combo_3_homing_triple()
		elif key_ev.keycode == KEY_F5:
			_wave_core.start_next_wave()
			_apply_deck_to_magic_core(null)


func _spawn_xp_shard_at(world_pos: Vector3, xp_amount: int) -> void:
	var shard := XpShardDrop3D.new()
	var parent_node: Node = _arena_root if _arena_root != null else self
	parent_node.add_child(shard)
	shard.setup(xp_amount, world_pos, _player, _progression_core.magnet_radius)
	shard.collected.connect(func(amt: int) -> void:
		var leveled: bool = _progression_core.add_xp(amt)
		if leveled and _level_up_ui != null and not _level_up_ui.visible:
			if _bootstrap_gameplay != null:
				_bootstrap_gameplay.acquire_ui_block(&"level_up_ui")
			_level_up_ui.open_choices(_progression_core.level, _progression_core.generate_three_upgrade_choices())
		_apply_deck_to_magic_core(null)
	)


func _cycle_next_combo() -> void:
	_combo_index = (_combo_index + 1) % 3
	if _combo_index == 0:
		_load_combo_1_triple_fire()
	elif _combo_index == 1:
		_load_combo_2_trigger_heavy()
	else:
		_load_combo_3_homing_triple()


func _load_combo_1_triple_fire() -> void:
	_combo_index = 0
	active_deck = [
		load("res://assets/resources/magic_cards/elemento_fuego.tres") as SpellCard,
		load("res://assets/resources/magic_cards/disparo_triple.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
	]
	_deck_tuning.set_cards(active_deck)
	_apply_deck_to_magic_core(null)


func _load_combo_2_trigger_heavy() -> void:
	_combo_index = 1
	active_deck = [
		load("res://assets/resources/magic_cards/disparador_impacto.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
		load("res://assets/resources/magic_cards/elemento_fuego.tres") as SpellCard,
		load("res://assets/resources/magic_cards/esfera_pesada.tres") as SpellCard,
	]
	_deck_tuning.set_cards(active_deck)
	_apply_deck_to_magic_core(null)


func _load_combo_3_homing_triple() -> void:
	_combo_index = 2
	active_deck = [
		load("res://assets/resources/magic_cards/rastreador_homing.tres") as SpellCard,
		load("res://assets/resources/magic_cards/disparo_triple.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
		load("res://assets/resources/magic_cards/orbe_arcano.tres") as SpellCard,
		load("res://assets/resources/magic_cards/esfera_pesada.tres") as SpellCard,
	]
	_deck_tuning.set_cards(active_deck)
	_apply_deck_to_magic_core(null)


func _apply_deck_to_magic_core(last_cast: CastState) -> void:
	if _magic_orchestrator != null and _magic_orchestrator.get_magic_caster_core() != null:
		var caster := _magic_orchestrator.get_magic_caster_core()
		caster.set_spell_deck(_deck_tuning.build_effective_deck())
		caster.set_spell_deck_tuning(_deck_tuning)
		caster.set_instant_cast_mode(_instant_cast_mode, true)
	if _hud_label == null:
		return
	var names: Array[String] = []
	for card in _deck_tuning.build_effective_deck():
		if card != null:
			names.append(card.card_name)
	var deck_str: String = " -> ".join(names) if not names.is_empty() else "(Vacío)"
	var mode_str: String = "LIBRE (Aéreo/Movimiento)" if _instant_cast_mode else "ANILLO FFCC [Y]"
	var wave_str: String = "Nv.%d (XP: %d/%d | Frag: %d) | Oleada %d (%s) | Bajas: %d | %.0f/%.0fs [F5]" % [
		_progression_core.level,
		_progression_core.current_xp,
		_progression_core.xp_to_next_level,
		_progression_core.spell_shards,
		_wave_core.wave_number,
		"ACTIVA" if _wave_core.wave_state == MagicArenaWaveCore.WaveState.ACTIVE else "PAUSA/NPC",
		_wave_core.kills_count,
		_wave_core.wave_elapsed_sec,
		_wave_core.wave_duration_sec,
	]
	var cast_info: String = ""
	if last_cast != null:
		cast_info = " | Último: %d proy." % last_cast.projectiles.size()
	_hud_label.text = (
		"Modo: %s | Habla con Mago Alquimista [E/A] | Cambiar combo: [RB/R/E]\n" % mode_str
		+ wave_str + "\n"
		+ "Mazo: " + deck_str + cast_info
	)
