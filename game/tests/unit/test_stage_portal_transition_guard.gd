extends GutTestLite

## Suite de Pruebas Unitarias para Spec 151:
## Guardia de transición y rearmado de portales Norte y Sur entre Stages.


func test_portal_rearm_prevents_repeated_stage_jumps_while_inside_gate() -> void:
	var s0 := StageDefinitionBuilder.tutorial_stage(0)
	s0.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)
	var s1 := StageDefinitionBuilder.tutorial_stage(1)
	s1.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)
	var s2 := StageDefinitionBuilder.tutorial_stage(2)
	s2.challenge = StageChallengeConfig.new(StageChallengeConfig.TYPE_NONE)

	var director := TutorialStageDirectorCore.new([s0, s1, s2], 2)
	assert_eq(director.get_current_stage(), 2)

	# Cruzar SouthGate de Stage 2 -> Stage 1
	var south_pos: Vector3 = s2.south_gate.get("position", Vector3(0.0, 0.0, 3.9))
	var res1: Dictionary = director.evaluate_stage_progress(south_pos, true, [])
	assert_true(bool(res1.get("changed", false)), "Primer cruce SouthGate debe cambiar al Stage 1")
	assert_eq(int(res1.get("new_stage", -1)), 1)
	assert_eq(str(res1.get("direction", "")), "SOUTH")

	# Llamadas repetidas mientras el jugador sigue dentro de SouthGate (ej. durante DIAMOND_WIPE)
	var res2: Dictionary = director.evaluate_stage_progress(south_pos, true, [])
	assert_false(bool(res2.get("changed", false)), "No debe volver a cambiar mientras no salga del portal")
	assert_eq(director.get_current_stage(), 1)

	var res3: Dictionary = director.evaluate_stage_progress(south_pos, true, [])
	assert_false(bool(res3.get("changed", false)), "Debe seguir bloqueado en Stage 1")
	assert_eq(director.get_current_stage(), 1)

	# Salir al centro del Stage 1 rearma el portal
	var res_center: Dictionary = director.evaluate_stage_progress(Vector3.ZERO, true, [])
	assert_false(bool(res_center.get("changed", false)))

	# Ahora volver a entrar en SouthGate sí permite regresar al Stage 0
	var s1_south: Vector3 = s1.south_gate.get("position", Vector3(0.0, 0.0, 3.9))
	var res4: Dictionary = director.evaluate_stage_progress(s1_south, true, [])
	assert_true(bool(res4.get("changed", false)), "Tras salir del portal, debe rearmarse y permitir cruzar al Stage 0")
	assert_eq(int(res4.get("new_stage", -1)), 0)


func test_tutorial_level_guards_stage_transition_during_wipe() -> void:
	var src: String = FileAccess.get_file_as_string("res://levels/tutorial/tutorial_level.gd")
	assert_true(src.contains("_is_stage_transitioning"), "tutorial_level.gd debe proteger evaluate_stage_progress con _is_stage_transitioning")
	assert_true(src.contains("is_transitioning()"), "tutorial_level.gd debe bloquear cruces mientras _screen_transition.is_transitioning() sea true")


func test_screen_transition_adapter_exposes_is_transitioning_and_rejects_overlap_cleanly() -> void:
	var adapter := GodotScreenTransitionAdapter.new()
	adapter._ready()
	assert_false(adapter.is_transitioning(), "Debe iniciar inactivo")
	var first_ok: bool = adapter.transition_action(Callable(), ScreenTransitionCore.Preset.DIAMOND_WIPE)
	assert_true(first_ok, "La primera transición debe aceptarse")
	assert_true(adapter.is_transitioning(), "Debe reportar is_transitioning() == true mientras dura")
	var second_ok: bool = adapter.transition_action(Callable(), ScreenTransitionCore.Preset.DIAMOND_WIPE)
	assert_false(second_ok, "Una segunda transición solapada debe devolver false")
	adapter.free()
