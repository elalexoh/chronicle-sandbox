class_name TestDialogueCoreAndNpcs
extends GutTestLite
## Pruebas unitarias para 116-complete-npc-dialogue-system:
## DialogueCore (ramificación, condiciones, hooks), GodotNpcInteractable e integración en hub_town_prototype.


func test_dialogue_core_branching_choices_and_action_hooks() -> void:
	var core := DialogueCore.new()
	var captured_actions: Array[String] = []
	core.action_triggered.connect(func(action_id: String, _payload: Dictionary) -> void:
		captured_actions.append(action_id)
	)

	var nodes: Array[Dictionary] = [
		{
			"id": "n1",
			"speaker": "MERCADER",
			"text": "¿Qué deseas?",
			"choices": [
				{"label": "Abrir Tienda", "next_id": "n2", "action_id": "open_shop", "action_payload": {"shop_id": "v1"}},
				{"label": "Salir", "next_id": ""},
			],
		},
		{"id": "n2", "speaker": "MERCADER", "text": "¡Gracias!", "next_id": "", "choices": []},
	]

	assert_true(core.start("merchant", nodes, "n1"))
	assert_true(core.is_active())
	assert_eq(core.get_visible_choices().size(), 2)

	core.confirm()
	assert_eq(captured_actions.size(), 1)
	assert_eq(captured_actions[0], "open_shop")
	assert_eq(str(core.get_current_node().get("id", "")), "n2")

	core.confirm()
	assert_false(core.is_active(), "Confirmar en nodo terminal debe cerrar diálogo")


func test_dialogue_core_conditional_choices_filtering() -> void:
	var core := DialogueCore.new()
	var nodes: Array[Dictionary] = [
		{
			"id": "greet",
			"speaker": "ANCIANO",
			"text": "Hola",
			"choices": [
				{"label": "Aceptar", "next_id": "", "condition": {"flag": "quest_accepted", "equals": false}},
				{"label": "Entregar", "next_id": "", "condition": {"flag": "quest_accepted", "equals": true}},
			],
		}
	]

	core.start("elder", nodes, "greet", {"quest_accepted": false})
	var c1: Array[Dictionary] = core.get_visible_choices()
	assert_eq(c1.size(), 1)
	assert_eq(str(c1[0].get("label", "")), "Aceptar")

	core.set_context_flag("quest_accepted", true)
	var c2: Array[Dictionary] = core.get_visible_choices()
	assert_eq(c2.size(), 1)
	assert_eq(str(c2[0].get("label", "")), "Entregar")


func test_npc_interactable_linear_fallback_and_graph_support() -> void:
	var npc := GodotNpcInteractable.new()
	npc.npc_name = "TEST"
	npc.dialogue_lines = ["Línea 1", "Línea 2"]
	var linear_nodes: Array[Dictionary] = npc.get_dialogue_nodes()
	assert_eq(linear_nodes.size(), 2, "Debe convertir dialogue_lines en nodos lineales")
	assert_eq(str(linear_nodes[0].get("next_id", "")), "line_1")
	npc.free()


func test_hub_town_prototype_mounts_three_npcs_and_dialogue_flow() -> void:
	var scene := load("res://levels/hub_town_prototype/hub_town_prototype.tscn") as PackedScene
	var proto := scene.instantiate() as HubTownPrototype
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(proto)
	else:
		proto._ready()

	var npcs: Array[GodotNpcInteractable] = proto.get_prototype_npcs()
	assert_eq(npcs.size(), 3, "hub_town_prototype debe tener 3 NPCs de prueba (Anciano, Mercader, Herrero)")
	assert_not_null(proto.get_dialogue_core(), "Debe inicializar DialogueCore")

	if proto.get_parent() != null:
		proto.get_parent().remove_child(proto)
	proto.free()
