class_name GodotCombatArenaAdapter
extends CombatFeedbackPort
## Adaptador visual 3D para los objetivos de combate del Test Arena y los Drops físicos en el suelo
## utilizando los modelos CC0 oficiales de KayKit (Skeletons Pack + Dungeon Remastered Pack)
## con el shader retro NDS (`retro_nds.gdshader` + `filter_nearest`).

const PATH_RETRO_SHADER: String = "res://assets/shaders/retro_nds.gdshader"
const PATH_SKELETON_TEX: String = "res://assets/models/characters/skeleton_texture.png"
const PATH_DUNGEON_TEX: String = "res://assets/models/props/dungeon_texture.png"
const PATH_KENNEY_TEX: String = "res://assets/models/kenney_dungeon/colormap.png"
const PATH_PSX_WALL_TEX: String = "res://assets/models/psx_dungeon/TEX_Wall_03.png"
const PATH_PSX_GROUND_TEX: String = "res://assets/models/psx_dungeon/TEX_Ground_04.png"
const PATH_PSX_ARCH_TEX: String = "res://assets/models/psx_dungeon/TEX_Arch_02.png"

const PATH_PSX_WALL_FBX: String = "res://assets/models/psx_dungeon/Wall_01.fbx"
const PATH_PSX_DOOR_FRAME_FBX: String = "res://assets/models/psx_dungeon/Door_Frame_01.fbx"
const PATH_PSX_FLOOR_FBX: String = "res://assets/models/psx_dungeon/Floor_Tiles.fbx"
const PATH_PSX_PILLAR_FBX: String = "res://assets/models/psx_dungeon/Pillar.fbx"

const PATH_KENNEY_ORC_GLB: String = "res://assets/models/kenney_dungeon/character-orc.glb"
const PATH_KENNEY_BARREL_GLB: String = "res://assets/models/kenney_dungeon/barrel.glb"
const PATH_KENNEY_CHEST_GLB: String = "res://assets/models/kenney_dungeon/chest.glb"
const PATH_KENNEY_COIN_GLB: String = "res://assets/models/kenney_dungeon/coin.glb"
const PATH_KENNEY_TRAP_GLB: String = "res://assets/models/kenney_dungeon/trap.glb"
const PATH_KENNEY_COLUMN_GLB: String = "res://assets/models/kenney_dungeon/column.glb"
const PATH_KENNEY_GATE_GLB: String = "res://assets/models/kenney_dungeon/gate.glb"
const PATH_KENNEY_ROCKS_GLB: String = "res://assets/models/kenney_dungeon/rocks.glb"
const PATH_KENNEY_WOOD_DUMMY_GLB: String = "res://assets/models/kenney_dungeon/wood-structure.glb"

const PATH_SKELETON_MINION_GLB: String = "res://assets/models/characters/kaykit_skeleton_minion.glb"
const PATH_SKELETON_WARRIOR_GLB: String = "res://assets/models/characters/kaykit_skeleton_warrior.glb"
const PATH_BARREL_DUMMY_GLB: String = "res://assets/models/props/kaykit_barrel_dummy.glb"
const PATH_BARREL_SMALL_GLB: String = "res://assets/models/props/kaykit_barrel_small.glb"
const PATH_CHEST_GOLD_GLB: String = "res://assets/models/props/kaykit_chest_gold.glb"
const PATH_COIN_GLB: String = "res://assets/models/props/kaykit_coin.glb"
const PATH_COIN_STACK_GLB: String = "res://assets/models/props/kaykit_coin_stack.glb"
const PATH_POTION_GREEN_GLB: String = "res://assets/models/props/kaykit_potion_green.glb"
const PATH_BOTTLE_AMBER_GLB: String = "res://assets/models/props/kaykit_bottle_amber.glb"
const PATH_KEY_GLB: String = "res://assets/models/props/kaykit_key.glb"

class ArenaLootFeedbackBridge extends LootFeedbackPort:
	var _owner_ref: WeakRef

	func _init(owner_adapter: GodotCombatArenaAdapter) -> void:
		_owner_ref = weakref(owner_adapter)

	func on_loot_spawned(
		drop_id: int,
		category: String,
		item_id: String,
		display_name: String,
		amount: int,
		world_position: Vector3
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_loot_spawned(drop_id, category, item_id, display_name, amount, world_position)

	func on_loot_collected(
		drop_id: int,
		category: String,
		item_id: String,
		display_name: String,
		amount: int,
		world_position: Vector3
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_loot_collected(drop_id, category, item_id, display_name, amount, world_position)


class ArenaMagicFeedbackBridge extends MagicFeedbackPort:
	var _owner_ref: WeakRef

	func _init(owner_adapter: GodotCombatArenaAdapter) -> void:
		_owner_ref = weakref(owner_adapter)

	func on_magicite_selected(
		item_id: String,
		display_name: String,
		remaining_count: int
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_magicite_selected(item_id, display_name, remaining_count)

	func on_ring_locked(
		item_id: String,
		position: Vector3,
		locked_index: int
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_ring_locked(item_id, position, locked_index)
			if owner_adapter.get_magic_visual_adapter() != null:
				owner_adapter.get_magic_visual_adapter().on_ring_locked(item_id, position, locked_index)

	func on_spell_cast(
		spell_data: Dictionary,
		position: Vector3,
		stacked_count: int
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_spell_cast(spell_data, position, stacked_count)
			if owner_adapter.get_magic_visual_adapter() != null:
				owner_adapter.get_magic_visual_adapter().on_spell_cast(spell_data, position, stacked_count)

	func on_empty_magicite_feedback(selected_name: String, world_position: Vector3) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_empty_magicite_feedback(selected_name, world_position)
			if owner_adapter.get_magic_visual_adapter() != null:
				owner_adapter.get_magic_visual_adapter().on_empty_magicite_feedback(selected_name, world_position)


class ArenaInteractionFeedbackBridge extends InteractionFeedbackPort:
	var _owner_ref: WeakRef

	func _init(owner_adapter: GodotCombatArenaAdapter) -> void:
		_owner_ref = weakref(owner_adapter)

	func on_entity_lifted(entity_id: String, display_name: String) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_entity_lifted(entity_id, display_name)

	func on_lift_missed(world_position: Vector3, facing_rad: float) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_lift_missed(world_position, facing_rad)

	func on_entity_stacked(entity_id: String, base_entity_id: String, stack_level: int) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_entity_stacked(entity_id, base_entity_id, stack_level)

	func on_entity_thrown(entity_id: String, direction: Vector3) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_entity_thrown(entity_id, direction)

	func on_puzzle_state_changed(
		switch_pressed: bool,
		pedestal_unlocked: bool,
		gate_open: bool
	) -> void:
		var owner_adapter: GodotCombatArenaAdapter = _owner_ref.get_ref() as GodotCombatArenaAdapter if _owner_ref != null else null
		if owner_adapter != null:
			owner_adapter.handle_puzzle_state_changed(switch_pressed, pedestal_unlocked, gate_open)


var _arena_root: Node3D
var _loot_system_ref: WeakRef
var _loot_feedback_bridge: ArenaLootFeedbackBridge
var _magic_caster_ref: WeakRef
var _magic_feedback_bridge: ArenaMagicFeedbackBridge
var _magic_visual_adapter: GodotMagicVisualAdapter = null
var _interaction_feedback_bridge: ArenaInteractionFeedbackBridge
var _retro_shader: Shader
var _metal_sparks: CPUParticles3D = null
var _metal_sparks_mat: StandardMaterial3D = null
var _targets: Array[CombatTargetCore] = []
var suppress_standard_loot: bool = false
var _target_model_kinds: Dictionary = {}
var _target_tints: Dictionary = {}
var _target_archetypes: Dictionary = {}
var _bestiary_ai: Dictionary = {}
var _target_views: Dictionary = {}
var _drop_views: Dictionary = {}
var _carryables: Array[CarryableEntityCore] = []
var _carryable_views: Dictionary = {}
var _pushable_boxes: Array[PushableBoxCore] = []
var _pushable_box_views: Dictionary = {}
var _puzzle_core: DungeonPuzzleCore
var _puzzle_views: Dictionary = {}
var _magic_views: Dictionary = {}
var _room_sign_labels: Array[Label3D] = []
var _spell_bursts: Array[Dictionary] = []
var _floating_numbers: Array[Dictionary] = []
var _show_target_labels: bool = true
var _north_gate_open_override: bool = false
var _tutorial_gate_controlled: bool = false
var _use_cyclops_puzzle_visuals: bool = false


func set_cyclops_puzzle_visuals(enabled: bool) -> void:
	_use_cyclops_puzzle_visuals = enabled


func _create_cyclops_puzzle_block(block_name: String, size: Vector3, mat: Material) -> CyclopsBlock:
	var block := CyclopsBlock.new()
	block.name = block_name
	block.collision_layer = 0
	block.collision_mask = 0
	if mat != null:
		block.materials = [mat]
	var bounds := AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	var vol := ConvexVolume.new()
	vol.init_block(bounds, Transform2D.IDENTITY, 0 if mat != null else -1)
	vol.translate(-bounds.position)
	block.mesh_vector_data = vol.to_mesh_vector_data()
	block.position = bounds.position
	return block


func _init(
	arena_root: Node3D,
	layout_config: ArenaLayoutConfig = null,
	loot_system: LootSystemCore = null
) -> void:
	_arena_root = arena_root
	set_loot_system(loot_system)
	_loot_feedback_bridge = ArenaLootFeedbackBridge.new(self)
	_magic_feedback_bridge = ArenaMagicFeedbackBridge.new(self)
	_interaction_feedback_bridge = ArenaInteractionFeedbackBridge.new(self)
	if ResourceLoader.exists(PATH_RETRO_SHADER):
		_retro_shader = load(PATH_RETRO_SHADER) as Shader
	if layout_config != null:
		setup_targets_from_config(layout_config)


func get_loot_feedback_port() -> LootFeedbackPort:
	return _loot_feedback_bridge


func get_magic_feedback_port() -> MagicFeedbackPort:
	return _magic_feedback_bridge


func set_magic_visual_adapter(adapter: GodotMagicVisualAdapter) -> void:
	_magic_visual_adapter = adapter
	if _magic_views.has("active_ring"):
		var active_data: Dictionary = _magic_views.get("active_ring", {})
		var active_root: Node3D = active_data.get("root") as Node3D
		if active_root != null:
			active_root.visible = false


func get_magic_visual_adapter() -> GodotMagicVisualAdapter:
	return _magic_visual_adapter


func get_interaction_feedback_port() -> InteractionFeedbackPort:
	return _interaction_feedback_bridge


func set_loot_system(loot_system: LootSystemCore) -> void:
	_loot_system_ref = weakref(loot_system) if loot_system != null else null


func _get_loot_system() -> LootSystemCore:
	return _loot_system_ref.get_ref() as LootSystemCore if _loot_system_ref != null else null


func set_magic_caster(magic_caster: MagicCasterCore) -> void:
	_magic_caster_ref = weakref(magic_caster) if magic_caster != null else null


func _get_magic_caster() -> MagicCasterCore:
	return _magic_caster_ref.get_ref() as MagicCasterCore if _magic_caster_ref != null else null


func setup_targets_from_config(layout_config: ArenaLayoutConfig) -> void:
	_clear_dynamic_arena_children()
	_targets.clear()
	_target_model_kinds.clear()
	_target_tints.clear()
	_target_archetypes.clear()
	_bestiary_ai.clear()
	_target_views.clear()
	_drop_views.clear()
	_pushable_boxes.clear()
	_pushable_box_views.clear()
	_floating_numbers.clear()
	var loot_sys: LootSystemCore = _loot_system_ref.get_ref() as LootSystemCore if _loot_system_ref != null else null
	if loot_sys != null:
		loot_sys.clear_active_drops()

	if layout_config == null:
		return

	_tutorial_gate_controlled = false
	_north_gate_open_override = layout_config.is_north_gate_open()

	var spawns: Array[Dictionary] = layout_config.get_combat_target_spawns()
	for info in spawns:
		var target_id: String = str(info.get("id", "target"))
		var archetype_id: String = str(info.get("archetype_id", ""))
		if not archetype_id.is_empty() and EnemyBestiaryCatalog.has_archetype(archetype_id):
			var spawn_pos_arch: Vector3 = info.get("position", Vector3.ZERO)
			var respawn_sec_arch: float = float(info.get("respawn_seconds", 3.0))
			spawn_bestiary_enemy(archetype_id, target_id, spawn_pos_arch, respawn_sec_arch)
			continue

		var display_name: String = str(info.get("display_name", target_id))
		var max_hp: int = int(info.get("max_hp", 60))
		var defense: int = int(info.get("defense", 0))
		var immortal: bool = bool(info.get("is_immortal", false))
		var stationary: bool = bool(info.get("is_stationary", false))
		var raw_kb_mult: Variant = info.get("knockback_multiplier", 1.0)
		var kb_mult: float = float(raw_kb_mult) if raw_kb_mult != null else 1.0
		var raw_kb_damp: Variant = info.get("knockback_damping", -1.0)
		var kb_damping: float = float(raw_kb_damp) if raw_kb_damp != null else -1.0
		var spawn_pos: Vector3 = info.get("position", Vector3.ZERO)
		var respawn_sec: float = float(info.get("respawn_seconds", 3.0))
		_target_model_kinds[target_id] = str(info.get("model_kind", "AUTO"))

		var core_target := CombatTargetCore.new(
			target_id,
			display_name,
			max_hp,
			defense,
			immortal,
			spawn_pos,
			respawn_sec
		)
		core_target.set_stationary(stationary)
		core_target.set_knockback_multiplier(kb_mult)
		core_target.set_knockback_damping(kb_damping)
		_targets.append(core_target)
		_build_target_view(core_target)

	_setup_carryables_and_puzzles(layout_config)


func get_targets() -> Array[CombatTargetCore]:
	return _targets


func get_target_by_id(target_id: String) -> CombatTargetCore:
	for t in _targets:
		if t != null and t.get_target_id() == target_id:
			return t
	return null


func apply_modular_spell_hit(
	target_id: String,
	damage: int,
	hit_dir: Vector3,
	is_heavy: bool = false
) -> void:
	var target: CombatTargetCore = get_target_by_id(target_id)
	if target == null or target.is_defeated():
		return
	var swing_id: int = int(Time.get_ticks_msec()) + randi_range(1, 999)
	var kb_fx32: int = 1600 if is_heavy else 900
	var hitstop: int = 3 if is_heavy else 0
	var applied: int = target.apply_hit(swing_id, maxi(1, damage), hit_dir, kb_fx32, hitstop, 8)
	if applied > 0:
		if is_heavy:
			target.mark_heavy_hit()
		on_hit_landed(target_id, applied, target.get_current_position(), is_heavy)
		if target.is_defeated():
			on_target_defeated(target_id, target.get_current_position())


func spawn_bestiary_enemy(
	archetype_id: String,
	target_id: String,
	spawn_pos: Vector3,
	respawn_seconds: float = 3.0
) -> Dictionary:
	var data: Dictionary = EnemyBestiaryCatalog.get_archetype_data(archetype_id)
	var core_target: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		archetype_id,
		target_id,
		spawn_pos,
		respawn_seconds
	)
	var ai_core: EnemyAICore = EnemyBestiaryCatalog.create_ai_core(archetype_id, spawn_pos)
	_target_archetypes[target_id] = str(data.get("archetype_id", archetype_id))
	_target_model_kinds[target_id] = str(data.get("model_kind", "ORC"))
	_target_tints[target_id] = data.get("tint_color", Color.WHITE)
	_bestiary_ai[target_id] = ai_core
	_targets.append(core_target)
	_build_target_view(core_target)
	return {
		"target": core_target,
		"ai": ai_core,
	}


func spawn_horde_enemy(
	archetype_id: String,
	target_id: String,
	spawn_pos: Vector3,
	respawn_seconds: float = 9999.0
) -> Dictionary:
	var data: Dictionary = EnemyBestiaryCatalog.get_archetype_data(archetype_id)
	var core_target: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		archetype_id,
		target_id,
		spawn_pos,
		respawn_seconds
	)
	var ai_core: EnemyAICore = EnemyBestiaryCatalog.create_horde_ai_core(archetype_id, spawn_pos)
	_target_archetypes[target_id] = str(data.get("archetype_id", archetype_id))
	_target_model_kinds[target_id] = str(data.get("model_kind", "ORC"))
	_target_tints[target_id] = data.get("tint_color", Color.WHITE)
	_bestiary_ai[target_id] = ai_core
	_targets.append(core_target)
	_build_target_view(core_target)
	return {
		"target": core_target,
		"ai": ai_core,
	}


func get_bestiary_ai(target_id: String) -> EnemyAICore:
	return _bestiary_ai.get(target_id) as EnemyAICore


func step_bestiary_ai(delta: float, player_pos: Vector3, player_alive: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var alive_positions: Array[Vector3] = []
	for t in _targets:
		if t != null and not t.is_defeated() and _bestiary_ai.has(t.get_target_id()):
			alive_positions.append(t.get_current_position())

	for target in _targets:
		if target == null:
			continue
		var tid: String = target.get_target_id()
		var ai_core: EnemyAICore = _bestiary_ai.get(tid) as EnemyAICore
		if ai_core == null:
			continue
		if not target.is_defeated():
			ai_core.set_current_position(target.get_current_position())
		var tick_res: Dictionary = ai_core.tick(delta, player_pos, player_alive, not target.is_defeated())
		if not target.is_defeated():
			var next_pos: Vector3 = ai_core.get_current_position()
			var neighbors: Array[Vector3] = []
			for ap in alive_positions:
				if ap.distance_squared_to(next_pos) > 0.0001:
					neighbors.append(ap)
			var sep: Vector3 = HordeSteeringCore.compute_separation_offset(next_pos, neighbors, 1.25, 2.6)
			next_pos += sep * delta
			ai_core.set_current_position(next_pos)
			target.set_current_position(next_pos)
		if bool(tick_res.get("spawn_projectile", false)):
			events.append({
				"target_id": tid,
				"archetype_id": _target_archetypes.get(tid, ""),
				"tick": tick_res,
			})
	return events


func register_pushable_box(box: PushableBoxCore) -> void:
	if box == null or _pushable_boxes.has(box):
		return
	_pushable_boxes.append(box)
	if _arena_root != null and not _pushable_box_views.has(box.get_box_id()):
		var box_view := GodotPushableBox.new()
		box_view.name = "PushableBox_" + box.get_box_id()
		box_view.use_cyclops_visual = _use_cyclops_puzzle_visuals
		box_view.bind_core(box)
		_arena_root.add_child(box_view)
		_pushable_box_views[box.get_box_id()] = box_view


func register_existing_pushable_box_view(box_view: GodotPushableBox) -> void:
	if box_view == null:
		return
	var core: PushableBoxCore = box_view.get_core()
	if core == null:
		return
	if not _pushable_boxes.has(core):
		_pushable_boxes.append(core)
	_pushable_box_views[core.get_box_id()] = box_view


func get_pushable_boxes() -> Array[PushableBoxCore]:
	return _pushable_boxes


func evaluate_puzzles_only(player_pos: Vector3) -> void:
	if _puzzle_core != null:
		_puzzle_core.evaluate_puzzles(player_pos, _carryables, _interaction_feedback_bridge, _pushable_boxes)


func step_pushable_boxes(
	player_pos: Vector3,
	player_move_dir: Vector3,
	delta: float,
	arena_config: ArenaLayoutConfig = null
) -> bool:
	var any_moved: bool = false
	for box in _pushable_boxes:
		if box != null and box.try_push(player_pos, player_move_dir, delta, arena_config, _pushable_boxes):
			any_moved = true
	if _puzzle_core != null:
		_puzzle_core.evaluate_puzzles(player_pos, _carryables, _interaction_feedback_bridge, _pushable_boxes)
	return any_moved


func get_living_target_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for t in _targets:
		if t != null and not t.is_defeated():
			out.append(t.get_current_position())
	return out


func register_external_target(target: CombatTargetCore, host_node: Node3D = null) -> void:
	if target == null:
		return
	if not _targets.has(target):
		_targets.append(target)
	if host_node != null and host_node.has_signal("defeated"):
		var cb := Callable(self, "_on_external_boss_defeated")
		if not host_node.is_connected("defeated", cb):
			host_node.connect("defeated", cb)


func _on_external_boss_defeated(_boss_node: Node3D, world_pos: Vector3, gil_amount: int, magicite_count: int) -> void:
	var ls: LootSystemCore = _get_loot_system()
	if ls == null:
		return
	ls.spawn_boss_loot_burst(world_pos, gil_amount, magicite_count)


func get_active_floating_number_count() -> int:
	return _floating_numbers.size()


func get_active_drop_view_count() -> int:
	return _drop_views.size()


func get_carryables() -> Array[CarryableEntityCore]:
	return _carryables


func get_puzzle_core() -> DungeonPuzzleCore:
	return _puzzle_core


func register_carryables_into(lift_core: LiftAndCarryCore) -> void:
	if lift_core == null:
		return
	for item in _carryables:
		lift_core.register_carryable(item)


func set_show_target_labels(enabled: bool) -> void:
	_show_target_labels = enabled
	for sign_lbl in _room_sign_labels:
		if sign_lbl != null and is_instance_valid(sign_lbl):
			sign_lbl.visible = enabled


func set_tutorial_stage_state(_stage_idx: int, north_gate_open: bool) -> void:
	var was_open: bool = _north_gate_open_override
	_tutorial_gate_controlled = true
	_north_gate_open_override = north_gate_open
	_sync_north_gate_blocker_body(north_gate_open)
	var closed_wall: Node3D = _puzzle_views.get("closed_wall") as Node3D
	if closed_wall != null and is_instance_valid(closed_wall):
		closed_wall.visible = not north_gate_open
	if not was_open and north_gate_open and _arena_root != null:
		_spawn_floating_text(
			"¡PUERTA NORTE ABIERTA! ▲\nCruza el arco norte para ir al siguiente Stage",
			Vector3(0.0, 2.2, -4.4),
			Color(0.38, 1.0, 0.55, 1.0),
			40
		)


func _sync_north_gate_blocker_body(north_gate_open: bool) -> void:
	if _arena_root == null:
		return
	var blocker := _arena_root.find_child("stage_north_gate_blocker", true, false) as StaticBody3D
	if blocker == null:
		blocker = _arena_root.find_child("WallBody_stage_north_gate_blocker", true, false) as StaticBody3D
	if blocker != null and is_instance_valid(blocker):
		blocker.visible = false
		for child in blocker.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = north_gate_open


func _clear_dynamic_arena_children() -> void:
	if _arena_root == null:
		return
	var to_remove: Array[Node] = []
	for child in _arena_root.get_children():
		if child.name == "ArenaFloor" or child.name == "PlayerCharacter" or child.name == "ElCruzadoCharacter" or child.name == "LevelGeometry" or child.name == "LevelDecor" or child.name == "ArenaMetalSparks":
			continue
		to_remove.append(child)
	for node in to_remove:
		_arena_root.remove_child(node)
		if node.is_inside_tree() or _arena_root.is_inside_tree():
			node.queue_free()
		else:
			node.free()


func is_showing_target_labels() -> bool:
	return _show_target_labels


func sync_visuals(delta: float) -> void:
	for target in _targets:
		var target_id: String = target.get_target_id()
		if not _target_views.has(target_id):
			continue
		var view_data: Dictionary = _target_views[target_id]
		var root_node: Node3D = view_data.get("root") as Node3D
		var materials: Array = view_data.get("materials", [])
		var anim_player: AnimationPlayer = view_data.get("anim_player") as AnimationPlayer
		var status_label: Label3D = view_data.get("label") as Label3D

		if root_node != null:
			root_node.position = target.get_current_position()
			root_node.visible = not target.is_defeated()
			var ai_core: EnemyAICore = _bestiary_ai.get(target_id) as EnemyAICore
			if ai_core != null:
				root_node.rotation.y = ai_core.get_facing_rad()

		var base_tint: Color = view_data.get("base_tint", Color.WHITE)
		var flashing: bool = target.is_flashing()
		for mat_obj in materials:
			if mat_obj is ShaderMaterial:
				var sm := mat_obj as ShaderMaterial
				sm.set_shader_parameter("albedo_color", Color(2.4, 0.75, 0.75, 1.0) if flashing else base_tint)
			elif mat_obj is StandardMaterial3D:
				var bm := mat_obj as StandardMaterial3D
				bm.emission_enabled = flashing
				if flashing:
					bm.emission = Color(1.0, 0.35, 0.25)

		if anim_player != null:
			var hit_clip: String = "Hit_A" if anim_player.has_animation("Hit_A") else ("hit" if anim_player.has_animation("hit") else "")
			var idle_clip: String = "idle" if anim_player.has_animation("idle") else ("Idle" if anim_player.has_animation("Idle") else "")
			var desired_clip: String = hit_clip if (flashing and hit_clip != "") else idle_clip
			if desired_clip != "" and anim_player.has_animation(desired_clip) and anim_player.current_animation != desired_clip:
				anim_player.play(desired_clip)

		if status_label != null:
			status_label.visible = _show_target_labels
			if target.is_immortal():
				status_label.text = "%s\n[IMMORTAL | DMG: %d]" % [
					target.get_display_name(),
					target.get_total_damage_taken()
				]
			elif target_id.begins_with("treasure_chest"):
				status_label.text = "%s\n[Golpea con A para abrir]" % target.get_display_name()
			else:
				status_label.text = "%s\nHP: %d / %d" % [
					target.get_display_name(),
					target.get_current_hp(),
					target.get_max_hp()
				]

	_sync_carryable_and_puzzle_views()
	_sync_magic_views(delta)
	_sync_loot_drop_views()
	_step_floating_damage_numbers(delta)


func on_hit_landed(
	_target_id: String,
	damage: int,
	world_position: Vector3,
	is_heavy_hit: bool,
	surface_material: String = "metal"
) -> void:
	_spawn_floating_text(
		str(damage) + ("!" if is_heavy_hit else ""),
		world_position + Vector3(0.0, 1.65, 0.0),
		Color(1.0, 0.72, 0.18, 1.0) if is_heavy_hit else Color(1.0, 0.98, 0.85, 1.0),
		46 if is_heavy_hit else 36
	)
	if surface_material == "metal":
		spawn_metal_sparks(world_position + Vector3(0.0, 0.8, 0.0))


func spawn_metal_sparks(pos: Vector3) -> void:
	if _metal_sparks == null:
		_build_arena_metal_sparks()
	if _metal_sparks != null:
		_metal_sparks.position = pos
		if _metal_sparks.is_inside_tree():
			_metal_sparks.restart()
		_metal_sparks.emitting = true


func get_metal_sparks() -> CPUParticles3D:
	return _metal_sparks


func _build_arena_metal_sparks() -> void:
	if _arena_root == null or _metal_sparks != null:
		return
	_metal_sparks = CPUParticles3D.new()
	_metal_sparks.name = "ArenaMetalSparks"
	_metal_sparks.emitting = false
	_metal_sparks.one_shot = true
	_metal_sparks.explosiveness = 0.95
	_metal_sparks.lifetime = 0.20
	_metal_sparks.amount = 16
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.04, 0.04, 0.12)
	_metal_sparks_mat = StandardMaterial3D.new()
	_metal_sparks_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_metal_sparks_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_metal_sparks_mat.albedo_color = Color(1.0, 0.95, 0.45)
	spark_mesh.material = _metal_sparks_mat
	_metal_sparks.mesh = spark_mesh
	_metal_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_metal_sparks.spread = 65.0
	_metal_sparks.initial_velocity_min = 4.0
	_metal_sparks.initial_velocity_max = 7.0
	_metal_sparks.gravity = Vector3(0.0, -12.0, 0.0)
	_arena_root.add_child(_metal_sparks)


func on_target_defeated(target_id: String, world_position: Vector3) -> void:
	var ls: LootSystemCore = _get_loot_system()
	if ls != null and not suppress_standard_loot:
		ls.spawn_loot_burst_for_source(target_id, world_position, 0.0)
	for target in _targets:
		if target != null and target.get_target_id() == target_id:
			var xp: int = target.consume_xp_reward()
			if xp > 0:
				PlayerSessionCore.get_party_roster().grant_party_xp(xp)
			break


func on_target_respawned(_target_id: String, _world_position: Vector3) -> void:
	pass


func handle_loot_spawned(
	drop_id: int,
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	world_position: Vector3
) -> void:
	if _arena_root == null or _drop_views.has(drop_id):
		return

	var drop_root := Node3D.new()
	drop_root.name = "LootDrop_%d" % drop_id
	drop_root.position = world_position

	var item_pivot := Node3D.new()
	item_pivot.name = "ItemMeshPivot"
	item_pivot.position = Vector3(0.0, 0.18, 0.0)
	drop_root.add_child(item_pivot)

	var item_color: Color = _resolve_loot_color(category, item_id)
	var glb_path: String = _resolve_loot_glb_path(category, item_id, amount)
	var tex_path: String = PATH_KENNEY_TEX if glb_path.contains("kenney_dungeon") else PATH_DUNGEON_TEX
	var instantiated_glb: Node3D = _try_instantiate_glb(glb_path, tex_path, item_color if category == LootDropConfig.CATEGORY_MAGICITE else Color.WHITE, [])

	if instantiated_glb != null:
		instantiated_glb.scale = Vector3(0.85, 0.85, 0.85)
		item_pivot.add_child(instantiated_glb)
		if category == LootDropConfig.CATEGORY_MAGICITE:
			## Añadir halo elemental alrededor del contenedor de Magicite
			var aura_inst := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.24
			sphere.height = 0.48
			var aura_mat := StandardMaterial3D.new()
			aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			aura_mat.albedo_color = Color(item_color.r, item_color.g, item_color.b, 0.48)
			sphere.material = aura_mat
			aura_inst.mesh = sphere
			aura_inst.position = Vector3(0.0, 0.18, 0.0)
			item_pivot.add_child(aura_inst)
	else:
		var mesh_inst := MeshInstance3D.new()
		var item_mat := StandardMaterial3D.new()
		item_mat.albedo_color = item_color
		var sphere := SphereMesh.new()
		sphere.radius = 0.18
		sphere.height = 0.36
		sphere.material = item_mat
		mesh_inst.mesh = sphere
		item_pivot.add_child(mesh_inst)

	var label := Label3D.new()
	label.name = "LootNameLabel"
	label.text = display_name
	label.position = Vector3(0.0, 0.65, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.font_size = 20
	label.outline_size = 5
	label.modulate = item_color.lightened(0.35)
	drop_root.add_child(label)

	var shadow_inst := MeshInstance3D.new()
	shadow_inst.name = "LootBlobShadow"
	var shadow_cyl := CylinderMesh.new()
	shadow_cyl.top_radius = 0.22
	shadow_cyl.bottom_radius = 0.22
	shadow_cyl.height = 0.01
	shadow_cyl.radial_segments = 8
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.albedo_color = Color(0.02, 0.02, 0.05, 0.55)
	shadow_cyl.material = shadow_mat
	shadow_inst.mesh = shadow_cyl
	drop_root.add_child(shadow_inst)

	_arena_root.add_child(drop_root)
	_drop_views[drop_id] = {
		"root": drop_root,
		"pivot": item_pivot,
		"shadow": shadow_inst
	}


func handle_loot_collected(
	drop_id: int,
	_category: String,
	_item_id: String,
	display_name: String,
	amount: int,
	world_position: Vector3
) -> void:
	_remove_drop_view(drop_id)
	_spawn_floating_text(
		"+%d %s" % [amount, display_name],
		world_position + Vector3(0.0, 1.15, 0.0),
		Color(0.35, 1.0, 0.55, 1.0),
		32
	)


func _build_target_view(target: CombatTargetCore) -> void:
	if _arena_root == null:
		return

	var target_id: String = target.get_target_id()
	var root := Node3D.new()
	root.name = "Target_" + target_id
	root.position = target.get_current_position()

	var model_kind: String = _target_model_kinds.get(target_id, "AUTO")
	if model_kind == "AUTO" or model_kind.is_empty():
		if target_id.begins_with("treasure_chest") or target_id.begins_with("chest"):
			model_kind = "CHEST"
		elif target.is_immortal():
			model_kind = "DUMMY"
		elif target_id.ends_with("right"):
			model_kind = "ORC_LARGE"
		else:
			model_kind = "ORC"

	var is_chest: bool = (model_kind == "CHEST")
	var glb_path: String = PATH_KENNEY_ORC_GLB
	var tex_path: String = PATH_KENNEY_TEX
	var model_scale := Vector3(1.15, 1.15, 1.15)

	match model_kind:
		"CHEST":
			glb_path = PATH_KENNEY_CHEST_GLB
			tex_path = PATH_KENNEY_TEX
			model_scale = Vector3(1.15, 1.15, 1.15)
		"DUMMY":
			glb_path = PATH_BARREL_DUMMY_GLB
			tex_path = PATH_DUNGEON_TEX
			model_scale = Vector3(0.85, 0.85, 0.85)
		"ORC_LARGE":
			glb_path = PATH_KENNEY_ORC_GLB
			tex_path = PATH_KENNEY_TEX
			model_scale = Vector3(1.22, 1.22, 1.22)
		"SKELETON_WARRIOR":
			glb_path = PATH_SKELETON_WARRIOR_GLB
			tex_path = PATH_SKELETON_TEX
			model_scale = Vector3(1.12, 1.12, 1.12)
		"SKELETON_MINION":
			glb_path = PATH_SKELETON_MINION_GLB
			tex_path = PATH_SKELETON_TEX
			model_scale = Vector3(1.08, 1.08, 1.08)
		"ORC", _:
			glb_path = PATH_KENNEY_ORC_GLB
			tex_path = PATH_KENNEY_TEX
			model_scale = Vector3(1.15, 1.15, 1.15)

	var base_tint: Color = _target_tints.get(target_id, Color.WHITE)
	var collected_materials: Array = []
	var anim_player: AnimationPlayer = null
	var glb_inst: Node3D = _try_instantiate_glb(glb_path, tex_path, base_tint, collected_materials)

	if glb_inst != null:
		glb_inst.name = "KenneyTargetModel"
		glb_inst.scale = model_scale
		root.add_child(glb_inst)
		anim_player = _find_animation_player(glb_inst)
		if anim_player != null:
			if anim_player.has_animation("idle"):
				anim_player.play("idle")
			elif anim_player.has_animation("Idle"):
				anim_player.play("Idle")
	else:
		var fallback_mat := StandardMaterial3D.new()
		fallback_mat.albedo_color = Color(0.75, 0.35, 0.28)
		collected_materials.append(fallback_mat)
		var fallback_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.35
		cap.height = 1.15
		cap.material = fallback_mat
		fallback_mesh.mesh = cap
		fallback_mesh.position = Vector3(0.0, 0.60, 0.0)
		root.add_child(fallback_mesh)

	var shadow_inst := MeshInstance3D.new()
	shadow_inst.name = "TargetBlobShadow"
	var shadow_cyl := CylinderMesh.new()
	shadow_cyl.top_radius = 0.42
	shadow_cyl.bottom_radius = 0.42
	shadow_cyl.height = 0.01
	shadow_cyl.radial_segments = 10
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.albedo_color = Color(0.02, 0.02, 0.05, 0.58)
	shadow_cyl.material = shadow_mat
	shadow_inst.mesh = shadow_cyl
	shadow_inst.position = Vector3(0.0, 0.015, 0.0)
	root.add_child(shadow_inst)

	var label := Label3D.new()
	label.name = "TargetStatusLabel"
	label.position = Vector3(0.0, 1.25 if is_chest else 1.75, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.font_size = 24
	label.outline_size = 6
	label.modulate = Color(1.0, 0.88, 0.35) if is_chest else (
		Color(0.95, 0.95, 0.65) if target.is_immortal() else Color(1.0, 0.85, 0.85)
	)
	root.add_child(label)

	_arena_root.add_child(root)
	if not is_chest:
		var hurtbox := Area3D.new()
		hurtbox.name = "SpellHurtbox"
		hurtbox.monitoring = true
		hurtbox.monitorable = true
		hurtbox.add_to_group("enemies")
		hurtbox.set_meta("combat_target_id", target_id)
		var hshape := CollisionShape3D.new()
		var hcap := CapsuleShape3D.new()
		hcap.radius = 0.55
		hcap.height = 1.4
		hshape.shape = hcap
		hshape.position = Vector3(0.0, 0.75, 0.0)
		hurtbox.add_child(hshape)
		root.add_child(hurtbox)

	_target_views[target_id] = {
		"root": root,
		"materials": collected_materials,
		"anim_player": anim_player,
		"label": label,
		"base_tint": base_tint
	}


func _try_instantiate_glb(
	glb_path: String,
	fallback_tex_path: String,
	tint_color: Color,
	out_materials: Array
) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	_apply_retro_shader_recursive(inst, fallback_tex_path, tint_color, out_materials)
	return inst


func _apply_retro_shader_recursive(
	node: Node,
	fallback_tex_path: String,
	tint_color: Color,
	out_materials: Array
) -> void:
	if node is MeshInstance3D:
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.mesh != null and _retro_shader != null:
			var surface_count: int = mesh_inst.mesh.get_surface_count()
			for idx in range(surface_count):
				var orig_mat: Material = mesh_inst.get_active_material(idx)
				var shader_mat := ShaderMaterial.new()
				shader_mat.shader = _retro_shader
				shader_mat.set_shader_parameter("color_steps", 32.0)

				var assigned_tex: Texture2D = null
				if orig_mat is BaseMaterial3D:
					assigned_tex = (orig_mat as BaseMaterial3D).albedo_texture
				if assigned_tex == null and ResourceLoader.exists(fallback_tex_path):
					assigned_tex = load(fallback_tex_path) as Texture2D

				shader_mat.set_shader_parameter("albedo_color", tint_color)
				if assigned_tex != null:
					shader_mat.set_shader_parameter("albedo_texture", assigned_tex)
					shader_mat.set_shader_parameter("use_albedo_texture", true)
				mesh_inst.set_surface_override_material(idx, shader_mat)
				out_materials.append(shader_mat)

	for child in node.get_children():
		_apply_retro_shader_recursive(child, fallback_tex_path, tint_color, out_materials)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _resolve_loot_glb_path(category: String, item_id: String, amount: int) -> String:
	match category:
		LootDropConfig.CATEGORY_GIL:
			return PATH_COIN_STACK_GLB if amount >= 40 else PATH_COIN_GLB
		LootDropConfig.CATEGORY_CONSUMABLE:
			return PATH_POTION_GREEN_GLB
		LootDropConfig.CATEGORY_MAGICITE:
			return PATH_BOTTLE_AMBER_GLB
		_:
			if item_id == LootDropConfig.ITEM_CRYSTAL_ORE:
				return PATH_KEY_GLB
			return PATH_COIN_STACK_GLB


func _sync_loot_drop_views() -> void:
	var ls: LootSystemCore = _get_loot_system()
	if ls == null:
		return

	var active_ids: Dictionary = {}
	for drop in ls.get_active_drops():
		if drop == null or drop.is_collected():
			continue
		var drop_id: int = drop.get_drop_id()
		active_ids[drop_id] = true

		if not _drop_views.has(drop_id):
			handle_loot_spawned(
				drop_id,
				drop.get_category(),
				drop.get_item_id(),
				drop.get_display_name(),
				drop.get_amount(),
				drop.get_position()
			)

		if _drop_views.has(drop_id):
			var view_data: Dictionary = _drop_views[drop_id]
			var root_node: Node3D = view_data.get("root") as Node3D
			var pivot_node: Node3D = view_data.get("pivot") as Node3D
			var shadow_node: MeshInstance3D = view_data.get("shadow") as MeshInstance3D

			if root_node != null:
				root_node.position = drop.get_position()
			if pivot_node != null:
				pivot_node.rotation.y = drop.get_spin_angle_rad()
			if shadow_node != null:
				var height_over_ground: float = maxf(0.0, drop.get_position().y - drop.get_ground_y())
				shadow_node.position = Vector3(0.0, -height_over_ground + 0.015, 0.0)
				var s_factor: float = clampf(1.0 - (height_over_ground * 0.25), 0.45, 1.0)
				shadow_node.scale = Vector3(s_factor, 1.0, s_factor)

	var current_keys: Array = _drop_views.keys()
	for existing_id in current_keys:
		if not active_ids.has(existing_id):
			_remove_drop_view(int(existing_id))


func _remove_drop_view(drop_id: int) -> void:
	if not _drop_views.has(drop_id):
		return
	var view_data: Dictionary = _drop_views[drop_id]
	var root_node: Node3D = view_data.get("root") as Node3D
	if root_node != null and is_instance_valid(root_node):
		if root_node.get_parent() != null:
			root_node.get_parent().remove_child(root_node)
		root_node.free()
	_drop_views.erase(drop_id)


func _resolve_loot_color(category: String, item_id: String) -> Color:
	if category == LootDropConfig.CATEGORY_GIL:
		return Color(1.0, 0.84, 0.18)
	if category == LootDropConfig.CATEGORY_MAGICITE:
		match item_id:
			LootDropConfig.ITEM_MAGICITE_FIRE:
				return Color(1.0, 0.34, 0.22)
			LootDropConfig.ITEM_MAGICITE_BLIZZARD:
				return Color(0.32, 0.78, 1.0)
			LootDropConfig.ITEM_MAGICITE_THUNDER:
				return Color(0.98, 0.92, 0.25)
			LootDropConfig.ITEM_MAGICITE_CURE:
				return Color(0.35, 0.95, 0.48)
			_:
				return Color(0.85, 0.65, 1.0)
	if category == LootDropConfig.CATEGORY_CONSUMABLE:
		return Color(0.28, 0.88, 0.52)
	if item_id == LootDropConfig.ITEM_CRYSTAL_ORE:
		return Color(0.48, 0.86, 0.98)
	return Color(0.82, 0.56, 0.32)


func _spawn_floating_text(
	text_value: String,
	start_pos: Vector3,
	color: Color,
	font_size_px: int
) -> void:
	if _arena_root == null:
		return

	var dmg_label := Label3D.new()
	dmg_label.name = "FloatingDamageNumber"
	dmg_label.text = text_value
	dmg_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dmg_label.no_depth_test = true
	dmg_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dmg_label.font_size = font_size_px
	dmg_label.outline_size = 10
	dmg_label.modulate = color
	dmg_label.outline_modulate = Color(0.12, 0.05, 0.02, 1.0)
	dmg_label.position = start_pos
	_arena_root.add_child(dmg_label)

	_floating_numbers.append({
		"node": dmg_label,
		"elapsed": 0.0,
		"duration": 0.70,
		"start_pos": start_pos,
		"velocity": Vector3(0.0, 2.3, 0.0)
	})


func _step_floating_damage_numbers(delta: float) -> void:
	if _floating_numbers.is_empty():
		return

	var remaining: Array[Dictionary] = []
	for item in _floating_numbers:
		var node: Label3D = item.get("node") as Label3D
		var elapsed: float = float(item.get("elapsed", 0.0)) + delta
		var duration: float = float(item.get("duration", 0.65))
		var vel: Vector3 = item.get("velocity", Vector3.ZERO)

		if node == null or not is_instance_valid(node):
			continue

		if elapsed >= duration:
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
			continue

		vel.y -= 5.2 * delta
		node.position += vel * delta
		var alpha: float = clampf(1.0 - (elapsed / duration), 0.0, 1.0)
		var c: Color = node.modulate
		c.a = alpha
		node.modulate = c

		item["elapsed"] = elapsed
		item["velocity"] = vel
		remaining.append(item)

	_floating_numbers = remaining


func _setup_carryables_and_puzzles(layout_config: ArenaLayoutConfig) -> void:
	_carryables.clear()
	_carryable_views.clear()
	_puzzle_views.clear()

	if layout_config == null:
		return

	## 1. Instanciar objetos levantables independientes (Barriles y Llave de Cristal)
	for info in layout_config.get_carryable_spawns():
		var cid: String = str(info.get("id", "prop"))
		var cname: String = str(info.get("display_name", cid))
		var ckind: String = str(info.get("kind", LiftCarryConfig.KIND_BARREL))
		var cpos: Vector3 = info.get("position", Vector3.ZERO)

		var entity := CarryableEntityCore.new(cid, cname, ckind, cpos, null)
		_carryables.append(entity)
		_build_carryable_prop_view(entity)

	## 2. Registrar también a los Esqueletos vivos como entidades levantables con [X]
	for target in _targets:
		if target != null and not target.is_immortal() and not target.is_stationary():
			var enemy_carry := CarryableEntityCore.new(
				"carry_" + target.get_target_id(),
				target.get_display_name(),
				LiftCarryConfig.KIND_ENEMY,
				target.get_current_position(),
				target
			)
			_carryables.append(enemy_carry)

	## 3. Instanciar Interruptor de Peso, Pedestal de Cristal y Reja de Mazmorra si existen
	var sw_pos: Vector3 = layout_config.get_weight_switch_position()
	var ped_pos: Vector3 = layout_config.get_crystal_pedestal_position()
	var gate_pos: Vector3 = layout_config.get_north_gate_position()
	var has_sw: bool = (layout_config != null and layout_config.has_weight_switch())
	var has_ped: bool = (layout_config != null and layout_config.has_crystal_pedestal())

	_puzzle_core = DungeonPuzzleCore.new(sw_pos, ped_pos, gate_pos, null, has_sw, has_ped)
	_build_puzzle_views(layout_config)
	_build_magic_views(layout_config)


func _build_carryable_prop_view(entity: CarryableEntityCore) -> void:
	if _arena_root == null or entity == null:
		return

	var root := Node3D.new()
	root.name = "Carryable_" + entity.get_entity_id()
	root.position = entity.get_position()

	var is_key: bool = (entity.get_kind() == LiftCarryConfig.KIND_CRYSTAL_KEY)
	if _use_cyclops_puzzle_visuals:
		var prop_mat := StandardMaterial3D.new()
		prop_mat.albedo_color = Color(0.28, 0.85, 1.0) if is_key else Color(0.62, 0.44, 0.25)
		var prop_size := Vector3(0.32, 0.45, 0.32) if is_key else Vector3(0.56, 0.65, 0.56)
		root.add_child(_create_cyclops_puzzle_block("CyclopsProp", prop_size, prop_mat))
	else:
		var glb_path: String = PATH_KEY_GLB if is_key else PATH_KENNEY_BARREL_GLB
		var tex_path: String = PATH_DUNGEON_TEX if is_key else PATH_KENNEY_TEX
		var glb_inst: Node3D = _try_instantiate_glb(glb_path, tex_path, Color(0.55, 0.95, 1.0) if is_key else Color.WHITE, [])

		if glb_inst != null:
			glb_inst.scale = Vector3(1.1, 1.1, 1.1) if is_key else Vector3(1.15, 1.15, 1.15)
			root.add_child(glb_inst)
			if is_key:
				var orb_inst := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.24
				sphere.height = 0.48
				var orb_mat := StandardMaterial3D.new()
				orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				orb_mat.albedo_color = Color(0.25, 0.88, 1.0, 0.52)
				sphere.material = orb_mat
				orb_inst.mesh = sphere
				orb_inst.position = Vector3(0.0, 0.25, 0.0)
				root.add_child(orb_inst)
		else:
			var mesh_inst := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.30
			cyl.bottom_radius = 0.30
			cyl.height = 0.65
			mesh_inst.mesh = cyl
			mesh_inst.position = Vector3(0.0, 0.32, 0.0)
			root.add_child(mesh_inst)

	var label := Label3D.new()
	label.name = "CarryableLabel"
	label.text = "%s\n[X: Levantar]" % entity.get_display_name()
	label.position = Vector3(0.0, 0.95, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.font_size = 20
	label.outline_size = 5
	label.modulate = Color(0.45, 0.95, 1.0) if is_key else Color(0.95, 0.85, 0.65)
	root.add_child(label)

	_arena_root.add_child(root)
	_carryable_views[entity.get_entity_id()] = {
		"root": root,
		"label": label
	}


func _build_puzzle_views(layout_config: ArenaLayoutConfig = null) -> void:
	if _arena_root == null or _puzzle_core == null:
		return

	var sw_mat: StandardMaterial3D = null
	var sw_label: Label3D = null
	var ped_mat: StandardMaterial3D = null
	var ped_label: Label3D = null
	var bars_pivot: Node3D = null
	var gate_label: Label3D = null

	var should_build_switch: bool = (layout_config == null or layout_config.has_weight_switch())
	var should_build_pedestal: bool = (layout_config == null or layout_config.has_crystal_pedestal())
	var should_build_gate: bool = (layout_config == null or layout_config.has_north_gate())

	## 1. Interruptor / Baldosa de Peso (con trap.glb de Kenney Mini-Dungeon)
	if should_build_switch:
		var sw_root := Node3D.new()
		sw_root.name = "PuzzleWeightSwitch"
		sw_root.position = _puzzle_core.get_switch_position()
		sw_mat = StandardMaterial3D.new()
		sw_mat.albedo_color = Color(0.85, 0.52, 0.18)
		if _use_cyclops_puzzle_visuals:
			sw_root.add_child(_create_cyclops_puzzle_block("WeightSwitchCyclops", Vector3(1.6, 0.14, 1.6), sw_mat))
		else:
			var sw_mesh := MeshInstance3D.new()
			var sw_cyl := CylinderMesh.new()
			sw_cyl.top_radius = 0.82
			sw_cyl.bottom_radius = 0.88
			sw_cyl.height = 0.10
			sw_cyl.material = sw_mat
			sw_mesh.mesh = sw_cyl
			sw_mesh.position = Vector3(0.0, 0.05, 0.0)
			sw_root.add_child(sw_mesh)

			var trap_inst: Node3D = _try_instantiate_glb(PATH_KENNEY_TRAP_GLB, PATH_KENNEY_TEX, Color.WHITE, [])
			if trap_inst != null:
				trap_inst.scale = Vector3(1.25, 1.0, 1.25)
				trap_inst.position = Vector3(0.0, 0.06, 0.0)
				sw_root.add_child(trap_inst)

		sw_label = Label3D.new()
		sw_label.text = "BALDOSA DE PESO [INACTIVA]"
		sw_label.position = Vector3(0.0, 0.85, 0.0)
		sw_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sw_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sw_label.font_size = 22
		sw_label.outline_size = 6
		sw_root.add_child(sw_label)
		_arena_root.add_child(sw_root)

	## 2. Pedestal de Llave de Cristal (con column.glb de Kenney Mini-Dungeon)
	if should_build_pedestal:
		var ped_root := Node3D.new()
		ped_root.name = "PuzzleCrystalPedestal"
		ped_root.position = _puzzle_core.get_pedestal_position()
		ped_mat = StandardMaterial3D.new()
		ped_mat.albedo_color = Color(0.32, 0.48, 0.68)
		if _use_cyclops_puzzle_visuals:
			ped_root.add_child(_create_cyclops_puzzle_block("PedestalCyclops", Vector3(0.95, 0.62, 0.95), ped_mat))
		else:
			var ped_mesh := MeshInstance3D.new()
			var ped_cyl := CylinderMesh.new()
			ped_cyl.top_radius = 0.45
			ped_cyl.bottom_radius = 0.55
			ped_cyl.height = 0.62
			ped_cyl.material = ped_mat
			ped_mesh.mesh = ped_cyl
			ped_mesh.position = Vector3(0.0, 0.31, 0.0)
			ped_root.add_child(ped_mesh)

			var col_inst: Node3D = _try_instantiate_glb(PATH_KENNEY_COLUMN_GLB, PATH_KENNEY_TEX, Color.WHITE, [])
			if col_inst != null:
				col_inst.scale = Vector3(0.85, 0.55, 0.85)
				ped_root.add_child(col_inst)

		ped_label = Label3D.new()
		ped_label.text = "PEDESTAL DE CRISTAL [BLOQUEADO]"
		ped_label.position = Vector3(0.0, 1.25, 0.0)
		ped_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ped_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		ped_label.font_size = 22
		ped_label.outline_size = 6
		ped_root.add_child(ped_label)
		_arena_root.add_child(ped_root)

	## 3. Puerta Norte Cyclops (Muro sólido si está bloqueada / Marco abierto si está abierta)
	var closed_wall: Node3D = null
	if should_build_gate:
		var gate_root := Node3D.new()
		gate_root.name = "PuzzleDungeonGate"
		gate_root.position = _puzzle_core.get_gate_position()

		var gap_w: float = layout_config.get_north_gate_gap_width() if layout_config != null else StageDefinition.DEFAULT_GATE_GAP_WIDTH
		var frame_mat := StandardMaterial3D.new()
		frame_mat.albedo_color = Color(0.28, 0.40, 0.50)
		var pillar_w: float = 0.35
		var pillar_h: float = 2.2
		var depth: float = 0.40
		var half_span: float = (gap_w * 0.5) + (pillar_w * 0.5)

		var open_frame := Node3D.new()
		open_frame.name = "OpenFrame"
		var left_pillar := _create_cyclops_puzzle_block("LeftPillar", Vector3(pillar_w, pillar_h, depth), frame_mat)
		left_pillar.position += Vector3(-half_span, 0.0, 0.0)
		open_frame.add_child(left_pillar)
		var right_pillar := _create_cyclops_puzzle_block("RightPillar", Vector3(pillar_w, pillar_h, depth), frame_mat)
		right_pillar.position += Vector3(half_span, 0.0, 0.0)
		open_frame.add_child(right_pillar)
		var top_lintel := _create_cyclops_puzzle_block("TopLintel", Vector3(gap_w + pillar_w * 2.0, 0.38, depth), frame_mat)
		top_lintel.position += Vector3(0.0, pillar_h, 0.0)
		open_frame.add_child(top_lintel)
		gate_root.add_child(open_frame)

		bars_pivot = Node3D.new()
		bars_pivot.name = "ClosedWall"
		var wall_mat := StandardMaterial3D.new()
		wall_mat.albedo_color = Color(0.46, 0.25, 0.25)
		bars_pivot.add_child(_create_cyclops_puzzle_block("GateClosedWallCyclops", Vector3(gap_w, pillar_h, depth * 0.85), wall_mat))
		var initially_open: bool = _north_gate_open_override if _tutorial_gate_controlled else (_north_gate_open_override or _puzzle_core.is_gate_open())
		bars_pivot.visible = not initially_open
		closed_wall = bars_pivot
		gate_root.add_child(bars_pivot)

		gate_label = Label3D.new()
		gate_label.text = "PUERTA NORTE [CERRADA]"
		gate_label.position = Vector3(0.0, 2.75, 0.0)
		gate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gate_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		gate_label.font_size = 24
		gate_label.outline_size = 6
		gate_root.add_child(gate_label)
		_arena_root.add_child(gate_root)

	_puzzle_views = {
		"sw_mat": sw_mat,
		"sw_label": sw_label,
		"ped_mat": ped_mat,
		"ped_label": ped_label,
		"bars_pivot": bars_pivot,
		"closed_wall": closed_wall,
		"gate_label": gate_label
	}


func _sync_carryable_and_puzzle_views() -> void:
	for item in _carryables:
		if item == null:
			continue
		var cid: String = item.get_entity_id()
		if not _carryable_views.has(cid):
			continue
		var view_data: Dictionary = _carryable_views[cid]
		var root_node: Node3D = view_data.get("root") as Node3D
		var label_node: Label3D = view_data.get("label") as Label3D

		if root_node != null:
			root_node.position = item.get_position()
		if label_node != null:
			label_node.visible = _show_target_labels and (item.get_state() != LiftCarryConfig.STATE_CARRIED)
			if item.get_stack_level() > 1:
				label_node.text = "%s (Torre Nv.%d)" % [item.get_display_name(), item.get_stack_level()]
			else:
				label_node.text = "%s\n[X: Levantar]" % item.get_display_name()

	if _puzzle_core != null and not _puzzle_views.is_empty():
		var sw_on: bool = _puzzle_core.is_switch_pressed()
		var ped_on: bool = _puzzle_core.is_pedestal_unlocked()
		var gate_open: bool = _puzzle_core.is_gate_open()

		var sw_mat: StandardMaterial3D = _puzzle_views.get("sw_mat") as StandardMaterial3D
		var sw_label: Label3D = _puzzle_views.get("sw_label") as Label3D
		var ped_mat: StandardMaterial3D = _puzzle_views.get("ped_mat") as StandardMaterial3D
		var ped_label: Label3D = _puzzle_views.get("ped_label") as Label3D
		var bars_pivot: Node3D = _puzzle_views.get("bars_pivot") as Node3D
		var gate_label: Label3D = _puzzle_views.get("gate_label") as Label3D

		if sw_mat != null:
			sw_mat.albedo_color = Color(0.28, 0.92, 0.45) if sw_on else Color(0.75, 0.52, 0.22)
		if sw_label != null:
			sw_label.visible = _show_target_labels
			sw_label.text = "BALDOSA DE PESO [%s]\n(Písala o coloca un Barril con [X])" % ("ACTIVA - REJA ABIERTA" if sw_on else "INACTIVA")
			sw_label.modulate = Color(0.45, 1.0, 0.55) if sw_on else Color(0.95, 0.82, 0.55)

		if ped_mat != null:
			ped_mat.albedo_color = Color(0.28, 0.88, 1.0) if ped_on else Color(0.32, 0.48, 0.68)
		if ped_label != null:
			ped_label.visible = _show_target_labels
			ped_label.text = "PEDESTAL DE CRISTAL [%s]\n(Coloca la Llave Azul con [X])" % ("DESBLOQUEADO" if ped_on else "BLOQUEADO")
			ped_label.modulate = Color(0.45, 0.95, 1.0) if ped_on else Color(0.75, 0.85, 1.0)

		var effective_gate_open: bool = _north_gate_open_override if _tutorial_gate_controlled else (_north_gate_open_override or gate_open)
		if bars_pivot != null:
			bars_pivot.visible = not effective_gate_open
		if gate_label != null:
			gate_label.visible = _show_target_labels or _north_gate_open_override
			gate_label.text = "PUERTA NORTE [%s]" % ("ABIERTA ▲ CRUZA AQUÍ" if effective_gate_open else "CERRADA (Completa el Reto)")
			gate_label.modulate = Color(0.45, 1.0, 0.55) if effective_gate_open else Color(1.0, 0.65, 0.55)

	for box_key in _pushable_box_views.keys():
		var box_view: GodotPushableBox = _pushable_box_views.get(box_key) as GodotPushableBox
		if box_view != null and is_instance_valid(box_view):
			box_view.sync_from_core()


func _build_magic_views(layout_config: ArenaLayoutConfig = null) -> void:
	_magic_views.clear()
	_spell_bursts.clear()
	if _arena_root == null:
		return

	var altar_label: Label3D = null
	var chronicle_altar: GodotChronicleProp = null

	var should_build_altar: bool = (layout_config == null or layout_config.has_magic_altar())
	if should_build_altar:
		var altar_pos: Vector3 = layout_config.get_magic_altar_position() if layout_config != null else Vector3.ZERO
		var altar_root := Node3D.new()
		altar_root.name = "MagicElementalAltar"
		altar_root.position = altar_pos

		var base_mesh := MeshInstance3D.new()
		var base_cyl := CylinderMesh.new()
		base_cyl.top_radius = 1.15
		base_cyl.bottom_radius = 1.30
		base_cyl.height = 0.14
		var base_mat := StandardMaterial3D.new()
		base_mat.albedo_color = Color(0.26, 0.24, 0.36)
		base_cyl.material = base_mat
		base_mesh.mesh = base_cyl
		base_mesh.position = Vector3(0.0, 0.07, 0.0)
		altar_root.add_child(base_mesh)

		chronicle_altar = GodotChronicleProp.new()
		chronicle_altar.name = "AltarChronicleProp"
		chronicle_altar.hover_height = 0.95
		chronicle_altar.hover_amplitude = 0.08
		chronicle_altar.hover_frequency = 2.2
		chronicle_altar.spin_speed = 1.3
		altar_root.add_child(chronicle_altar)

		altar_label = Label3D.new()
		altar_label.name = "AltarLabel"
		altar_label.text = "ALTAR DE LA CRÓNICA (Recarga Magicite al acercarte)\n[Mantén Y (Shift/U/Botón X) para apuntar Target Ring | L (Q) Fijar | R (E) Cambiar]"
		altar_label.position = Vector3(0.0, 2.35, 0.0)
		altar_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		altar_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		altar_label.font_size = 21
		altar_label.outline_size = 6
		altar_label.modulate = Color(0.88, 0.78, 1.0)
		altar_root.add_child(altar_label)
		_arena_root.add_child(altar_root)

	## 2. Target Ring Activo (se muestra en el suelo cuando el jugador mantiene [Y])
	var active_ring_data: Dictionary = _create_target_ring_node("ActiveTargetRing", 1.15)
	_arena_root.add_child(active_ring_data["root"] as Node3D)

	## 3. Dos Anillos Fijables con [L] (LockedTargetRing_1 y LockedTargetRing_2)
	var locked_1: Dictionary = _create_target_ring_node("LockedTargetRing_1", 1.05)
	var locked_2: Dictionary = _create_target_ring_node("LockedTargetRing_2", 1.05)
	_arena_root.add_child(locked_1["root"] as Node3D)
	_arena_root.add_child(locked_2["root"] as Node3D)

	_magic_views = {
		"altar_chronicle": chronicle_altar if should_build_altar else null,
		"altar_label": altar_label,
		"active_ring": active_ring_data,
		"locked_rings": [locked_1, locked_2]
	}


func _create_target_ring_node(node_name: String, radius: float) -> Dictionary:
	var root := Node3D.new()
	root.name = node_name
	root.visible = false

	var outer_mesh := MeshInstance3D.new()
	var outer_cyl := CylinderMesh.new()
	outer_cyl.top_radius = radius
	outer_cyl.bottom_radius = radius
	outer_cyl.height = 0.03
	outer_cyl.radial_segments = 20
	var outer_mat := StandardMaterial3D.new()
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.albedo_color = Color(1.0, 0.45, 0.20, 0.48)
	outer_cyl.material = outer_mat
	outer_mesh.mesh = outer_cyl
	outer_mesh.position = Vector3(0.0, 0.035, 0.0)
	root.add_child(outer_mesh)

	var beam_mesh := MeshInstance3D.new()
	var beam_cyl := CylinderMesh.new()
	beam_cyl.top_radius = radius * 0.25
	beam_cyl.bottom_radius = radius * 0.65
	beam_cyl.height = 1.35
	beam_cyl.radial_segments = 14
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(1.0, 0.65, 0.30, 0.24)
	beam_cyl.material = beam_mat
	beam_mesh.mesh = beam_cyl
	beam_mesh.position = Vector3(0.0, 0.70, 0.0)
	root.add_child(beam_mesh)

	var label := Label3D.new()
	label.name = "RingStatusLabel"
	label.position = Vector3(0.0, 1.55, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.font_size = 26
	label.outline_size = 7
	root.add_child(label)

	return {
		"root": root,
		"outer_mat": outer_mat,
		"beam_mat": beam_mat,
		"label": label
	}


func get_altar_chronicle_prop() -> GodotChronicleProp:
	if _magic_views != null:
		return _magic_views.get("altar_chronicle") as GodotChronicleProp
	return null


func _resolve_element_color(element_or_id: String) -> Color:
	var key: String = element_or_id.to_upper()
	if key.contains("PYRA") or key.contains("FIRE") or key == "FIRA" or key == "FIRAGA":
		return Color(1.0, 0.35, 0.18)
	if key.contains("CRIO") or key.contains("BLIZZ") or key == "BLIZZARD":
		return Color(0.28, 0.80, 1.0)
	if key.contains("FULGOR") or key.contains("THUND") or key == "THUNDER":
		return Color(1.0, 0.88, 0.28)
	if key.contains("CEFIRO") or key.contains("CLEAR"):
		return Color(0.50, 0.95, 0.72)
	if key.contains("VITA") or key.contains("CUR") or key == "CURE":
		return Color(0.38, 0.96, 0.52)
	if key.contains("LUMEN") or key.contains("HOLY"):
		return Color(1.0, 0.98, 0.65)
	if key.contains("GRAV"):
		return Color(0.72, 0.35, 0.95)
	return Color(0.78, 0.88, 1.0)


func handle_magicite_selected(
	item_id: String,
	display_name: String,
	remaining_count: int
) -> void:
	var c: Color = _resolve_element_color(item_id)
	_spawn_floating_text(
		"Magicite: %s (%d)" % [display_name, remaining_count],
		Vector3(0.0, 1.85, 0.0),
		c,
		32
	)


func handle_entity_lifted(entity_id: String, display_name: String) -> void:
	var pos: Vector3 = Vector3(0.0, 1.85, 0.0)
	for item in _carryables:
		if item != null and item.get_entity_id() == entity_id:
			pos = item.get_position() + Vector3(0.0, 0.85, 0.0)
			break
	_spawn_floating_text(
		"¡LEVANTADO: %s! [Pulsa Y/I para Apilar o Lanzar]" % display_name,
		pos,
		Color(0.98, 0.88, 0.38, 1.0),
		32
	)


func handle_lift_missed(_world_position: Vector3, _facing_rad: float) -> void:
	## Agarrar objetos no debe mostrar feedback visual de anillo o texto cuando no hay objeto cerca.
	pass


func handle_entity_stacked(_entity_id: String, _base_entity_id: String, stack_level: int) -> void:
	_spawn_floating_text(
		"¡APILADO EN TORRE (Nivel %d)!" % stack_level,
		Vector3(0.0, 2.15, 0.0),
		Color(0.45, 0.95, 1.0, 1.0),
		34
	)


func handle_entity_thrown(_entity_id: String, _direction: Vector3) -> void:
	_spawn_floating_text(
		"¡LANZADO!",
		Vector3(0.0, 1.95, 0.0),
		Color(1.0, 0.68, 0.28, 1.0),
		32
	)


func handle_puzzle_state_changed(
	switch_pressed: bool,
	pedestal_unlocked: bool,
	gate_open: bool
) -> void:
	if gate_open and _puzzle_core != null:
		_spawn_floating_text(
			"¡REJA DE MAZMORRA ABIERTA!",
			_puzzle_core.get_gate_position() + Vector3(0.0, 2.2, 0.0),
			Color(0.38, 1.0, 0.52, 1.0),
			40
		)
	elif switch_pressed and _puzzle_core != null:
		_spawn_floating_text(
			"¡BALDOSA DE PESO ACTIVADA!",
			_puzzle_core.get_switch_position() + Vector3(0.0, 1.4, 0.0),
			Color(0.45, 1.0, 0.55, 1.0),
			34
		)
	elif pedestal_unlocked and _puzzle_core != null:
		_spawn_floating_text(
			"¡PEDESTAL DE CRISTAL DESBLOQUEADO!",
			_puzzle_core.get_pedestal_position() + Vector3(0.0, 1.6, 0.0),
			Color(0.42, 0.95, 1.0, 1.0),
			34
		)


func handle_ring_locked(
	item_id: String,
	position: Vector3,
	locked_index: int
) -> void:
	var c: Color = _resolve_element_color(item_id)
	_spawn_floating_text(
		"RING LOCK #%d [%s]" % [locked_index, MagicSpellConfig.get_magicite_short_name(item_id)],
		position + Vector3(0.0, 1.25, 0.0),
		c,
		34
	)


func handle_empty_magicite_feedback(selected_name: String, world_position: Vector3) -> void:
	_spawn_floating_text(
		"¡Sin %s Magicite! (Acércate al Altar Central o pulsa [R/E])" % selected_name,
		world_position + Vector3(0.0, 1.75, 0.0),
		Color(1.0, 0.42, 0.42, 1.0),
		32
	)


func handle_spell_cast(
	spell_data: Dictionary,
	position: Vector3,
	stacked_count: int
) -> void:
	var sname: String = str(spell_data.get("display_name", "Fire"))
	var elem: String = str(spell_data.get("element", "FIRE"))
	var radius: float = float(spell_data.get("radius", 1.65))
	var heal_amt: int = int(spell_data.get("heal_amount", 0))
	var c: Color = _resolve_element_color(elem)

	var prefix: String = ("¡SPELL STACK x%d: %s!" % [stacked_count, sname.to_upper()]) if stacked_count >= 2 else ("¡%s!" % sname.to_upper())
	if heal_amt > 0:
		prefix += " (+%d HP)" % heal_amt

	_spawn_floating_text(
		prefix,
		position + Vector3(0.0, 1.85, 0.0),
		c.lightened(0.25),
		44 if stacked_count >= 2 else 36
	)

	if _arena_root == null or _magic_visual_adapter != null:
		return

	var burst_root := Node3D.new()
	burst_root.name = "SpellBurstEffect"
	burst_root.position = position

	var pillar_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.55
	cyl.bottom_radius = radius
	cyl.height = 2.6 if stacked_count >= 2 else 1.8
	cyl.radial_segments = 16
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(c.r, c.g, c.b, 0.68)
	cyl.material = mat
	pillar_mesh.mesh = cyl
	pillar_mesh.position = Vector3(0.0, cyl.height * 0.5, 0.0)
	burst_root.add_child(pillar_mesh)
	_arena_root.add_child(burst_root)

	_spell_bursts.append({
		"node": burst_root,
		"mat": mat,
		"elapsed": 0.0,
		"duration": 0.55 if stacked_count >= 2 else 0.40
	})


func _sync_magic_views(delta: float) -> void:
	if _magic_visual_adapter != null:
		_magic_visual_adapter.sync_visuals(delta)
		if _magic_views.has("active_ring"):
			var ad: Dictionary = _magic_views.get("active_ring", {})
			var ar: Node3D = ad.get("root") as Node3D
			if ar != null:
				ar.visible = false
		return

	var mc: MagicCasterCore = _get_magic_caster()
	if mc != null and not _magic_views.is_empty():
		var active_data: Dictionary = _magic_views.get("active_ring", {})
		var active_root: Node3D = active_data.get("root") as Node3D
		var active_outer_mat: StandardMaterial3D = active_data.get("outer_mat") as StandardMaterial3D
		var active_beam_mat: StandardMaterial3D = active_data.get("beam_mat") as StandardMaterial3D
		var active_label: Label3D = active_data.get("label") as Label3D

		if active_root != null:
			var show_ring: bool = mc.has_active_ring()
			active_root.visible = show_ring
			if show_ring:
				active_root.position = mc.get_active_ring_position()
				active_root.rotation.y = fmod(active_root.rotation.y + (delta * 2.8), TAU)
				var preview: Dictionary = mc.get_preview_spell_data()
				var elem_col: Color = _resolve_element_color(str(preview.get("element", "FIRE")))
				if active_outer_mat != null:
					active_outer_mat.albedo_color = Color(elem_col.r, elem_col.g, elem_col.b, 0.58)
				if active_beam_mat != null:
					active_beam_mat.albedo_color = Color(elem_col.r, elem_col.g, elem_col.b, 0.25)
				if active_label != null:
					var sname: String = str(preview.get("display_name", "Fire"))
					var locked_c: int = mc.get_locked_rings().size()
					active_label.text = (
						"TARGET RING: %s (Stack %dx)\n[WASD: Mover | Q/Tab/LB: Fijar Anillo | E/RB: Cambiar | Soltar Y: Lanzar]"
						% [sname.to_upper(), locked_c + 1]
					)
					active_label.modulate = elem_col.lightened(0.35)

		var locked_views: Array = _magic_views.get("locked_rings", [])
		var locked_list: Array[Dictionary] = mc.get_locked_rings()
		for i in range(locked_views.size()):
			var lview: Dictionary = locked_views[i]
			var lroot: Node3D = lview.get("root") as Node3D
			var louter: StandardMaterial3D = lview.get("outer_mat") as StandardMaterial3D
			var lbeam: StandardMaterial3D = lview.get("beam_mat") as StandardMaterial3D
			var llabel: Label3D = lview.get("label") as Label3D
			if lroot == null:
				continue
			if i < locked_list.size():
				var linfo: Dictionary = locked_list[i]
				var lid: String = str(linfo.get("item_id", ""))
				var lpos: Vector3 = linfo.get("position", Vector3.ZERO)
				var lcol: Color = _resolve_element_color(lid)
				lroot.visible = true
				lroot.position = lpos
				if louter != null:
					louter.albedo_color = Color(lcol.r, lcol.g, lcol.b, 0.50)
				if lbeam != null:
					lbeam.albedo_color = Color(lcol.r, lcol.g, lcol.b, 0.18)
				if llabel != null:
					llabel.text = "ANILLO FIJADO #%d [%s]" % [i + 1, MagicSpellConfig.get_magicite_short_name(lid)]
					llabel.modulate = lcol.lightened(0.30)
			else:
				lroot.visible = false

		var altar_chronicle: GodotChronicleProp = _magic_views.get("altar_chronicle") as GodotChronicleProp
		var altar_label: Label3D = _magic_views.get("altar_label") as Label3D
		var altar_elem: String = mc.get_altar_active_element()
		if altar_chronicle != null and altar_elem != "NONE":
			if altar_chronicle.get_core() != null and altar_chronicle.get_core().current_element != altar_elem:
				var altar_target_pos: Vector3 = altar_chronicle.global_position if altar_chronicle.is_inside_tree() else altar_chronicle.position
				altar_chronicle.receive_magic_impact(altar_elem, altar_target_pos)
		if altar_label != null:
			altar_label.visible = _show_target_labels
			altar_label.text = (
				"ALTAR DE LA CRÓNICA [Resonancia: %s]\n(Acércate para recargar Magicite | Mantén Y: Apuntar | Q: Fijar | E: Cambiar)"
				% mc.get_altar_last_spell_name()
			)

	if not _spell_bursts.is_empty():
		var remaining_bursts: Array[Dictionary] = []
		for b in _spell_bursts:
			var bnode: Node3D = b.get("node") as Node3D
			var bmat: StandardMaterial3D = b.get("mat") as StandardMaterial3D
			var elapsed: float = float(b.get("elapsed", 0.0)) + delta
			var duration: float = float(b.get("duration", 0.45))
			if bnode == null or not is_instance_valid(bnode):
				continue
			if elapsed >= duration:
				if bnode.get_parent() != null:
					bnode.get_parent().remove_child(bnode)
				bnode.free()
				continue
			var t: float = clampf(elapsed / duration, 0.0, 1.0)
			bnode.scale = Vector3(1.0 + (t * 0.35), 1.0 + (t * 0.25), 1.0 + (t * 0.35))
			if bmat != null:
				var c: Color = bmat.albedo_color
				c.a = (1.0 - t) * 0.68
				bmat.albedo_color = c
			b["elapsed"] = elapsed
			remaining_bursts.append(b)
		_spell_bursts = remaining_bursts
