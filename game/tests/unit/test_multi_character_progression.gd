class_name TestMultiCharacterProgression
extends GutTestLite
## Pruebas unitarias para 113-multi-character-progression-and-skill-tree:
## Roles Durazno/El Cruzado, XP compartida, niveles hasta Lv.10, Árbol de Habilidades,
## tinte provisional, XP en CombatTargetCore y pestaña [Habilidades] en StartMenuCore.


func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_roles_have_differentiated_base_stats_and_provisional_tint() -> void:
	var roster := PartyRosterCore.new()
	var durazno: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	var cruzado: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_CRUZADO)

	assert_true(durazno != null and cruzado != null, "Ambos personajes del PoC deben existir en el roster")
	assert_true(cruzado.get_max_hp() > durazno.get_max_hp(), "El Cruzado debe tener mayor HP base que Durazno")
	assert_true(cruzado.get_total_def() > durazno.get_total_def(), "El Cruzado debe tener mayor DEF base que Durazno")
	assert_true(durazno.get_total_mag() > cruzado.get_total_mag(), "Durazno debe tener mayor MAG base que El Cruzado")

	var profile: Dictionary = PlayerSessionCore.get_poc_character_profile(ProgressionCore.ROLE_CRUZADO)
	assert_eq(str(profile.get("model_path", "")), PlayerSessionCore.DEFAULT_MODEL_PATH, "El Cruzado usa provisionalmente el modelo de Durazno")
	assert_true(bool(profile.get("is_provisional_tint", false)), "Debe marcarse como tinte provisional")
	assert_ne(profile.get("tint_color", Color.WHITE), Color.WHITE, "El Cruzado debe tener un tinte distinto al blanco")


func test_shared_party_xp_and_multi_level_up_with_cap() -> void:
	var roster := PartyRosterCore.new()
	var durazno: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	var cruzado: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_CRUZADO)

	var invalid_res: Dictionary = roster.grant_party_xp(0)
	assert_eq(int(invalid_res.get("xp_granted", -1)), 0, "XP <= 0 debe ignorarse")
	assert_eq(durazno.get_level(), 1)

	## Lv.3 requiere 300 XP acumulados
	var res: Dictionary = roster.grant_party_xp(320)
	assert_eq(int(res.get("xp_granted", 0)), 320)
	assert_eq(durazno.get_level(), 3, "Durazno debe subir a Nivel 3")
	assert_eq(cruzado.get_level(), 3, "El Cruzado también debe recibir 100% de XP y subir a Nivel 3")
	assert_eq(durazno.get_available_skill_points(), 2, "Debe ganar 1 SP por cada nivel subido")
	assert_eq(cruzado.get_available_skill_points(), 2, "El Cruzado también debe ganar 2 SP")

	## Tope Nivel 10
	roster.grant_party_xp(99999)
	assert_eq(durazno.get_level(), ProgressionCore.MAX_LEVEL, "Nivel máximo del PoC es 10")
	assert_eq(durazno.get_available_skill_points(), 9, "Solo 9 SP ganados entre Nivel 1 y Nivel 10")


func test_skill_tree_prerequisites_sp_consumption_and_isolation() -> void:
	var roster := PartyRosterCore.new()
	var durazno: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	var cruzado: ClavatStatsCore = roster.get_member_stats(ProgressionCore.ROLE_CRUZADO)
	var base_dur_atk: int = durazno.get_total_atk()
	var base_cru_atk: int = cruzado.get_total_atk()

	roster.grant_party_xp(600) ## Nivel 4 -> 3 SP
	var fail_tier2: Dictionary = durazno.unlock_skill_node("dur_c2")
	assert_false(bool(fail_tier2.get("ok", true)), "No se debe poder saltar el prerequisito Tier 1")
	assert_eq(durazno.get_available_skill_points(), 3, "SP no debe consumirse al fallar")

	var ok_t1: Dictionary = durazno.unlock_skill_node("dur_c1")
	assert_true(bool(ok_t1.get("ok", false)), "Tier 1 debe desbloquearse")
	assert_eq(durazno.get_available_skill_points(), 2)
	assert_eq(durazno.get_total_atk(), base_dur_atk + 6 + 3, "ATK debe incluir crecimiento de nivel (+6) y nodo (+3)")
	assert_eq(cruzado.get_total_atk(), base_cru_atk + 6, "El árbol de Durazno no debe afectar a El Cruzado")

	durazno.unlock_skill_node("dur_c2")
	durazno.unlock_skill_node("dur_c3")
	assert_true(durazno.get_skill_tree().has_mechanic_flag("durazno_combo_finisher_boost"), "Tier 3 debe registrar su mechanic_flag extensible")


func test_combat_target_xp_reward_is_claimed_once_per_death_and_resets_on_respawn() -> void:
	var target := CombatTargetCore.new("goblin_1", "Goblin", 30, 0, false, Vector3.ZERO, 2.0, 40)
	assert_eq(target.consume_xp_reward(), 0, "Target vivo no debe entregar XP")

	target.apply_hit(1, 50, Vector3.FORWARD, 0.0, 0, 0)
	assert_true(target.is_defeated())
	assert_eq(target.consume_xp_reward(), 40, "Primera reclamación tras morir debe entregar 40 XP")
	assert_eq(target.consume_xp_reward(), 0, "Segunda reclamación debe retornar 0 XP")

	target.force_respawn()
	target.apply_hit(2, 50, Vector3.FORWARD, 0.0, 0, 0)
	assert_eq(target.consume_xp_reward(), 40, "Tras respawn y nueva muerte debe volver a entregar 40 XP")


func test_start_menu_skills_tab_navigation_and_unlock() -> void:
	var fake_input := FakePlayerInput.new()
	var roster := PartyRosterCore.new()
	roster.grant_party_xp(120) ## Nivel 2 -> 1 SP
	var inventory := InventoryCore.new()
	var menu := StartMenuCore.new(fake_input, roster.get_active_stats(), inventory)
	menu.set_party_roster(roster)
	menu.set_open(true)
	menu.set_active_tab(StartMenuCore.TAB_SKILLS)

	assert_eq(menu.get_tab_item_count(StartMenuCore.TAB_SKILLS), 9, "Durazno tiene 9 nodos en su árbol")
	menu.activate_current_selection()
	assert_true(roster.get_member_stats(ProgressionCore.ROLE_DURAZNO).get_skill_tree().is_node_unlocked("dur_c1"), "Debe desbloquear el primer nodo al confirmar")
	assert_eq(roster.get_member_stats(ProgressionCore.ROLE_DURAZNO).get_available_skill_points(), 0)

	## Cambiar de personaje a El Cruzado con menú derecha
	fake_input.menu_right_just_pressed = true
	menu.step_menu()
	fake_input.menu_right_just_pressed = false
	assert_eq(menu.get_selected_character_id(), ProgressionCore.ROLE_CRUZADO)
	assert_eq(roster.get_member_stats(ProgressionCore.ROLE_CRUZADO).get_available_skill_points(), 1, "El Cruzado conserva su propio SP")
