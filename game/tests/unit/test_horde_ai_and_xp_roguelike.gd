extends GutTestLite
## Suite de pruebas unitarias para Spec 102:
## IA de horda (Seek + Separation, aggro global), densidad de oleadas y progresión XP Roguelike.


func test_horde_ai_config_aggros_from_far_away_with_snappy_windup() -> void:
	var ai := EnemyBestiaryCatalog.create_horde_ai_core(
		EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE,
		Vector3(10.0, 0.0, 0.0)
	)
	var tick_res: Dictionary = {}
	for _i in range(15):
		tick_res = ai.tick(1.0 / 60.0, Vector3.ZERO, true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.CHASE, "El enemigo de horda persigue inmediatamente a 10m")
	assert_true(ai.get_current_position().x < 9.9, "Se mueve hacia el jugador en (0,0,0)")
	assert_true(ai.get_config().windup_sec <= 0.35, "Windup ágil sin pausas torpes")
	assert_not_null(tick_res)


func test_horde_steering_separates_overlapping_enemies() -> void:
	var self_pos := Vector3(2.0, 0.0, 2.0)
	var neighbors: Array[Vector3] = [Vector3(2.2, 0.0, 2.0)]
	var sep: Vector3 = HordeSteeringCore.compute_separation_offset(self_pos, neighbors, 1.25, 2.6)
	assert_true(sep.x < -0.1, "Empuja al enemigo en -X alejándolo del vecino cercano")


func test_wave_core_scales_to_horde_density_18_to_35() -> void:
	var wave := MagicArenaWaveCore.new()
	wave.start_next_wave()
	assert_eq(wave.max_active_enemies, 18, "Oleada 1 permite 18 enemigos activos")
	assert_true(wave.spawn_interval_sec <= 0.65, "Intervalo rápido de horda")

	var spawns: Array[Dictionary] = wave.step(0.65, Vector3.ZERO, 11.5)
	assert_true(spawns.size() >= 2, "Genera lotes de al menos 2 enemigos por tick")

	for _w in range(5):
		wave.start_next_wave()
	assert_true(wave.max_active_enemies <= 35 and wave.max_active_enemies >= 28, "Escala hasta 35 enemigos")


func test_spell_roguelike_progression_levels_up_and_applies_upgrade() -> void:
	var prog := SpellRoguelikeProgressionCore.new()
	var tuning := SpellDeckTuning.new()
	var orbe := ProjectileSpellCard.new()
	orbe.card_name = "Orbe Arcano"
	tuning.set_cards([orbe])

	var leveled: bool = prog.add_xp(65)
	assert_true(leveled, "Alcanza nivel 2 al superar 60 XP")
	assert_eq(prog.level, 2, "Nivel actual es 2")
	assert_eq(prog.pending_level_ups, 1, "Registra 1 mejora pendiente")

	var choices: Array[Dictionary] = prog.generate_three_upgrade_choices()
	assert_eq(choices.size(), 3, "Genera exactamente 3 opciones de mejora")

	prog.apply_upgrade_choice("dmg_up", tuning)
	assert_almost_eq(tuning.damage_multiplier, 1.25, 0.001, "Aplica +25% daño al tuning")
	prog.consume_pending_level_up()
	assert_eq(prog.pending_level_ups, 0, "Consume la mejora pendiente")
