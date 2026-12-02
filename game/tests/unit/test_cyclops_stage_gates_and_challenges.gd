extends GutTestLite

## Suite de Pruebas Unitarias para Spec 147:
## Puertas Cyclops (Muro Bloqueado / Marco Abierto), eliminación de gate.glb y criterios de Stages.


func test_tutorial_director_type_none_starts_open_and_active_challenge_starts_closed() -> void:
	var def_none := StageDefinition.new()
	def_none.stage_id = "stage_none"
	def_none.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)

	var def_combat := StageDefinition.new()
	def_combat.stage_id = "stage_combat"
	def_combat.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_DEFEAT_ENEMIES, {"count": 1})

	var director := TutorialStageDirectorCore.new([def_none, def_combat], 0)
	assert_true(director.is_stage_completed(0), "Stage TYPE_NONE debe iniciar completado desde frame 0")
	assert_true(director.is_north_gate_open(), "Stage TYPE_NONE debe iniciar con puerta abierta")
	assert_false(director.is_stage_completed(1), "Stage con reto activo debe iniciar sin completar")


func test_gate_marker_uses_cyclops_open_frame_without_gate_glb() -> void:
	var gm := GateMarker.new()
	gm.side = "NORTH"
	gm.gap_width = 1.6
	var preview: Node3D = gm._create_editor_preview_node()
	assert_not_null(preview, "GateMarker debe generar preview Cyclops")
	assert_eq(preview.name, "CyclopsGateFramePreview")
	assert_not_null(preview.get_node_or_null("LeftPillar"), "Debe incluir LeftPillar Cyclops")
	assert_not_null(preview.get_node_or_null("RightPillar"), "Debe incluir RightPillar Cyclops")
	assert_not_null(preview.get_node_or_null("TopLintel"), "Debe incluir TopLintel Cyclops")

	var gm_src: String = FileAccess.get_file_as_string("res://src/adapters/stage_map/markers/gate_marker.gd")
	assert_false(gm_src.contains("gate.glb"), "GateMarker no debe usar gate.glb")
	preview.free()
	gm.free()


func test_arena_adapter_stage4_partial_puzzle_keeps_cyclops_wall_closed_until_stage_complete() -> void:
	var arena_root := Node3D.new()
	var def := StageDefinitionBuilder.tutorial_stage(3) # Stage 4: SOLVE_PUZZLES
	var cfg := ArenaLayoutConfig.new()
	cfg.apply_stage_definition(def, false)

	var adapter := GodotCombatArenaAdapter.new(arena_root, cfg)
	adapter.setup_targets_from_config(cfg)
	adapter.set_tutorial_stage_state(3, false)

	var gate_root: Node3D = arena_root.get_node_or_null("PuzzleDungeonGate") as Node3D
	assert_not_null(gate_root, "Debe construir PuzzleDungeonGate")
	var open_frame: Node3D = gate_root.get_node_or_null("OpenFrame") as Node3D
	var closed_wall: Node3D = gate_root.get_node_or_null("ClosedWall") as Node3D
	assert_not_null(open_frame, "Debe existir OpenFrame Cyclops")
	assert_not_null(closed_wall, "Debe existir ClosedWall Cyclops")
	assert_true(open_frame.visible, "OpenFrame siempre visible")
	assert_true(closed_wall.visible, "ClosedWall debe estar visible mientras el reto esté incompleto")

	# Simular que el jugador pisa SOLO el interruptor de peso (sin completar el pedestal)
	var puzzle: DungeonPuzzleCore = adapter.get_puzzle_core()
	assert_not_null(puzzle)
	puzzle.evaluate_puzzles(puzzle.get_switch_position(), [])
	assert_true(puzzle.is_switch_pressed(), "El interruptor debe activarse")
	assert_false(puzzle.is_pedestal_unlocked(), "El pedestal sigue bloqueado")
	adapter.sync_visuals(1.0 / 60.0)
	assert_true(closed_wall.visible, "En modo tutorial, activar solo 1 de 2 requisitos NO debe abrir la puerta Norte")

	# Al completarse el reto del Stage, se abre la puerta Norte y desaparece ClosedWall
	adapter.set_tutorial_stage_state(3, true)
	adapter.sync_visuals(1.0 / 60.0)
	assert_false(closed_wall.visible, "ClosedWall debe ocultarse al abrir la puerta Norte dejando el Marco Abierto Cyclops")
	assert_true(open_frame.visible, "OpenFrame debe permanecer visible")

	arena_root.free()
