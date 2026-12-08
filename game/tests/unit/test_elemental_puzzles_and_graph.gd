extends GutTestLite
## Pruebas unitarias para ElementalReceptorCore, PuzzleGateGraphCore y NacarFountainCore (Spec 183).


func test_elemental_receptor_activates_only_on_matching_element_and_radius() -> void:
	var rec := ElementalReceptorCore.new("brasero_1", Vector3(2.0, 0.0, -3.0), "Pyra", 1.5, false)

	assert_false(rec.is_activated, "El receptor inicia inactivo")
	assert_false(rec.try_activate_by_spell(Vector3(2.0, 0.0, -3.0), "CRIO", 1.65), "No debe activarse con Crio")
	assert_false(rec.is_activated, "Permanece inactivo tras elemento incorrecto")

	assert_false(rec.try_activate_by_spell(Vector3(10.0, 0.0, -3.0), "PYRA", 1.65), "No debe activarse fuera de radio")
	assert_true(rec.try_activate_by_spell(Vector3(2.5, 0.0, -3.0), "PYRA_II", 1.65), "Debe activarse con Pyra/Pyra_II dentro de radio")
	assert_true(rec.is_activated, "El receptor queda activado")
	assert_false(rec.try_activate_by_spell(Vector3(2.0, 0.0, -3.0), "PYRA", 1.65), "No reactiva si ya está activo")


func test_elemental_obstacle_disables_blocking_collision_when_melted() -> void:
	var ice_wall := ElementalReceptorCore.new("ice_1", Vector3(0.0, 0.0, 0.0), "Fire", 1.5, true)
	assert_true(ice_wall.is_blocking_collision(), "El obstáculo bloquea colisión inicialmente")

	assert_true(ice_wall.try_activate_by_spell(Vector3(0.0, 0.0, 0.5), "PYRA", 1.65), "Pyra despeja el obstáculo")
	assert_false(ice_wall.is_blocking_collision(), "Deja de bloquear colisión tras activarse")

	ice_wall.reset()
	assert_true(ice_wall.is_blocking_collision(), "Reset restaura el bloqueo del obstáculo")


func test_puzzle_gate_graph_evaluates_and_or_multi_outputs() -> void:
	var graph := PuzzleGateGraphCore.new()
	graph.register_gate("north_gate", "AND", ["pedestal_a", "switch_b"])
	graph.register_gate("optional_chest", "OR", ["barrel_sw_1", "crystal_alt"])

	assert_false(graph.is_output_open("north_gate"), "Compuerta AND inicia cerrada")
	assert_false(graph.is_output_open("optional_chest"), "Compuerta OR inicia cerrada")

	graph.set_input_state("pedestal_a", true)
	graph.set_input_state("barrel_sw_1", true)
	var changes: Dictionary = graph.evaluate_all()

	assert_false(graph.is_output_open("north_gate"), "AND requiere ambas entradas activas")
	assert_true(graph.is_output_open("optional_chest"), "OR abre con una sola entrada")
	assert_true(changes.has("optional_chest") and bool(changes["optional_chest"]), "Reporta cambio en optional_chest")

	graph.set_input_state("switch_b", true)
	changes = graph.evaluate_all()
	assert_true(graph.is_output_open("north_gate"), "AND abre al completar ambas entradas")
	assert_true(changes.has("north_gate") and bool(changes["north_gate"]), "Reporta cambio en north_gate")


func test_nacar_fountain_refills_element_safely_within_inventory_capacity() -> void:
	var inv := InventoryCore.new()
	var pyra_id: String = NacarFountainCore.resolve_magicite_item_id("Pyra")
	assert_eq(pyra_id, LootDropConfig.ITEM_MAGICITE_PYRA, "Resuelve ID de Pyra correctamente")

	var added: int = NacarFountainCore.refill_element(inv, pyra_id, 4)
	assert_eq(added, 4, "Agrega 4 cargas iniciales")
	assert_eq(inv.get_magicite_count(pyra_id), 4, "Inventario refleja 4 cargas")

	var added_again: int = NacarFountainCore.refill_element(inv, pyra_id, 4)
	assert_eq(added_again, 0, "No agrega más si ya alcanza el mínimo")

	## Llenar capacidad restante (10 máximo) y probar recarga de otro elemento
	var crio_id: String = NacarFountainCore.resolve_magicite_item_id("CRIO")
	var added_crio: int = NacarFountainCore.refill_element(inv, crio_id, 8)
	assert_eq(added_crio, 6, "Respeta el tope máximo de 10 cargas de InventoryCore")
	assert_eq(inv.get_total_magicite_count(), 10, "Capacidad total no excede 10")


func test_elevated_crio_receptor_rejects_ground_cast_and_accepts_ledge_cast() -> void:
	var crio_receptor := ElementalReceptorCore.new("cristal_crio", Vector3(3.4, 2.6, -2.5), MagicSpellConfig.SPELL_CRIO, 1.65, false)
	assert_almost_eq(crio_receptor.max_vertical_dist, 1.25, 0.001, "Tolerancia vertical por defecto debe impedir activación desde el suelo")

	var ground_hit: bool = crio_receptor.try_activate_by_spell(Vector3(3.4, 0.15, -2.5), MagicSpellConfig.SPELL_CRIO, 1.65)
	assert_false(ground_hit, "No debe activar el brasero/cristal elevado a y=2.6 lanzando magia desde el suelo")
	assert_false(crio_receptor.is_activated, "El receptor debe permanecer inactivo tras intento desde el suelo")

	var ledge_hit: bool = crio_receptor.try_activate_by_spell(Vector3(3.4, 2.0, -2.5), MagicSpellConfig.SPELL_CRIO, 1.65)
	assert_true(ledge_hit, "Debe activar el receptor elevado cuando el jugador está sobre la repisa (y=2.0)")
	assert_true(crio_receptor.is_activated, "El receptor debe quedar activo desde la repisa")


func test_nacar_fountain_is_floor_tile_and_refills_when_on_tile() -> void:
	var fountain := GodotNacarFountain.new()
	fountain.element = "CRIO"
	fountain.min_charges = 5
	fountain._ready()

	var mesh_inst := fountain.get_node_or_null("FountainMesh") as MeshInstance3D
	assert_not_null(mesh_inst, "La fuente debe tener FountainMesh")
	assert_true(mesh_inst.mesh is BoxMesh, "La fuente de Nácar debe ser una baldosa plana (BoxMesh)")
	var box_mesh := mesh_inst.mesh as BoxMesh
	assert_true(box_mesh.size.y <= 0.15, "La baldosa debe ser rasante al suelo")

	var inv := InventoryCore.new(LootDropConfig.new())
	assert_false(fountain.is_player_on_tile(Vector3(3.0, 0.0, 0.0)), "Lejos de la baldosa no debe detectarse encima")
	assert_true(fountain.is_player_on_tile(Vector3(0.2, 0.0, 0.2)), "Sobre la baldosa debe detectarse encima")
	var added: int = fountain.try_refill_player(Vector3(0.2, 0.0, 0.2), inv)
	assert_eq(added, 5, "Al interactuar encima de la baldosa debe recargar hasta min_charges")
	fountain.free()


func test_puzzle_orchestrator_does_not_refill_fountain_on_step_without_e() -> void:
	var root := Node3D.new()
	var fountain := GodotNacarFountain.new()
	fountain.element = "PYRA"
	fountain.min_charges = 5
	root.add_child(fountain)
	fountain._ready()

	var player := GodotPlayerController.new()
	player.setup(null, 1.4, 0.35)
	player.position = Vector3(0.1, 0.0, 0.1)
	root.add_child(player)

	var inv := InventoryCore.new(LootDropConfig.new())
	var orch := GodotPuzzleOrchestrator.new()
	orch.setup(root, player, inv, null, null)

	# Simular múltiples frames parado sobre la baldosa sin pulsar E
	for _i in range(10):
		orch._physics_process(1.0 / 60.0)
	assert_eq(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_PYRA), 0, "Pisar la baldosa sin pulsar E NO debe recargar magia")

	# Simular evento de teclado KEY_E
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.pressed = true
	ev.echo = false
	orch._unhandled_input(ev)
	assert_eq(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_PYRA), 5, "Pulsar E sobre la baldosa SÍ debe recargar magia")

	orch.free()
	root.free()
