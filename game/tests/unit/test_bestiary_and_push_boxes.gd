extends GutTestLite
## Suite de pruebas unitarias para EnemyBestiaryCatalog, LootSystemCore (Bestiario),
## PushableBoxCore, DungeonPuzzleCore (cajas empujables) y GodotCombatArenaAdapter (Spec 119).

var _tick_60hz: float = 1.0 / 60.0
var _fake_interaction_feedback: FakeInteractionFeedback
var _fake_loot_feedback: FakeLootFeedback


func before_each() -> void:
	_fake_interaction_feedback = FakeInteractionFeedback.new()
	_fake_loot_feedback = FakeLootFeedback.new()


func test_bestiary_defines_three_archetypes_with_distinct_stats_and_xp() -> void:
	var ids: Array[String] = EnemyBestiaryCatalog.get_archetype_ids()
	assert_eq(ids.size(), 3, "El bestiario debe definir exactamente 3 arquetipos")
	assert_true(ids.has(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE), "Debe incluir GOBLIN_MELEE")
	assert_true(ids.has(EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE), "Debe incluir GOBLIN_MAGE")
	assert_true(ids.has(EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON), "Debe incluir SHIELD_SKELETON")

	var melee_target: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE, "gm_1", Vector3.ZERO
	)
	var mage_target: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE, "gmg_1", Vector3.ZERO
	)
	var skel_target: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON, "sk_1", Vector3.ZERO
	)

	assert_eq(melee_target.get_max_hp(), 60, "Goblin Guerrero debe tener 60 HP")
	assert_eq(melee_target.get_xp_reward(), 25, "Goblin Guerrero debe otorgar 25 XP")

	assert_eq(mage_target.get_max_hp(), 45, "Goblin Mago debe tener 45 HP")
	assert_eq(mage_target.get_xp_reward(), 35, "Goblin Mago debe otorgar 35 XP")

	assert_eq(skel_target.get_max_hp(), 95, "Esqueleto Escudero debe tener 95 HP")
	assert_eq(skel_target.get_defense(), 6, "Esqueleto Escudero debe tener defensa 6")
	assert_eq(skel_target.get_xp_reward(), 45, "Esqueleto Escudero debe otorgar 45 XP")
	assert_almost_eq(skel_target.get_knockback_multiplier(), 0.45, 0.01, "Esqueleto Escudero resiste knockback")


func test_bestiary_unknown_archetype_falls_back_safely_to_goblin_melee() -> void:
	assert_false(EnemyBestiaryCatalog.has_archetype("UNKNOWN_DRAGON"), "Arquetipo inexistente retorna false")
	var data: Dictionary = EnemyBestiaryCatalog.get_archetype_data("UNKNOWN_DRAGON")
	assert_eq(
		str(data.get("archetype_id", "")),
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE,
		"Fallback seguro a GOBLIN_MELEE"
	)


func test_goblin_mage_ai_emits_ranged_projectile_and_shield_skeleton_resists_knockback() -> void:
	var mage_ai: EnemyAICore = EnemyBestiaryCatalog.create_ai_core(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE,
		Vector3(0.0, 0.0, 0.0)
	)
	var player_pos := Vector3(0.0, 0.0, 5.5)

	# Primer tick pasa a CHASE; segundo tick detecta rango a distancia y entra a WINDUP
	mage_ai.tick(_tick_60hz, player_pos, true, true)
	assert_eq(mage_ai.get_state(), EnemyAICore.AIState.CHASE, "Mago detecta jugador y entra a CHASE")

	mage_ai.tick(_tick_60hz, player_pos, true, true)
	assert_eq(mage_ai.get_state(), EnemyAICore.AIState.WINDUP, "Mago inicia WINDUP para ataque a distancia")
	assert_eq(mage_ai.get_active_pattern(), EnemyAICore.AttackPattern.FIRE_BREATH, "Mago selecciona patrón a distancia")

	var spawned_proj: bool = false
	for _i in range(45):
		var res: Dictionary = mage_ai.tick(_tick_60hz, player_pos, true, true)
		if bool(res.get("spawn_projectile", false)):
			spawned_proj = true
			assert_eq(int(res.get("projectile_damage", 0)), 14, "Proyectil del Mago hace 14 de daño")
			break
	assert_true(spawned_proj, "Goblin Mago debe emitir proyectil al completar windup")

	var skel: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON, "sk_test", Vector3.ZERO
	)
	var goblin: CombatTargetCore = EnemyBestiaryCatalog.create_combat_target(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE, "gb_test", Vector3.ZERO
	)
	skel.apply_hit(1, 20, Vector3.BACK, 4096, 2, 8)
	goblin.apply_hit(1, 20, Vector3.BACK, 4096, 2, 8)
	assert_true(
		skel.get_knockback_velocity().length() < goblin.get_knockback_velocity().length(),
		"Esqueleto Escudero recibe menor velocidad de knockback que Goblin Guerrero"
	)


func test_loot_system_generates_archetype_specific_drops() -> void:
	var loot_sys := LootSystemCore.new(null, _fake_loot_feedback)
	var mage_drops: Array[LootDropEntityCore] = loot_sys.spawn_loot_burst_for_source(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE,
		Vector3(1.0, 0.0, 1.0),
		0.0
	)
	assert_eq(mage_drops.size(), 2, "Goblin Mago genera Gil + Magicite")
	var has_magicite: bool = false
	for d in mage_drops:
		if d.get_category() == LootDropConfig.CATEGORY_MAGICITE:
			has_magicite = true
	assert_true(has_magicite, "Goblin Mago debe soltar Magicite")

	var skel_drops: Array[LootDropEntityCore] = loot_sys.spawn_loot_burst_for_source(
		EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON,
		Vector3(2.0, 0.0, 2.0),
		0.0
	)
	assert_eq(skel_drops.size(), 2, "Esqueleto Escudero genera Gil + Material/Consumible")
	assert_eq(skel_drops[0].get_amount(), 40, "Esqueleto Escudero suelta 40 Gil")


func test_pushable_box_moves_in_4_cardinal_directions_and_handles_zero_vector() -> void:
	var box := PushableBoxCore.new("box_1", "Caja", Vector3(0.0, 0.0, 0.0))

	# Vector cero no debe mover ni producir NaN
	var moved_zero: bool = box.try_push(Vector3(0.0, 0.0, 0.6), Vector3.ZERO, _tick_60hz)
	assert_false(moved_zero, "Empujar con vector nulo no mueve la caja")
	assert_eq(box.get_position(), Vector3.ZERO, "La posición permanece intacta")

	# Empujar desde la cara Oeste (-X) con ligera desviación diagonal -> cuantiza estrictamente a +X cardinal
	var diag_dir := Vector3(0.85, 0.0, 0.35).normalized()
	var player_pos := Vector3(-0.75, 0.0, 0.0)
	var moved_cardinal: bool = box.try_push(player_pos, diag_dir, _tick_60hz)
	assert_true(moved_cardinal, "Empujar dentro del radio y alineado mueve la caja")
	var last_dir: Vector3 = box.get_last_push_dir()
	assert_almost_eq(last_dir.x, 1.0, 0.01, "Dirección cuantizada X estrictamente cardinal (+1)")
	assert_almost_eq(last_dir.z, 0.0, 0.01, "Dirección cuantizada Z estrictamente cardinal (0)")


func test_pushable_box_stops_at_arena_walls_and_other_boxes() -> void:
	var arena_cfg := ArenaLayoutConfig.new()
	var bounds: Rect2 = arena_cfg.get_bounds_rect()
	var near_east_wall_x: float = bounds.position.x + bounds.size.x - 0.55

	var box_a := PushableBoxCore.new("box_a", "Caja A", Vector3(near_east_wall_x, 0.0, 0.0), 0.45)
	for _i in range(20):
		var p_pos := box_a.get_position() + Vector3(-0.7, 0.0, 0.0)
		box_a.try_push(p_pos, Vector3.RIGHT, _tick_60hz, arena_cfg)

	assert_true(
		box_a.get_position().x <= bounds.position.x + bounds.size.x - 0.45 + 0.02,
		"La caja no debe atravesar el muro este de ArenaLayoutConfig"
	)

	var box_b := PushableBoxCore.new("box_b", "Caja B", Vector3(0.0, 0.0, 0.0), 0.45)
	var box_c := PushableBoxCore.new("box_c", "Caja C", Vector3(0.95, 0.0, 0.0), 0.45)
	var all_boxes: Array[PushableBoxCore] = [box_b, box_c]
	for _i in range(15):
		var p_pos_b := box_b.get_position() + Vector3(-0.7, 0.0, 0.0)
		box_b.try_push(p_pos_b, Vector3.RIGHT, _tick_60hz, null, all_boxes)

	assert_true(
		box_b.get_position().x <= box_c.get_position().x - 0.88,
		"La caja B se detiene antes de solaparse con la caja C"
	)


func test_pushing_box_onto_weight_switch_activates_puzzle_and_opens_gate() -> void:
	var switch_pos := Vector3(2.0, 0.0, 0.0)
	var puzzle := DungeonPuzzleCore.new(switch_pos, Vector3(-3.0, 0.0, 0.0), Vector3(0.0, 0.0, -5.0))
	var box := PushableBoxCore.new("box_sw", "Caja Puzzle", Vector3(0.5, 0.0, 0.0), 0.45, 256)
	var boxes: Array[PushableBoxCore] = [box]
	var empty_carryables: Array[CarryableEntityCore] = []

	puzzle.evaluate_puzzles(Vector3(-4.0, 0.0, 4.0), empty_carryables, _fake_interaction_feedback, boxes)
	assert_false(puzzle.is_switch_pressed(), "Interruptor inicia inactivo con caja lejos")
	assert_false(puzzle.is_gate_open(), "Reja inicia cerrada")

	# Empujar la caja hacia el este sobre switch_pos (1.5m a 3.75 m/s = 24 ticks)
	for _i in range(24):
		var p_pos := box.get_position() + Vector3(-0.7, 0.0, 0.0)
		box.try_push(p_pos, Vector3.RIGHT, _tick_60hz)

	var changed: bool = puzzle.evaluate_puzzles(
		Vector3(-4.0, 0.0, 4.0),
		empty_carryables,
		_fake_interaction_feedback,
		boxes
	)
	assert_true(changed, "El estado del puzzle debe cambiar cuando la caja alcanza la baldosa")
	assert_true(puzzle.is_switch_pressed(), "La caja empujada activa el WeightSwitch")
	assert_true(puzzle.is_gate_open(), "La reja de mazmorra se abre al activar el WeightSwitch")
	assert_true(_fake_interaction_feedback.puzzle_events.size() >= 1, "Se notifica al puerto de interacción")


func test_arena_adapter_spawns_bestiary_with_tint_and_steps_pushable_boxes() -> void:
	var arena_root := Node3D.new()
	var adapter := GodotCombatArenaAdapter.new(arena_root, ArenaLayoutConfig.new(), LootSystemCore.new())

	var spawned: Dictionary = adapter.spawn_bestiary_enemy(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE,
		"mage_arena_1",
		Vector3(2.0, 0.0, -1.0)
	)
	var mage_target: CombatTargetCore = spawned.get("target") as CombatTargetCore
	var mage_ai: EnemyAICore = spawned.get("ai") as EnemyAICore
	assert_not_null(mage_target, "Debe crear CombatTargetCore del Goblin Mago")
	assert_not_null(mage_ai, "Debe crear EnemyAICore del Goblin Mago")
	assert_eq(mage_target.get_xp_reward(), 35, "XP del Goblin Mago preservada en adaptador")

	var push_box := PushableBoxCore.new("arena_box_1", "Caja Arena", Vector3(0.0, 0.0, 0.0))
	adapter.register_pushable_box(push_box)
	assert_eq(adapter.get_pushable_boxes().size(), 1, "Caja empujable registrada en adaptador")

	var pushed: bool = adapter.step_pushable_boxes(
		Vector3(-0.7, 0.0, 0.0),
		Vector3.RIGHT,
		_tick_60hz
	)
	assert_true(pushed, "GodotCombatArenaAdapter debe empujar la caja registrada")

	adapter.sync_visuals(_tick_60hz)
	var box_node := arena_root.get_node_or_null("PushableBox_arena_box_1") as GodotPushableBox
	assert_not_null(box_node, "Debe existir nodo GodotPushableBox en el árbol de la arena")
	assert_true(box_node.position.x > 0.0, "Vista GodotPushableBox sincronizada con el core")

	arena_root.free()


func test_pushable_box_stops_emitting_dust_when_cleared_and_after_landing() -> void:
	var box_view := GodotPushableBox.new()
	var core := PushableBoxCore.new("dust_box", "Caja Polvo", Vector3.ZERO)
	box_view.bind_core(core)

	core.move_along_axis(Vector3.RIGHT, 0.1)
	box_view.sync_from_core()
	assert_true(core.is_moving(), "La caja debe marcarse en movimiento al desplazarse")
	assert_true(box_view._dust_particles.emitting, "Debe emitir polvo mientras se mueve")

	core.clear_moving()
	box_view.sync_from_core()
	assert_false(core.is_moving(), "clear_moving() debe limpiar el estado de movimiento")
	assert_false(box_view._dust_particles.emitting, "El polvo debe apagarse al detenerse")

	box_view.trigger_land_feedback()
	assert_true(box_view._dust_particles.emitting, "Al aterrizar debe emitir polvo brevemente")
	box_view._process(0.30)
	assert_false(box_view._dust_particles.emitting, "El polvo de aterrizaje debe apagarse tras expirar el temporizador")
	box_view.free()
