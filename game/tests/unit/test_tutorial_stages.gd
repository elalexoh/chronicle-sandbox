extends GutTestLite
## Suite de pruebas unitarias para TutorialStageDirectorCore operando sobre StageDefinition
## (Escenarios 1 a 4 de la spec 10 y RN-06 / RN-08 de spec 11).

var _stages: Array[StageDefinition] = []
var _director: TutorialStageDirectorCore
var _layout: ArenaLayoutConfig


func before_each() -> void:
	_stages.clear()
	for i in range(5):
		_stages.append(StageDefinitionBuilder.tutorial_stage(i))
	_director = TutorialStageDirectorCore.new(_stages, 0)
	_layout = ArenaLayoutConfig.new()
	_layout.apply_stage_definition(_stages[0], false)


func test_stage_1_movement_locks_north_gate_until_player_jumps_and_reaches_beacon() -> void:
	var targets: Array[CombatTargetCore] = []
	assert_false(_director.is_north_gate_open(), "Inicialmente la Puerta Norte del Stage 1 está cerrada")

	## Intentar caminar a z = -1.55 con la reja cerrada -> resolve_wall_collisions lo empuja fuera
	var blocked_pos: Vector3 = _layout.resolve_wall_collisions(Vector3(0.0, 0.0, -1.55), 0.42)
	assert_true(blocked_pos.z > -1.35, "El bloqueador de la Reja Norte cerrada impide cruzar al siguiente Stage")

	## El jugador salta (is_on_floor = false, y = 0.65) en la arena 4x4
	_director.evaluate_stage_progress(Vector3(0.0, 0.65, 0.0), false, targets)
	_director.evaluate_stage_progress(Vector3(0.0, 0.0, 0.0), true, targets)

	assert_true(_director.is_current_stage_completed(), "El reto de Movimiento y Salto del Stage 1 queda completado")
	assert_true(_director.is_north_gate_open(), "Al completarse el reto se abre la Puerta Norte")

	## Moverse por la sala o saltar de nuevo NO debe cerrar la puerta
	_director.evaluate_stage_progress(Vector3(1.0, 0.0, 1.0), true, targets)
	assert_true(_director.is_north_gate_open(), "Moverse por la sala mantiene la Puerta Norte abierta")
	_director.evaluate_stage_progress(Vector3(-1.0, 0.5, -1.0), false, targets)
	assert_true(_director.is_north_gate_open(), "Saltar de nuevo mantiene la Puerta Norte abierta permanentemente")

	_layout.set_north_gate_open(true)
	var free_pos: Vector3 = _layout.resolve_wall_collisions(Vector3(0.0, 0.0, -1.55), 0.42)
	assert_almost_eq(free_pos.z, -1.55, 0.01, "Con la Puerta Norte abierta el paso ya no está bloqueado")


func test_stage_1_no_phantom_weight_switch_at_center() -> void:
	## Verificar que en Stage 1 no hay interruptor fantasma en (0, 0, 0)
	var s1: StageDefinition = _stages[0]
	assert_false(s1.has_weight_switch, "Stage 1 no debe tener baldosa de peso configurada")

	var puzzle := DungeonPuzzleCore.new(
		s1.weight_switch_position,
		s1.crystal_pedestal_position,
		s1.get_north_gate_position(),
		null,
		s1.has_weight_switch,
		s1.has_crystal_pedestal
	)
	assert_false(puzzle.has_switch(), "DungeonPuzzleCore no debe habilitar interruptor de peso si has_weight_switch es false")

	## El jugador camina en (0, 0, 0)
	var carryables: Array[CarryableEntityCore] = []
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables)
	assert_false(puzzle.is_switch_pressed(), "Pisar el centro de la sala no debe activar ningún interruptor fantasma")
	assert_false(puzzle.is_gate_open(), "La puerta del puzzle permanece cerrada")


func test_crossing_unlocked_north_door_transitions_to_stage_2_and_south_door_returns() -> void:
	var targets: Array[CombatTargetCore] = []

	## Completar Stage 1 y cruzar umbral Norte (z <= -1.55)
	_director.evaluate_stage_progress(Vector3(0.0, 0.60, 0.0), false, targets)
	var trans_north: Dictionary = _director.evaluate_stage_progress(Vector3(0.0, 0.0, -1.6), true, targets)

	assert_true(bool(trans_north.get("changed", false)), "Cruzar la puerta Norte abierta dispara transición de Stage")
	assert_eq(int(trans_north.get("new_stage", -1)), 1, "Avanza al Stage 2 (Combate, idx 1)")
	assert_eq(
		trans_north.get("spawn_position", Vector3.ZERO),
		Vector3(0.0, 0.0, 3.2),
		"En el nuevo Stage aparece en la entrada Sur (0, 0, 3.2)"
	)

	## Regresar por la puerta Sur (z >= 3.55 en arena 8x8) devuelve al Stage 1 ya completado
	var trans_south: Dictionary = _director.evaluate_stage_progress(Vector3(0.0, 0.0, 3.6), true, targets)
	assert_true(bool(trans_south.get("changed", false)), "Cruzar el umbral Sur regresa al Stage anterior")
	assert_eq(int(trans_south.get("new_stage", -1)), 0, "Regresa al Stage 1 (idx 0)")
	assert_true(_director.is_north_gate_open(), "El Stage 1 conserva su puerta Norte desbloqueada al volver")
	assert_eq(
		trans_south.get("spawn_position", Vector3.ZERO),
		Vector3(0.0, 0.0, -1.2),
		"Al regresar al Stage 1 aparece cerca de la puerta norte"
	)


func test_stage_2_combat_and_stage_3_loot_unlock_only_after_completing_their_challenges() -> void:
	## Stage 2: Requiere derrotar a los 2 Orcos
	var dir_s2 := TutorialStageDirectorCore.new(_stages, 1)
	var orc_a := CombatTargetCore.new("goblin_left", "Orc A", 50, 0, false, Vector3(-2.0, 0.0, -1.0), 99.0)
	var orc_b := CombatTargetCore.new("goblin_right", "Orc B", 50, 0, false, Vector3(2.0, 0.0, -1.0), 99.0)
	var targets_s2: Array[CombatTargetCore] = [orc_a, orc_b]

	dir_s2.evaluate_stage_progress(Vector3.ZERO, true, targets_s2)
	assert_false(dir_s2.is_current_stage_completed(), "Con ambos Orcos vivos el Stage 2 sigue incompleto")

	orc_a.apply_hit(1, 60, Vector3.BACK, 0, 0, 0)
	dir_s2.evaluate_stage_progress(Vector3.ZERO, true, targets_s2)
	assert_false(dir_s2.is_current_stage_completed(), "Con solo 1 Orco derrotado el Stage 2 sigue incompleto")

	orc_b.apply_hit(2, 60, Vector3.BACK, 0, 0, 0)
	dir_s2.evaluate_stage_progress(Vector3.ZERO, true, targets_s2)
	assert_true(dir_s2.is_current_stage_completed(), "Al derrotar al 2do Orco se desbloquea el Stage 2")

	## Stage 3: Requiere abrir el cofre y recoger al menos 1 ítem en InventoryCore
	var dir_s3 := TutorialStageDirectorCore.new(_stages, 2)
	var inv := InventoryCore.new(LootDropConfig.new())
	var chest := CombatTargetCore.new("treasure_chest_center", "Chest", 15, 0, false, Vector3.ZERO, 5.0)
	chest.set_stationary(true)
	var targets_s3: Array[CombatTargetCore] = [chest]

	dir_s3.evaluate_stage_progress(Vector3.ZERO, true, targets_s3, inv)
	assert_false(dir_s3.is_current_stage_completed(), "El Stage 3 inicia incompleto")

	chest.apply_hit(3, 25, Vector3.BACK, 0, 0, 0)
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 25)
	dir_s3.evaluate_stage_progress(Vector3.ZERO, true, targets_s3, inv)
	assert_true(dir_s3.is_current_stage_completed(), "Al abrir el cofre y recoger botín se completa el Stage 3")


func test_stage_4_puzzles_and_stage_5_magic_complete_full_tutorial_progression() -> void:
	## Stage 4: Requiere activar TANTO la Baldosa de Peso COMO el Pedestal de Cristal
	var dir_s4 := TutorialStageDirectorCore.new(_stages, 3)
	var targets_empty: Array[CombatTargetCore] = []
	var sw_pos := Vector3(2.8, 0.0, -1.5)
	var ped_pos := Vector3(-2.8, 0.0, -1.5)
	var puzzle := DungeonPuzzleCore.new(sw_pos, ped_pos, Vector3(0.0, 0.0, -4.8))
	var barrel := CarryableEntityCore.new("barrel_1", "Barrel", LiftCarryConfig.KIND_BARREL, sw_pos)
	var key_orb := CarryableEntityCore.new("crystal_key_orb", "Key", LiftCarryConfig.KIND_CRYSTAL_KEY, Vector3.ZERO)
	var carryables: Array[CarryableEntityCore] = [barrel, key_orb]

	puzzle.evaluate_puzzles(Vector3.ZERO, carryables)
	dir_s4.evaluate_stage_progress(Vector3.ZERO, true, targets_empty, null, puzzle)
	assert_false(dir_s4.is_current_stage_completed(), "Solo con la Baldosa de Peso aún falta el Pedestal de Cristal")

	key_orb.set_position(ped_pos)
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables)
	dir_s4.evaluate_stage_progress(Vector3.ZERO, true, targets_empty, null, puzzle)
	assert_true(dir_s4.is_current_stage_completed(), "Al activar Baldosa + Pedestal se completa el Stage 4")

	## Stage 5: Requiere lanzar un hechizo sobre el Altar Elemental Central
	var dir_s5 := TutorialStageDirectorCore.new(_stages, 4)
	var fake_in := FakePlayerInput.new()
	var inv := InventoryCore.new(LootDropConfig.new())
	inv.ensure_minimum_magicite_for_testing(2)
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), fake_in)

	dir_s5.evaluate_stage_progress(Vector3.ZERO, true, targets_empty, inv, null, caster)
	assert_false(dir_s5.is_current_stage_completed(), "Antes de lanzar magia al Altar el Stage 5 está incompleto")

	fake_in.button_y_held = true
	caster.step_magic(Vector3(0.0, 0.0, 1.65), PI, true, false, inv, targets_empty)
	fake_in.button_y_held = false
	caster.step_magic(Vector3(0.0, 0.0, 1.65), PI, true, false, inv, targets_empty)

	dir_s5.evaluate_stage_progress(Vector3.ZERO, true, targets_empty, inv, null, caster)
	assert_true(dir_s5.is_current_stage_completed(), "Al activar el Altar Elemental con magia se completa el Stage 5")
