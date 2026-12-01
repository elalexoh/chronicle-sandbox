class_name TestQuestJournal
extends GutTestLite
## Pruebas unitarias para 117-quest-journal-system:
## QuestJournalCore (estados, objetivos KILL/COLLECT/TALK/REACH, cadena principal + secundarias,
## recompensas e integración con DialogueCore, ProgressionCore e InventoryCore) y GodotQuestJournalHud.


class FakeProgressionReceiver extends RefCounted:
	var total_xp_received: int = 0
	var calls_count: int = 0

	func add_xp(amount: int) -> Dictionary:
		calls_count += 1
		total_xp_received += amount
		return {"xp": total_xp_received}


class FakeInventoryReceiver extends RefCounted:
	var received_items: Array[Dictionary] = []

	func add_item(category: String, item_id: String, amount: int) -> bool:
		received_items.append({
			"category": category,
			"item_id": item_id,
			"amount": amount,
		})
		return true


func test_quest_lifecycle_available_to_completed_with_fakes() -> void:
	var journal := QuestJournalCore.new()
	var fake_prog := FakeProgressionReceiver.new()
	var fake_inv := FakeInventoryReceiver.new()
	journal.bind_progression(fake_prog)
	journal.bind_inventory(fake_inv)

	var registered: bool = journal.register_quest({
		"id": "sq_goblins",
		"title": "Limpiar el Camino",
		"description": "Derrota goblins cerca de la aldea.",
		"is_main": false,
		"giver_npc_id": "elder",
		"objectives": [
			{"id": "kill_gob", "type": QuestJournalCore.OBJ_KILL, "target_id": "goblin", "description": "Goblins", "target": 2},
		],
		"rewards": {
			"xp": 120,
			"guiles": 50,
			"items": [{"category": LootDropConfig.CATEGORY_CONSUMABLE, "item_id": LootDropConfig.ITEM_POTION, "amount": 2}],
		},
	})
	assert_true(registered)
	assert_eq(journal.get_quest_state("sq_goblins"), QuestJournalCore.STATE_AVAILABLE)

	assert_true(journal.accept_quest("sq_goblins"))
	assert_eq(journal.get_quest_state("sq_goblins"), QuestJournalCore.STATE_ACTIVE)
	assert_eq(journal.get_tracked_quest_id(), "sq_goblins")

	assert_eq(journal.record_enemy_killed("goblin", 1), 1)
	assert_eq(journal.get_quest_state("sq_goblins"), QuestJournalCore.STATE_ACTIVE)

	# Exceso de bajas debe quedar acotado al target (2)
	assert_eq(journal.record_enemy_killed("goblin", 5), 1)
	assert_eq(journal.get_quest_state("sq_goblins"), QuestJournalCore.STATE_READY_TO_TURN_IN)

	var q_data: Dictionary = journal.get_quest("sq_goblins")
	var objs: Array = q_data.get("objectives", [])
	assert_eq(int((objs[0] as Dictionary).get("current", 0)), 2)

	assert_true(journal.complete_quest("sq_goblins"))
	assert_eq(journal.get_quest_state("sq_goblins"), QuestJournalCore.STATE_COMPLETED)
	assert_eq(fake_prog.total_xp_received, 120)
	assert_eq(fake_inv.received_items.size(), 2)
	assert_eq(str(fake_inv.received_items[0].get("item_id", "")), LootDropConfig.ITEM_GIL)
	assert_eq(int(fake_inv.received_items[0].get("amount", 0)), 50)
	assert_eq(str(fake_inv.received_items[1].get("item_id", "")), LootDropConfig.ITEM_POTION)
	assert_eq(int(fake_inv.received_items[1].get("amount", 0)), 2)


func test_all_objective_types_collect_talk_reach() -> void:
	var journal := QuestJournalCore.new()
	journal.register_quest({
		"id": "sq_explore",
		"title": "Exploración del Valle",
		"is_main": false,
		"objectives": [
			{"id": "talk_1", "type": QuestJournalCore.OBJ_TALK, "target_id": "merchant", "description": "Habla con Mercader", "target": 1},
			{"id": "reach_1", "type": QuestJournalCore.OBJ_REACH, "target_id": "ruins_gate", "description": "Llega a las Ruinas", "target": 1},
			{"id": "col_1", "type": QuestJournalCore.OBJ_COLLECT, "target_id": LootDropConfig.ITEM_CRYSTAL_ORE, "description": "Cristales", "target": 3},
		],
	})
	assert_true(journal.accept_quest("sq_explore"))

	assert_eq(journal.record_npc_talked("merchant"), 1)
	assert_eq(journal.get_quest_state("sq_explore"), QuestJournalCore.STATE_ACTIVE)

	assert_eq(journal.record_zone_reached("ruins_gate"), 1)
	assert_eq(journal.get_quest_state("sq_explore"), QuestJournalCore.STATE_ACTIVE)

	assert_eq(journal.record_item_collected(LootDropConfig.ITEM_CRYSTAL_ORE, 3), 1)
	assert_eq(journal.get_quest_state("sq_explore"), QuestJournalCore.STATE_READY_TO_TURN_IN)


func test_linear_main_quest_chain_and_parallel_side_quests() -> void:
	var journal := QuestJournalCore.new()
	journal.register_quest({
		"id": "mq_01",
		"title": "El Cristal Roto I",
		"is_main": true,
		"objectives": [{"id": "r1", "type": QuestJournalCore.OBJ_REACH, "target_id": "dungeon_entry", "target": 1}],
	})
	journal.register_quest({
		"id": "mq_02",
		"title": "El Cristal Roto II",
		"is_main": true,
		"prereq_quest_ids": ["mq_01"],
		"objectives": [{"id": "k1", "type": QuestJournalCore.OBJ_KILL, "target_id": "wyvern_boss", "target": 1}],
	})
	journal.register_quest({
		"id": "sq_01",
		"title": "Encargo del Herrero",
		"is_main": false,
		"objectives": [{"id": "c1", "type": QuestJournalCore.OBJ_COLLECT, "target_id": LootDropConfig.ITEM_BRONZE_SHARD, "target": 2}],
	})

	assert_true(journal.accept_quest("mq_01"))
	assert_false(journal.accept_quest("mq_02"), "No debe aceptar paso 2 antes de completar paso 1")
	assert_true(journal.accept_quest("sq_01"), "Secundaria debe poder aceptarse en paralelo a la principal")
	assert_eq(journal.get_tracked_quest_id(), "mq_01", "La misión principal debe tener prioridad en el tracker")

	journal.record_zone_reached("dungeon_entry")
	assert_true(journal.complete_quest("mq_01"))
	assert_true(journal.accept_quest("mq_02"))
	assert_eq(journal.get_tracked_quest_id(), "mq_02")


func test_integration_with_dialogue_core_progression_and_inventory() -> void:
	var journal := QuestJournalCore.new()
	var progression := ProgressionCore.new(ProgressionCore.ROLE_DURAZNO)
	var inventory := InventoryCore.new()
	var dialogue := DialogueCore.new()

	journal.bind_progression(progression)
	journal.bind_inventory(inventory)
	journal.bind_dialogue(dialogue)

	journal.register_quest({
		"id": "mq_intro",
		"title": "Prueba del Anciano",
		"is_main": true,
		"objectives": [{"id": "k_gob", "type": QuestJournalCore.OBJ_KILL, "target_id": "goblin", "target": 1}],
		"rewards": {
			"xp": 100,
			"guiles": 75,
			"items": [{"category": LootDropConfig.CATEGORY_CONSUMABLE, "item_id": LootDropConfig.ITEM_HI_POTION, "amount": 1}],
		},
	})

	var npc_nodes: Array[Dictionary] = [
		{
			"id": "root",
			"speaker": "ANCIANO",
			"text": "Saludos, viajero.",
			"choices": [
				{"label": "Aceptar Misión", "next_id": "", "action_id": "accept_quest", "action_payload": {"quest_id": "mq_intro"}, "condition": {"flag": "quest_mq_intro_available", "equals": true}},
				{"label": "Entregar Misión", "next_id": "", "action_id": "complete_quest", "action_payload": {"quest_id": "mq_intro"}, "condition": {"flag": "quest_mq_intro_ready", "equals": true}},
				{"label": "Adiós", "next_id": ""},
			],
		}
	]

	# 1. Disponible: debe mostrar "Aceptar Misión" y "Adiós"
	assert_true(dialogue.start("elder", npc_nodes, "root", journal.build_dialogue_context_flags()))
	var choices_avail: Array[Dictionary] = dialogue.get_visible_choices()
	assert_eq(choices_avail.size(), 2)
	assert_eq(str(choices_avail[0].get("label", "")), "Aceptar Misión")

	dialogue.confirm() # Acepta vía hook
	assert_eq(journal.get_quest_state("mq_intro"), QuestJournalCore.STATE_ACTIVE)

	# 2. Completar objetivo y volver a hablar para entregar
	journal.record_enemy_killed("goblin", 1)
	assert_eq(journal.get_quest_state("mq_intro"), QuestJournalCore.STATE_READY_TO_TURN_IN)

	assert_true(dialogue.start("elder", npc_nodes, "root", journal.build_dialogue_context_flags()))
	var choices_ready: Array[Dictionary] = dialogue.get_visible_choices()
	assert_eq(choices_ready.size(), 2)
	assert_eq(str(choices_ready[0].get("label", "")), "Entregar Misión")

	dialogue.confirm() # Entrega vía hook
	assert_eq(journal.get_quest_state("mq_intro"), QuestJournalCore.STATE_COMPLETED)
	assert_eq(progression.get_xp(), 100)
	assert_eq(progression.get_level(), 2)
	assert_eq(inventory.get_gil(), 75)
	assert_eq(inventory.get_item_count(LootDropConfig.ITEM_HI_POTION), 1)


func test_edge_cases_invalid_transitions_and_duplicates() -> void:
	var journal := QuestJournalCore.new()
	assert_false(journal.register_quest({"id": ""}))
	assert_true(journal.register_quest({"id": "q1", "objectives": [{"id": "o1", "type": "KILL", "target_id": "slime", "target": 1}]}))
	assert_false(journal.register_quest({"id": "q1"}), "ID duplicado debe fallar")

	assert_false(journal.complete_quest("q1"), "No se puede completar sin aceptar")
	assert_eq(journal.record_enemy_killed("slime", 1), 0, "No debe progresar si no está ACTIVE")

	assert_true(journal.accept_quest("q1"))
	assert_false(journal.accept_quest("q1"), "No se puede aceptar dos veces")
	assert_false(journal.complete_quest("q1"), "No se puede completar antes de cumplir objetivos")


func test_hud_pixel_scale_independence_and_reactive_updates() -> void:
	var level_root := Node3D.new()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 4
	var sv := SubViewport.new()
	var entity := Node3D.new()

	level_root.add_child(svc)
	svc.add_child(sv)
	sv.add_child(entity)

	var journal := QuestJournalCore.new()
	journal.register_quest({
		"id": "mq_hud",
		"title": "Senda del Cristal",
		"description": "Cruza el bosque.",
		"is_main": true,
		"turn_in_npc_id": "elder",
		"objectives": [
			{"id": "o1", "type": QuestJournalCore.OBJ_KILL, "target_id": "goblin", "description": "Derrotar Goblins", "target": 2},
		],
		"rewards": {"xp": 50, "guiles": 20},
	})

	var hud := GodotQuestJournalHud.new()
	hud.setup(journal)
	var host: Node = hud.attach_to_owner(entity)

	assert_eq(host, level_root, "HUD debe adjuntarse fuera del SubViewport de pixelado")
	assert_false(hud.is_tracker_visible(), "Sin misiones activas el tracker debe estar oculto")

	journal.accept_quest("mq_hud")
	assert_true(hud.is_tracker_visible())
	assert_true(hud.get_tracker_title_text().contains("Senda del Cristal"))
	assert_true(hud.get_tracker_body_text().contains("[0/2]"))

	journal.record_enemy_killed("goblin", 1)
	assert_true(hud.get_tracker_body_text().contains("[1/2]"))

	journal.record_enemy_killed("goblin", 1)
	assert_true(hud.get_tracker_body_text().contains("Lista para entregar"))

	hud.open_journal()
	assert_true(hud.is_journal_open())
	assert_eq(hud.get_displayed_quest_ids().size(), 1)

	journal.complete_quest("mq_hud")
	assert_false(hud.is_tracker_visible())
	assert_eq(hud.get_displayed_quest_ids().size(), 0, "Pestaña Activas debe quedar vacía tras completar")

	hud.set_filter_tab(GodotQuestJournalHud.TAB_COMPLETED)
	assert_eq(hud.get_displayed_quest_ids().size(), 1)
	assert_eq(hud.get_displayed_quest_ids()[0], "mq_hud")

	level_root.free()
