extends GutTestLite
## Pruebas unitarias para Spec 208: Pantalla de Introducción Narrativa (Intro Crawl).


func test_intro_crawl_core_text_progress_and_skip() -> void:
	var core := DemoIntroCrawlCore.new(10.0, 2.0)
	assert_true(core.get_text().contains("Stratus"), "Debe incluir Stratus en mayúscula")
	assert_true(core.get_text().contains("Durazno, una ninfa del Pueblo Neblinoso"), "Debe incluir el cierre corregido de Durazno")
	assert_false(core.is_finished(), "No debe iniciar terminado")
	assert_almost_eq(core.get_scroll_progress(), 0.0, 0.001, "Progreso inicial debe ser 0.0")

	core.step(5.0)
	assert_almost_eq(core.get_scroll_progress(), 0.5, 0.001, "A mitad de duración debe estar en 0.5")
	assert_false(core.is_finished(), "A mitad de duración no debe haber terminado")

	core.step(5.5)
	assert_almost_eq(core.get_scroll_progress(), 1.0, 0.001, "Al completar scroll debe llegar a 1.0")
	assert_false(core.is_finished(), "Debe esperar end_hold_sec antes de terminar")

	core.step(2.0)
	assert_true(core.is_finished(), "Debe terminar tras scroll_duration + end_hold")
	assert_false(core.was_skipped(), "No debe marcarse como saltado si terminó naturalmente")

	core.reset()
	assert_false(core.is_finished(), "Reset debe reiniciar el estado")
	core.skip()
	assert_true(core.is_finished(), "Skip debe terminar inmediatamente")
	assert_true(core.was_skipped(), "Skip debe marcar was_skipped()")


func test_intro_crawl_scene_instantiates_and_handles_skip() -> void:
	var packed := load("res://src/scenes/demo_intro_crawl.tscn") as PackedScene
	assert_not_null(packed, "demo_intro_crawl.tscn debe cargar correctamente")
	var inst := packed.instantiate() as GodotDemoIntroCrawl
	assert_not_null(inst, "Debe instanciar GodotDemoIntroCrawl")
	inst._setup_audio()
	inst._update_skip_label()
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	inst._unhandled_input(ev)
	assert_true(inst.get_core().is_finished(), "Pulsar Espacio debe saltar la introducción")
	assert_true(inst.get_core().was_skipped(), "Debe registrar que fue saltada")
	inst.free()
