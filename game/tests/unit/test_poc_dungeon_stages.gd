extends GutTestLite
## Pruebas de integración para la Maqueta de Mazmorra PoC (Spec 183).
## Verifica la secuencia poc_dungeon.tres, los 4 stages Cyclops y la escena PocDungeonLevel.


func test_poc_dungeon_sequence_loads_four_linked_stages() -> void:
	var seq: StageSequence = load("res://levels/poc_dungeon/poc_dungeon.tres") as StageSequence
	assert_not_null(seq, "poc_dungeon.tres debe cargar como StageSequence")
	assert_eq(seq.stages.size(), 6, "La maqueta PoC debe tener exactamente 6 stages (incluyendo stage_final)")

	var reader := GodotStageMapReader.new()
	var defs: Array[StageDefinition] = reader.read_sequence(seq)
	assert_eq(defs.size(), 6, "GodotStageMapReader debe leer los 6 StageDefinition")

	assert_true(defs[0].has_north_gate, "Stage 1 debe tener NorthGate hacia Stage 2")
	assert_true(defs[1].has_north_gate and defs[1].has_south_gate, "Stage 2 debe tener puertas Norte y Sur")
	assert_true(defs[2].has_north_gate and defs[2].has_south_gate, "Stage 3 debe tener puertas Norte y Sur")
	assert_true(defs[3].has_north_gate and defs[3].has_south_gate, "Stage 4 debe tener puertas Norte y Sur")
	assert_true(defs[4].has_south_gate and defs[4].has_north_gate, "Stage 5 debe tener puertas Norte y Sur")
	assert_eq(defs[4].challenge.challenge_type, StageChallengeConfig.TYPE_SOLVE_PUZZLES, "Stage 5 debe requerir CrystalPedestal")
	assert_true(defs[5].has_south_gate and not defs[5].has_north_gate, "Stage Final debe ser sala terminal con SouthGate")
	assert_eq(defs[4].floors[0].size.x, 16.0, "Stage 5 debe medir 16m de ancho")
	assert_eq(defs[4].floors[0].size.z, 10.0, "Stage 5 debe medir 10m de profundidad")

	for i in range(defs.size()):
		var decor: Node3D = reader.take_decor(i)
		assert_not_null(decor, "Stage %d debe proveer su Decor" % (i + 1))
		var walls: Node = decor.find_child("PerimeterWalls", true, false)
		assert_not_null(walls, "Stage %d debe generar PerimeterWalls vía PerimeterWallCore" % (i + 1))
		assert_true(walls.get_child_count() >= 4, "Stage %d debe tener al menos 4 tramos en PerimeterWalls" % (i + 1))
		for mi in walls.find_children("*", "MeshInstance3D", true, false):
			assert_false((mi as MeshInstance3D).visible, "Stage %d: PerimeterWalls debe iniciar oculto in-game" % (i + 1))
		decor.free()

	reader.clear_decor_cache()


func test_poc_dungeon_level_scene_instantiates_with_bootstrap_hierarchy() -> void:
	var packed: PackedScene = load("res://levels/poc_dungeon/poc_dungeon_level.tscn") as PackedScene
	assert_not_null(packed, "poc_dungeon_level.tscn debe existir y cargar")

	var inst: Node = packed.instantiate()
	assert_not_null(inst, "poc_dungeon_level.tscn debe instanciarse sin errores")
	assert_not_null(inst.get_node_or_null("SubViewportContainer/SubViewport/MainCamera3D"), "Debe tener MainCamera3D dentro de SubViewport")
	assert_not_null(inst.get_node_or_null("FollowCamera"), "Debe tener FollowCamera")
	assert_not_null(inst.get_node_or_null("HubReturnPortal"), "Debe tener HubReturnPortal")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(inst)
		var lvl := inst as PocDungeonLevel
		assert_eq(lvl._stages.size(), 6, "Debe cargar los 6 stages en PocDungeonLevel")
		assert_true(lvl._player.combat_enabled, "PocDungeonLevel debe mantener combate habilitado")
		assert_true(lvl._player.global_position.distance_to(Vector3(0, 0.15, 3.6)) < 0.5, "Debe posicionar al jugador en entry_spawn de Stage 1")
		assert_not_null(lvl._arena_root.find_child("Carryable_barrel_intro", true, false), "Stage 1 debe instanciar la vista blockout de barrel_intro")
		assert_not_null(lvl._arena_root.find_child("PerimeterWalls", true, false), "PocDungeonLevel debe usar PerimeterWalls de PerimeterWallCore")
		assert_null(lvl._arena_root.find_child("PocPerimeterWalls", true, false), "No debe existir fallback PocPerimeterWalls")

		lvl._on_debug_mode_changed(true)
		for mi in lvl._arena_root.find_child("PerimeterWalls", true, false).find_children("*", "MeshInstance3D", true, false):
			assert_true((mi as MeshInstance3D).visible, "Debug/Tab debe mostrar las mallas de PerimeterWalls")
		lvl._on_debug_mode_changed(false)
		for mi in lvl._arena_root.find_child("PerimeterWalls", true, false).find_children("*", "MeshInstance3D", true, false):
			assert_false((mi as MeshInstance3D).visible, "Al desactivar Debug/Tab deben ocultarse las mallas de PerimeterWalls")

		lvl._transition_to_stage(1, true)
		assert_eq(lvl._current_stage_idx, 1, "Debe transicionar limpiamente a Stage 2")

		## Resolver Stage 2, ir a Stage 3 y regresar a Stage 2 verificando persistencia
		var b1: GodotElementalReceptor = lvl._arena_root.find_child("Brasero_Izq", true, false) as GodotElementalReceptor
		var b2: GodotElementalReceptor = lvl._arena_root.find_child("Brasero_Der", true, false) as GodotElementalReceptor
		assert_true(b1 != null and b2 != null, "Stage 2 debe tener ambos braseros")
		b1.force_activate()
		b2.force_activate()
		lvl._puzzle_orchestrator.evaluate_now()
		assert_true(lvl._puzzle_orchestrator.is_output_open("north_gate"), "Puerta de Stage 2 debe abrirse")

		lvl._transition_to_stage(2, true)
		assert_eq(lvl._current_stage_idx, 2, "Debe transicionar a Stage 3")
		lvl._transition_to_stage(1, false)
		assert_eq(lvl._current_stage_idx, 1, "Debe regresar a Stage 2")
		assert_true(lvl._puzzle_orchestrator.is_output_open("north_gate"), "El estado resuelto de Stage 2 debe persistir al volver")

		lvl._transition_to_stage(5, true)
		assert_eq(lvl._current_stage_idx, 5, "Debe transicionar a Stage Final")
		var cake_npc: GodotNpcInteractable = lvl._arena_root.find_child("PortalCakeNpc", true, false) as GodotNpcInteractable
		assert_not_null(cake_npc, "Stage Final debe contener PortalCakeNpc")
		assert_not_null(lvl._arena_root.find_child("HubReturnPortal", true, false), "Stage Final debe contener HubReturnPortal")
		cake_npc.interact()
		assert_true(lvl._dialogue_core.is_active(), "Interactuar con PortalCakeNpc debe abrir DialogueCore")
		assert_eq(str(lvl._dialogue_core.get_current_node().get("text", "")), "The cake is real!", "El diálogo de la torta debe decir 'The cake is real!'")
		lvl._dialogue_core.end_dialogue()

		inst._physics_process(1.0 / 60.0)
		inst._process(1.0 / 60.0)
		assert_not_null(lvl._magic_hud_label, "Debe crear el widget HUD de Nácar")
		assert_true(lvl._magic_hud_label.text.contains("Pyra"), "El widget HUD debe mostrar las cargas y hechizo seleccionado")
		inst.queue_free()
	else:
		inst.free()


func test_godot_puzzle_orchestrator_evaluates_stage_02_and_stage_03_decor() -> void:
	var seq: StageSequence = load("res://levels/poc_dungeon/poc_dungeon.tres") as StageSequence
	var reader := GodotStageMapReader.new()
	var _defs: Array[StageDefinition] = reader.read_sequence(seq)

	var decor_s2: Node3D = reader.take_decor(1)
	assert_not_null(decor_s2, "Stage 2 debe proveer su Decor")
	var inv := InventoryCore.new()
	var orch := GodotPuzzleOrchestrator.new()
	orch.setup(decor_s2, null, inv, null, null)

	assert_false(orch.is_output_open("north_gate"), "La puerta de Stage 2 inicia cerrada antes de encender ambos braseros")
	var b1: GodotElementalReceptor = decor_s2.find_child("Brasero_Izq", true, false) as GodotElementalReceptor
	var b2: GodotElementalReceptor = decor_s2.find_child("Brasero_Der", true, false) as GodotElementalReceptor
	assert_not_null(b1, "Stage 2 debe contener Brasero_Izq")
	assert_not_null(b2, "Stage 2 debe contener Brasero_Der")

	assert_true(b1.try_activate_by_spell(b1.position, "PYRA", 1.65), "Brasero_Izq se enciende con PYRA")
	orch.evaluate_now()
	assert_false(orch.is_output_open("north_gate"), "Con solo 1 brasero, la compuerta AND sigue cerrada")

	assert_true(b2.try_activate_by_spell(b2.position, "PYRA", 1.65), "Brasero_Der se enciende con PYRA")
	orch.evaluate_now()
	assert_true(orch.is_output_open("north_gate"), "Con ambos braseros activos, la puerta de Stage 2 se abre")

	orch.free()
	decor_s2.free()
	reader.clear_decor_cache()


func test_stage4_cristal_crio_activates_at_elevated_ledge() -> void:
	var reader := GodotStageMapReader.new()
	var seq: StageSequence = load("res://levels/poc_dungeon/poc_dungeon.tres") as StageSequence
	reader.read_sequence(seq)
	var decor_s4: Node3D = reader.take_decor(3)
	assert_not_null(decor_s4, "Stage 4 decor debe cargarse")

	var cristal: GodotElementalReceptor = decor_s4.find_child("Cristal_Crio", true, false) as GodotElementalReceptor
	assert_not_null(cristal, "Stage 4 debe contener Cristal_Crio")
	assert_almost_eq(cristal.position.y, 2.6, 0.01, "Cristal_Crio debe estar sobre la repisa de 2.6u")
	assert_false(cristal.try_activate_by_spell(Vector3(cristal.position.x, 0.0, cristal.position.z), "CRIO", 1.65), "Cristal_Crio no debe activarse desde el suelo base (y=0.0)")
	assert_true(cristal.try_activate_by_spell(Vector3(cristal.position.x, 2.0, cristal.position.z), "CRIO", 1.65), "Cristal_Crio debe activarse desde la repisa elevada (y=2.0)")

	decor_s4.free()
	reader.clear_decor_cache()


func test_carry_and_push_box_mutual_exclusion() -> void:
	var player := GodotPlayerController.new()
	player.set_carryable_near(true)
	assert_true(player.is_busy_for_push_box(), "Con un cargable frente al jugador, empujar caja debe quedar bloqueado")
	player.set_carryable_near(false)
	player.set_carrying_state(true, 0.8)
	assert_true(player.is_busy_for_push_box(), "Mientras carga un objeto, empujar caja debe quedar bloqueado")
	player.set_carrying_state(false, 1.0)
	assert_false(player.is_busy_for_push_box(), "Sin carga ni cargable cerca, el jugador puede empujar cajas")

	var cfg := LiftCarryConfig.new()
	var input_adapter := GodotPlayerInputAdapter.new()
	input_adapter.set_ignore_hardware_inputs(true)
	var lift := LiftAndCarryCore.new(cfg, input_adapter)
	var barrel := CarryableEntityCore.new("b1", "Barril", LiftCarryConfig.KIND_BARREL, Vector3(0.0, 0.0, -1.0))
	lift.register_carryable(barrel)
	assert_true(lift.has_lift_candidate(Vector3.ZERO, PI), "has_lift_candidate debe detectar el barril frente al jugador")
	input_adapter.set_simulated_key(KEY_F, true)
	input_adapter.poll_frame()
	var empty_targets: Array[CombatTargetCore] = []
	lift.step_interaction(Vector3.ZERO, PI, true, empty_targets)
	assert_false(lift.is_carrying(), "Con suppress_lift=true (empujando caja), no debe levantar el barril")

	player.free()


func test_poc_dungeon_prop_interact_accepts_gamepad_and_keyboard() -> void:
	var lvl := PocDungeonLevel.new()
	var key_e := InputEventKey.new()
	key_e.keycode = KEY_E
	key_e.pressed = true
	assert_true(lvl._is_prop_interact_event(key_e), "Tecla E debe activar interactuables")

	var joy_rb := InputEventJoypadButton.new()
	joy_rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	joy_rb.pressed = true
	assert_true(lvl._is_prop_interact_event(joy_rb), "Botón RB/R1 del control debe activar interactuables")

	var joy_y := InputEventJoypadButton.new()
	joy_y.button_index = JOY_BUTTON_Y
	joy_y.pressed = true
	assert_true(lvl._is_prop_interact_event(joy_y), "Botón Y/Triángulo del control debe activar interactuables")

	lvl.free()
