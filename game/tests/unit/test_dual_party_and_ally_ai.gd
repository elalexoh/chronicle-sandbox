class_name TestDualPartyAndAllyAI
extends GutTestLite
## Pruebas unitarias para 115-dual-party-and-ally-ai:
## PartyControllerCore (swap, bloqueo KO, auto-swap, wipe), AllyAICore (FOLLOW, ENGAGE, ATTACK, KO)
## y mapeo D-Pad / C en GodotPlayerInputAdapter.


func test_party_controller_switches_leader_and_blocks_ko_member() -> void:
	var roster := PartyRosterCore.new()
	var party := PartyControllerCore.new(roster)
	assert_eq(party.get_active_leader_id(), ProgressionCore.ROLE_DURAZNO)

	assert_true(party.switch_leader(), "Debe cambiar de Durazno a El Cruzado")
	assert_eq(party.get_active_leader_id(), ProgressionCore.ROLE_CRUZADO)

	## Derrotar a Durazno y verificar que no se puede cambiar hacia un compañero KO
	roster.get_member_stats(ProgressionCore.ROLE_DURAZNO).take_damage(9999, true)
	assert_false(party.is_member_alive(ProgressionCore.ROLE_DURAZNO))
	assert_false(party.switch_leader(), "No debe cambiar hacia un compañero caído")
	assert_eq(party.get_active_leader_id(), ProgressionCore.ROLE_CRUZADO)


func test_party_controller_auto_swaps_on_leader_ko_and_detects_wipe() -> void:
	var roster := PartyRosterCore.new()
	var party := PartyControllerCore.new(roster)

	roster.get_member_stats(ProgressionCore.ROLE_DURAZNO).take_damage(9999, true)
	var ko_res: Dictionary = party.check_leader_ko_autoswap()
	assert_true(bool(ko_res.get("swapped", false)), "Debe hacer auto-swap al caer el líder")
	assert_false(bool(ko_res.get("wiped", true)), "No es wipe si El Cruzado sigue vivo")
	assert_eq(party.get_active_leader_id(), ProgressionCore.ROLE_CRUZADO)

	roster.get_member_stats(ProgressionCore.ROLE_CRUZADO).take_damage(9999, true)
	var wipe_res: Dictionary = party.check_leader_ko_autoswap()
	assert_true(bool(wipe_res.get("wiped", false)), "Debe reportar party wipe al caer ambos")
	assert_true(party.is_party_wiped())


func test_ally_ai_follows_leader_teleports_when_far_and_engages_enemy() -> void:
	var ai := AllyAICore.new()
	var no_enemies: Array[Vector3] = []

	## Seguimiento cuando está a 4m del líder
	var follow_res: Dictionary = ai.step(1.0 / 60.0, true, Vector3(4.0, 0.0, 0.0), Vector3.ZERO, no_enemies)
	assert_eq(follow_res.get("state"), AllyAICore.State.FOLLOW)
	assert_true((follow_res.get("move_dir_xz") as Vector2).x < -0.5, "Debe moverse hacia el líder")

	## Teleporte si excede 10m
	var tp_res: Dictionary = ai.step(1.0 / 60.0, true, Vector3(15.0, 0.0, 0.0), Vector3.ZERO, no_enemies)
	assert_true(bool(tp_res.get("should_teleport", false)), "Debe activar reposicionamiento al alejarse > 10m")

	## Combate melee al tener enemigo cerca
	var enemies: Array[Vector3] = [Vector3(1.0, 0.0, 0.0)]
	var atk_res: Dictionary = ai.step(1.0 / 60.0, true, Vector3.ZERO, Vector3(1.5, 0.0, 0.0), enemies)
	assert_eq(atk_res.get("state"), AllyAICore.State.ATTACK)
	assert_true(bool(atk_res.get("trigger_attack", false)), "Debe disparar golpe melee al estar en rango")

	## KO detiene la IA
	var ko_res: Dictionary = ai.step(1.0 / 60.0, false, Vector3.ZERO, Vector3.ZERO, enemies)
	assert_eq(ko_res.get("state"), AllyAICore.State.KO)
	assert_eq(ko_res.get("move_dir_xz"), Vector2.ZERO)


func test_input_adapter_maps_dpad_and_c_to_switch_party() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)
	adapter.poll_frame()
	assert_false(adapter.is_switch_party_just_pressed())

	# D-Pad ya no debe disparar cambio de líder (reservado para cámara)
	adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, true)
	adapter.poll_frame()
	assert_false(adapter.is_switch_party_just_pressed(), "D-Pad Derecha no debe colisionar con cambio de líder")
	adapter.set_simulated_button(JOY_BUTTON_DPAD_RIGHT, false)
	adapter.poll_frame()

	# R3 (JOY_BUTTON_RIGHT_STICK) dispara cambio de líder sin repetirse
	adapter.set_simulated_button(JOY_BUTTON_RIGHT_STICK, true)
	adapter.poll_frame()
	assert_true(adapter.is_switch_party_just_pressed(), "R3 debe disparar cambio de líder")

	adapter.poll_frame()
	assert_false(adapter.is_switch_party_just_pressed(), "No debe repetirse mientras se mantiene presionado")
	adapter.set_simulated_button(JOY_BUTTON_RIGHT_STICK, false)
	adapter.poll_frame()

	# L3 (JOY_BUTTON_LEFT_STICK) también dispara cambio de líder
	adapter.set_simulated_button(JOY_BUTTON_LEFT_STICK, true)
	adapter.poll_frame()
	assert_true(adapter.is_switch_party_just_pressed(), "L3 debe disparar cambio de líder")
	adapter.set_simulated_button(JOY_BUTTON_LEFT_STICK, false)
	adapter.poll_frame()

	# Tecla C no debe disparar cambio de líder (reservada para cámara en niveles)
	adapter.set_simulated_key(KEY_C, true)
	adapter.poll_frame()
	assert_false(adapter.is_switch_party_just_pressed(), "Tecla C no debe colisionar con cambio de líder")
	adapter.set_simulated_key(KEY_C, false)
	adapter.poll_frame()

	# Tecla N en teclado dispara cambio de líder sin disparar cámara
	adapter.set_simulated_key(KEY_N, true)
	adapter.poll_frame()
	assert_true(adapter.is_switch_party_just_pressed(), "Tecla N debe disparar cambio de líder")
	assert_false(adapter.is_camera_preset_next_just_pressed(), "Tecla N no debe disparar cámara")


func test_combat_arena_get_living_target_positions_filters_defeated() -> void:
	var root := Node3D.new()
	var arena := GodotCombatArenaAdapter.new(root)
	var alive_target := CombatTargetCore.new("t1", "Goblin", 50, 0, false, Vector3(2.0, 0.0, -1.0))
	var dead_target := CombatTargetCore.new("t2", "Goblin2", 10, 0, false, Vector3(5.0, 0.0, 0.0))
	dead_target.apply_hit(1, 50, Vector3.FORWARD, 0.0, 0, 0)
	arena.register_external_target(alive_target)
	arena.register_external_target(dead_target)

	var positions: Array[Vector3] = arena.get_living_target_positions()
	assert_eq(positions.size(), 1, "Solo debe retornar objetivos no derrotados")
	assert_eq(positions[0], Vector3(2.0, 0.0, -1.0))
	root.free()
