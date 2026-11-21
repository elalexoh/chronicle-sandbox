class_name TestScreenTransition
extends GutTestLite
## Pruebas unitarias para el sistema de transiciones modulares de pantalla.
## Valida el núcleo lógico determinista ScreenTransitionCore y el adaptador visual.


func test_initial_state_is_idle_and_unblocked() -> void:
	var core := ScreenTransitionCore.new(0.3, 0.05, 0.3)
	assert_eq(core.get_state(), ScreenTransitionCore.State.IDLE, "Estado inicial debe ser IDLE")
	assert_eq(core.get_progress(), 0.0, "El progreso inicial debe ser 0.0")
	assert_false(core.is_active(), "No debe estar activo inicialmente")
	assert_false(core.is_input_blocked(), "Los controles no deben estar bloqueados en IDLE")


func test_fading_out_advances_monotonically_and_blocks_input() -> void:
	var core := ScreenTransitionCore.new(0.2, 0.1, 0.2)
	var started := core.start_transition(ScreenTransitionCore.Preset.DIAMOND_WIPE)
	assert_true(started, "La transición debe iniciar con éxito")
	assert_eq(core.get_state(), ScreenTransitionCore.State.FADING_OUT, "Estado debe ser FADING_OUT")
	assert_true(core.is_active(), "Debe reportar activo")
	assert_true(core.is_input_blocked(), "Los controles deben bloquearse durante el fade out")

	# Avanzar la mitad del tiempo de salida
	core.step(0.1)
	assert_almost_eq(core.get_progress(), 0.5, 0.05, "Progreso a mitad de fade out debe rondar 0.5")

	# Avanzar el resto para cubrir la pantalla
	core.step(0.1)
	assert_eq(core.get_state(), ScreenTransitionCore.State.COVERED, "Al completar fade out debe estar en COVERED")
	assert_eq(core.get_progress(), 1.0, "En COVERED el progreso debe ser exactamente 1.0")
	assert_true(core.is_input_blocked(), "En COVERED los controles deben seguir bloqueados")


func test_covered_triggers_callback_once_at_full_progress() -> void:
	var core := ScreenTransitionCore.new(0.2, 0.1, 0.2)
	var callback_executed: Array = []
	var signal_emitted: Array = []

	core.covered.connect(func() -> void: signal_emitted.append(1))

	var callback: Callable = func() -> void:
		callback_executed.append(1)

	core.start_transition(ScreenTransitionCore.Preset.CIRCLE_IRIS, callback)

	# Avanzar hasta entrar en COVERED
	core.step(0.2)
	assert_eq(callback_executed.size(), 1, "El callback de acción en pantalla cubierta debe ejecutarse exactamente 1 vez")
	assert_eq(signal_emitted.size(), 1, "La señal covered debe emitirse exactamente 1 vez")


func test_fading_in_decreases_progress_to_zero_and_returns_to_idle() -> void:
	var core := ScreenTransitionCore.new(0.2, 0.1, 0.2)
	var finished_events: Array = []
	core.transition_finished.connect(func() -> void: finished_events.append(1))

	core.start_transition(ScreenTransitionCore.Preset.FADE_BLACK)
	core.step(0.2) # Entra a COVERED
	assert_eq(core.get_state(), ScreenTransitionCore.State.COVERED)

	core.step(0.1) # Pasa hold_duration y entra a FADING_IN
	assert_eq(core.get_state(), ScreenTransitionCore.State.FADING_IN, "Debe pasar a FADING_IN tras hold_duration")
	assert_false(core.is_input_blocked(), "En FADING_IN el jugador ya puede retomar control de su personaje")

	core.step(0.1) # Mitad de FADING_IN
	assert_almost_eq(core.get_progress(), 0.5, 0.05, "Progreso debe descender a ~0.5")

	core.step(0.1) # Fin de FADING_IN
	assert_eq(core.get_state(), ScreenTransitionCore.State.IDLE, "Debe regresar a IDLE")
	assert_eq(core.get_progress(), 0.0, "Progreso debe regresar a 0.0")
	assert_false(core.is_active(), "No debe estar activo al finalizar")
	assert_eq(finished_events.size(), 1, "Señal transition_finished debe emitirse al completar")


func test_concurrent_start_request_ignored_while_active() -> void:
	var core := ScreenTransitionCore.new(0.3, 0.1, 0.3)
	core.start_transition(ScreenTransitionCore.Preset.HORIZONTAL_WIPE)
	core.step(0.1)

	var second_attempt := core.start_transition(ScreenTransitionCore.Preset.DIAMOND_WIPE)
	assert_false(second_attempt, "Una segunda transición simultánea debe rechazarse")
	assert_eq(core.get_preset(), ScreenTransitionCore.Preset.HORIZONTAL_WIPE, "El preset original debe mantenerse")


func test_adapter_lifecycle_and_headless_safety() -> void:
	var adapter := GodotScreenTransitionAdapter.new()
	adapter.fade_out_duration = 0.1
	adapter.hold_duration = 0.05
	adapter.fade_in_duration = 0.1

	var action_ran: Array = []
	adapter.transition_action(func() -> void: action_ran.append(1), ScreenTransitionCore.Preset.FADE_BLACK)

	assert_true(adapter.is_input_blocked(), "El adaptador debe reportar input bloqueado al iniciar")

	# Simular avance de cuadros
	adapter._process(0.1)
	assert_eq(action_ran.size(), 1, "La acción en pantalla cubierta debe haberse ejecutado en el adaptador")

	adapter._process(0.05) # Hold
	adapter._process(0.1)  # Fade in

	assert_false(adapter.is_input_blocked(), "Tras completar el ciclo, el input debe estar desbloqueado")
	assert_false(adapter.get_core().is_active(), "El core del adaptador debe estar en IDLE")

	adapter.free()
