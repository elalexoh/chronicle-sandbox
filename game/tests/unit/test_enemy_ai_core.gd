# Test Enemy AI Core (Máquina de Estados Melee Determinista a 60 Hz)
extends "res://tests/test_case.gd"


func test_enemy_ai_idle_to_chase_on_aggro() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.aggro_radius = 8.0
	cfg.attack_range = 2.0
	cfg.ranged_attack_max_dist = 0.0
	var ai := EnemyAICore.new(cfg, Vector3.ZERO)

	assert_eq(ai.get_state(), EnemyAICore.AIState.IDLE, "Debe iniciar en IDLE")

	# Jugador fuera de rango
	var res_far: Dictionary = ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 12.0), true, true)
	assert_eq(int(res_far["state"]), EnemyAICore.AIState.IDLE, "Debe seguir en IDLE fuera de aggro_radius")

	# Jugador dentro de aggro_radius
	var res_near: Dictionary = ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 6.0), true, true)
	assert_eq(int(res_near["state"]), EnemyAICore.AIState.CHASE, "Debe pasar a CHASE al entrar en aggro_radius")
	assert_true(bool(res_near["state_changed"]), "Debe reportar cambio de estado")

	# Un paso más debe acercar al enemigo hacia +Z
	ai.tick(0.5, Vector3(0.0, 0.0, 6.0), true, true)
	assert_true(ai.get_current_position().z > 0.5, "Debe desplazarse hacia el jugador durante CHASE")


func test_enemy_ai_full_melee_attack_cycle() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.aggro_radius = 8.0
	cfg.attack_range = 2.5
	cfg.windup_sec = 0.20
	cfg.attack_duration_sec = 0.15
	cfg.attack_cooldown_sec = 0.30
	var ai := EnemyAICore.new(cfg, Vector3.ZERO)

	var player_pos := Vector3(0.0, 0.0, 2.0)

	# IDLE -> CHASE -> WINDUP
	ai.tick(1.0 / 60.0, player_pos, true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.CHASE)
	ai.tick(1.0 / 60.0, player_pos, true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.WINDUP, "Debe entrar en WINDUP dentro de attack_range")
	assert_false(ai.is_attack_hitbox_active(), "Hitbox debe estar inactivo durante WINDUP")

	# Avanzar WINDUP hasta ATTACK
	for _i in range(13):
		ai.tick(1.0 / 60.0, player_pos, true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.ATTACK, "Debe pasar a ATTACK al terminar windup_sec")
	assert_true(ai.is_attack_hitbox_active(), "Hitbox debe estar activo durante ATTACK")
	assert_eq(ai.get_attack_swing_id(), 1, "El primer ataque debe tener swing_id = 1")

	# Avanzar ATTACK hasta RECOVER
	for _i in range(10):
		ai.tick(1.0 / 60.0, player_pos, true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.RECOVER, "Debe pasar a RECOVER tras attack_duration_sec")
	assert_false(ai.is_attack_hitbox_active(), "Hitbox debe desactivarse en RECOVER")


func test_enemy_ai_leash_returns_to_spawn() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.aggro_radius = 10.0
	cfg.leash_radius = 5.0
	cfg.move_speed_mps = 4.0
	var ai := EnemyAICore.new(cfg, Vector3.ZERO)

	# Entra en CHASE y se aleja del spawn > leash_radius
	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 8.0), true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.CHASE)

	ai.set_current_position(Vector3(0.0, 0.0, 6.0))
	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 15.0), true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.RETURNING, "Debe pasar a RETURNING al superar leash_radius")

	# Avanza de regreso al spawn
	for _i in range(120):
		ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 15.0), true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.IDLE, "Debe volver a IDLE al regresar al spawn")


func test_enemy_ai_death_cancels_windup_and_hitbox() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.windup_sec = 0.5
	var ai := EnemyAICore.new(cfg, Vector3.ZERO)

	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 1.5), true, true)
	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 1.5), true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.WINDUP)

	var dead_res: Dictionary = ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, 1.5), true, false)
	assert_eq(int(dead_res["state"]), EnemyAICore.AIState.DEAD, "Debe saltar inmediatamente a DEAD")
	assert_false(bool(dead_res["hitbox_active"]), "Hitbox debe quedar inactivo al morir")


func test_enemy_ai_tail_sweep_when_player_is_behind() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.tail_sweep_radius = 3.0
	var ai := EnemyAICore.new(cfg, Vector3.ZERO, 0.0) # Mirando hacia +Z

	# Jugador detrás (-Z) dentro de tail_sweep_radius
	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, -2.0), true, true)
	ai.tick(1.0 / 60.0, Vector3(0.0, 0.0, -2.0), true, true)
	assert_eq(ai.get_state(), EnemyAICore.AIState.WINDUP)
	assert_eq(ai.get_active_pattern(), EnemyAICore.AttackPattern.TAIL_SWEEP, "Debe elegir TAIL_SWEEP si el jugador está detrás")


func test_enemy_ai_fire_breath_spawns_projectile_at_range() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.aggro_radius = 12.0
	cfg.attack_range = 2.0
	cfg.ranged_attack_max_dist = 9.0
	cfg.windup_sec = 0.05
	var ai := EnemyAICore.new(cfg, Vector3.ZERO, 0.0)

	var far_player := Vector3(0.0, 0.0, 6.0)
	ai.tick(1.0 / 60.0, far_player, true, true) # IDLE -> CHASE
	ai.tick(1.0 / 60.0, far_player, true, true) # CHASE -> WINDUP (FIRE_BREATH)
	assert_eq(ai.get_active_pattern(), EnemyAICore.AttackPattern.FIRE_BREATH, "Debe elegir FIRE_BREATH a media distancia")

	var spawned: bool = false
	for _i in range(6):
		var res: Dictionary = ai.tick(1.0 / 60.0, far_player, true, true)
		if bool(res.get("spawn_projectile", false)):
			spawned = true
			break
	assert_true(spawned, "Debe emitir spawn_projectile = true al iniciar ATTACK de FIRE_BREATH")


func test_enemy_ai_enrage_chains_two_attacks_and_stagger_cancels_windup() -> void:
	var cfg := EnemyAIConfig.new()
	cfg.windup_sec = 0.05
	cfg.attack_duration_sec = 0.05
	cfg.enrage_combo_count = 2
	var ai := EnemyAICore.new(cfg, Vector3.ZERO, 0.0)
	ai.set_enraged(true)

	var p := Vector3(0.0, 0.0, 1.8)
	ai.tick(1.0 / 60.0, p, true, true) # CHASE
	ai.tick(1.0 / 60.0, p, true, true) # WINDUP #1
	for _i in range(10):
		ai.tick(1.0 / 60.0, p, true, true)
	# Tras el primer ataque en enrage debe encadenar al segundo WINDUP sin pasar por RECOVER
	assert_ne(ai.get_state(), EnemyAICore.AIState.RECOVER, "En Enrage debe encadenar 2 ataques antes de RECOVER")

	ai.trigger_stagger(1.5)
	assert_eq(ai.get_state(), EnemyAICore.AIState.STAGGERED, "trigger_stagger debe interrumpir el ataque y pasar a STAGGERED")
	assert_false(ai.is_attack_hitbox_active(), "Hitbox debe desactivarse en STAGGERED")
