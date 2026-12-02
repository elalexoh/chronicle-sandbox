extends "res://tests/test_case.gd"
## Suite de pruebas unitarias para Spec 123: Paridad PoC (StartMenuCore multi-personaje,
## crecimiento ATK/MAG en ClavatStatsCore, PushableBoxCore con grid_snap, poc_sandbox y UIs).


func test_start_menu_equips_and_heals_inspected_party_member() -> void:
	var roster := PartyRosterCore.new()
	var durazno := roster.get_member_stats(ProgressionCore.ROLE_DURAZNO)
	var cruzado := roster.get_member_stats(ProgressionCore.ROLE_CRUZADO)
	cruzado.take_damage(50)
	var cruzado_hp_before := cruzado.get_current_hp()
	var durazno_weapon_before := durazno.get_equipped_weapon_id()

	var inv := InventoryCore.new()
	inv.ensure_starter_consumables_for_testing()
	var inp := FakePlayerInput.new()
	var menu := StartMenuCore.new(inp, durazno, inv, null)
	menu.set_party_roster(roster)
	menu.set_selected_character_id(ProgressionCore.ROLE_CRUZADO)

	# Equipar Iron Gladius inspeccionando a El Cruzado
	menu.set_active_tab(StartMenuCore.TAB_EQUIPMENT)
	var ids := ClavatEquipmentCatalog.get_all_equipment_ids()
	var gladius_idx := ids.find(ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS)
	assert_true(gladius_idx >= 0)
	menu.set_cursor_index(gladius_idx, StartMenuCore.TAB_EQUIPMENT)
	menu.activate_current_selection()
	assert_eq(cruzado.get_equipped_weapon_id(), ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS, "Debe equipar a El Cruzado")
	assert_eq(durazno.get_equipped_weapon_id(), durazno_weapon_before, "No debe mutar el arma de Durazno")

	# Usar Potion inspeccionando a El Cruzado
	menu.set_active_tab(StartMenuCore.TAB_INVENTORY)
	menu.set_cursor_index(0, StartMenuCore.TAB_INVENTORY)
	menu.activate_current_selection()
	assert_true(cruzado.get_current_hp() > cruzado_hp_before, "Debe curar a El Cruzado")


func test_clavat_stats_level_up_increases_bonus_melee_and_magic_damage() -> void:
	var stats := ClavatStatsCore.new(null, ProgressionCore.ROLE_DURAZNO)
	var lv1_melee := stats.get_bonus_melee_damage()
	var lv1_magic := stats.get_bonus_magic_damage()

	stats.add_xp(300)
	assert_true(stats.get_level() >= 3, "Debe subir al menos a nivel 3")
	assert_true(stats.get_bonus_melee_damage() > lv1_melee, "get_bonus_melee_damage debe crecer con el nivel")
	assert_true(stats.get_bonus_magic_damage() > lv1_magic, "get_bonus_magic_damage debe crecer con el nivel")


func test_pushable_box_accumulates_motion_with_grid_snap() -> void:
	var box := PushableBoxCore.new("snap_box", "Caja Snap", Vector3(0.0, 0.0, 0.0), 0.5, 128, 0.25)
	var moved_any := false
	for _i in range(20):
		if box.try_push(Vector3(0.0, 0.0, 0.8), Vector3(0.0, 0.0, -1.0), 1.0 / 60.0, null, []):
			moved_any = true
	assert_true(moved_any, "PushableBoxCore con grid_snap > 0 debe acumular desplazamiento y avanzar")
	assert_true(box.get_position().z < 0.0, "La caja debe haberse desplazado hacia -Z")


func test_poc_sandbox_wires_pushable_box_bestiary_and_side_goblins() -> void:
	var packed := load("res://levels/poc_sandbox/poc_sandbox.tscn") as PackedScene
	assert_not_null(packed)
	var level := packed.instantiate() as PocSandbox
	level._ready()

	var arena: GodotCombatArenaAdapter = level._combat_arena_adapter
	assert_not_null(arena)
	assert_true(arena.get_pushable_boxes().size() >= 1, "Debe registrar al menos 1 PushableBoxCore en Zona 2")
	assert_not_null(arena.get_bestiary_ai("poc_goblin_melee"), "Debe spawnear poc_goblin_melee del Bestiario")
	assert_not_null(arena.get_bestiary_ai("poc_goblin_mage"), "Debe spawnear poc_goblin_mage del Bestiario")

	var journal := level.get_quest_journal()
	var dialogue := level.get_dialogue_core()
	dialogue.action_triggered.emit("accept_quest", {"quest_id": "side_goblins"})
	assert_eq(journal.get_quest_state("side_goblins"), QuestJournalCore.STATE_ACTIVE)

	for t in arena.get_targets():
		if t.get_target_id().begins_with("poc_goblin_"):
			t.apply_hit(1, 9999, Vector3.ZERO, 0, 0, 0)
	level._poll_bestiary_quest_kills()
	assert_eq(journal.get_quest_state("side_goblins"), QuestJournalCore.STATE_READY_TO_TURN_IN, "Derrotar los 2 goblins debe completar side_goblins")

	level.free()
