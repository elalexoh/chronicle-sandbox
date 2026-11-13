extends GutTestLite
## Pruebas unitarias para StageChallengeEvaluatorCore y sus 6 tipos de reto (T05 / Escenario 4).


func test_challenge_type_none_starts_completed() -> void:
	var cfg := StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)
	var evaluator := StageChallengeEvaluatorCore.new(cfg)
	assert_true(evaluator.is_completed(), "TYPE_NONE debe iniciar completado")


func test_challenge_reach_zone_with_and_without_jump() -> void:
	var zones: Array[Dictionary] = [
		{
			"id": "jump_zone",
			"center": Vector3(0.0, 0.0, 0.0),
			"size_xz": Vector2(4.0, 4.0),
			"require_jump": true
		},
		{
			"id": "free_zone",
			"center": Vector3(10.0, 0.0, 0.0),
			"size_xz": Vector2(2.0, 2.0),
			"require_jump": false
		}
	]
	var cfg := StageChallengeConfig.new(StageChallengeConfig.TYPE_REACH_ZONE)
	cfg.goal_zones = zones
	var eval := StageChallengeEvaluatorCore.new(cfg)
	var targets: Array[CombatTargetCore] = []

	## Entrar a jump_zone estando en suelo sin saltar -> no completa
	eval.evaluate(Vector3(0.0, 0.0, 0.0), true, targets)
	assert_false(eval.is_completed(), "Jump zone requiere haber saltado")

	## Saltar fuera de la zona
	eval.evaluate(Vector3(-10.0, 0.5, 0.0), false, targets)
	assert_false(eval.is_completed(), "Ha saltado pero no está en la zona")

	## Ahora entra a jump_zone habiendo saltado
	eval.evaluate(Vector3(1.0, 0.0, 1.0), true, targets)
	assert_true(eval.is_completed(), "Al entrar a jump_zone tras saltar se completa")


func test_challenge_defeat_enemies_progress_and_completion() -> void:
	var cfg := StageChallengeConfig.new(StageChallengeConfig.TYPE_DEFEAT_ENEMIES, {"count": 2})
	var eval := StageChallengeEvaluatorCore.new(cfg)

	var t1 := CombatTargetCore.new("orc_1", "Orc 1", 50, 0, false, Vector3.ZERO)
	var t2 := CombatTargetCore.new("orc_2", "Orc 2", 50, 0, false, Vector3.ZERO)
	var dummy := CombatTargetCore.new("dummy", "Dummy", 999, 0, true, Vector3.ZERO)
	var targets: Array[CombatTargetCore] = [t1, t2, dummy]

	eval.evaluate(Vector3.ZERO, true, targets)
	assert_false(eval.is_completed(), "Inicia incompleto")
	assert_eq(eval.get_progress()["done"], 0)

	## Derrotar dummy inmortal -> no cuenta
	dummy.apply_hit(1, 999, Vector3.ZERO, 0, 0, 0)
	eval.evaluate(Vector3.ZERO, true, targets)
	assert_eq(eval.get_progress()["done"], 0, "Dummy inmortal no cuenta")

	## Derrotar 1 orco
	t1.apply_hit(2, 60, Vector3.ZERO, 0, 0, 0)
	eval.evaluate(Vector3.ZERO, true, targets)
	assert_eq(eval.get_progress()["done"], 1)
	assert_false(eval.is_completed(), "1 de 2 no completa")

	## Derrotar 2do orco
	t2.apply_hit(3, 60, Vector3.ZERO, 0, 0, 0)
	eval.evaluate(Vector3.ZERO, true, targets)
	assert_eq(eval.get_progress()["done"], 2)
	assert_true(eval.is_completed(), "2 de 2 completa el reto")


func test_challenge_open_chest_and_loot() -> void:
	var cfg := StageChallengeConfig.new(StageChallengeConfig.TYPE_OPEN_CHEST_AND_LOOT, {"chest_id": "chest_gold"})
	var eval := StageChallengeEvaluatorCore.new(cfg)
	var inv := InventoryCore.new(LootDropConfig.new())
	var chest := CombatTargetCore.new("chest_gold", "Cofre", 10, 0, false, Vector3.ZERO, 5.0)
	chest.set_stationary(true)
	var targets: Array[CombatTargetCore] = [chest]

	eval.evaluate(Vector3.ZERO, true, targets, inv)
	assert_false(eval.is_completed())

	## Golpear cofre hasta abrirlo pero sin recoger loot
	chest.apply_hit(1, 15, Vector3.ZERO, 0, 0, 0)
	eval.evaluate(Vector3.ZERO, true, targets, inv)
	assert_false(eval.is_completed(), "Cofre abierto pero inventario no aumentó")

	## Recoger loot
	inv.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 100)
	eval.evaluate(Vector3.ZERO, true, targets, inv)
	assert_true(eval.is_completed(), "Cofre abierto + loot recogido completa")


func test_challenge_solve_puzzles_and_cast_on_altar() -> void:
	var cfg_puz := StageChallengeConfig.new(StageChallengeConfig.TYPE_SOLVE_PUZZLES, {"require_switch": true, "require_pedestal": true})
	var eval_puz := StageChallengeEvaluatorCore.new(cfg_puz)
	var puzzle := DungeonPuzzleCore.new(Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, -4))
	var barrel := CarryableEntityCore.new("b1", "B", LiftCarryConfig.KIND_BARREL, Vector3.ZERO)
	var key := CarryableEntityCore.new("k1", "K", LiftCarryConfig.KIND_CRYSTAL_KEY, Vector3.ZERO)
	var carryables: Array[CarryableEntityCore] = [barrel, key]
	var targets: Array[CombatTargetCore] = []

	eval_puz.evaluate(Vector3.ZERO, true, targets, null, puzzle)
	assert_false(eval_puz.is_completed())

	## Activar solo switch
	barrel.set_position(Vector3(2, 0, 0))
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables)
	eval_puz.evaluate(Vector3.ZERO, true, targets, null, puzzle)
	assert_false(eval_puz.is_completed(), "Solo switch no completa")

	## Activar pedestal
	key.set_position(Vector3(-2, 0, 0))
	puzzle.evaluate_puzzles(Vector3.ZERO, carryables)
	eval_puz.evaluate(Vector3.ZERO, true, targets, null, puzzle)
	assert_true(eval_puz.is_completed(), "Switch + Pedestal completa")

	## Test Altar
	var cfg_alt := StageChallengeConfig.new(StageChallengeConfig.TYPE_CAST_ON_ALTAR)
	var eval_alt := StageChallengeEvaluatorCore.new(cfg_alt)
	var fake_in := FakePlayerInput.new()
	var inv := InventoryCore.new(LootDropConfig.new())
	inv.ensure_minimum_magicite_for_testing(1)
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), fake_in)

	eval_alt.evaluate(Vector3.ZERO, true, targets, inv, null, caster)
	assert_false(eval_alt.is_completed())

	## Lanzar hechizo sobre el altar
	fake_in.button_y_held = true
	caster.step_magic(Vector3(0, 0, 1.5), PI, true, false, inv, targets)
	fake_in.button_y_held = false
	caster.step_magic(Vector3(0, 0, 1.5), PI, true, false, inv, targets)

	eval_alt.evaluate(Vector3.ZERO, true, targets, inv, null, caster)
	assert_true(eval_alt.is_completed(), "Lanzar hechizo sobre el altar completa el reto")


func test_format_objective_tags_replacement() -> void:
	var def := StageDefinition.new()
	def.objective_text = "Derrota a {total} orcos ({done}/{total})"
	def.objective_progress_text = "¡Vas bien! ({done}/{total} derrotados)"
	var cfg := StageChallengeConfig.new(StageChallengeConfig.TYPE_DEFEAT_ENEMIES, {"count": 3})
	var eval := StageChallengeEvaluatorCore.new(cfg)

	var text_init := eval.format_objective(def, 1, 5)
	assert_eq(text_init, "Derrota a 3 orcos (0/3)")

	## Completado genera texto estándar o completado
	var t1 := CombatTargetCore.new("t1", "O", 10, 0, false, Vector3.ZERO)
	var t2 := CombatTargetCore.new("t2", "O", 10, 0, false, Vector3.ZERO)
	var t3 := CombatTargetCore.new("t3", "O", 10, 0, false, Vector3.ZERO)
	t1.apply_hit(1, 10, Vector3.ZERO, 0, 0, 0)
	t2.apply_hit(2, 10, Vector3.ZERO, 0, 0, 0)
	t3.apply_hit(3, 10, Vector3.ZERO, 0, 0, 0)
	eval.evaluate(Vector3.ZERO, true, [t1, t2, t3])

	var text_done := eval.format_objective(def, 1, 5)
	assert_true(text_done.contains("¡RETO COMPLETADO!"), "Debe mostrar banner de reto completado")
	assert_true(text_done.contains("Stage 3/5"), "Debe apuntar al siguiente stage 3/5")
