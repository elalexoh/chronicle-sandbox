extends GutTestLite
## Pruebas unitarias para Spec 207: Pantalla de Título en Modo Demo.


func test_demo_title_core_labels_badge_and_navigation() -> void:
	var core := DemoTitleScreenCore.new("0.1.0", "CoralBone")
	assert_eq(core.get_title_text(), "CoralBone", "Debe exponer el título del juego")
	assert_eq(core.get_corner_badge_text(), "Demo técnica · v0.1.0", "Debe formatear la etiqueta de demo y versión")
	assert_eq(core.get_selected_action(), DemoTitleScreenCore.ACTION_START_GAME, "Por defecto apunta a Empezar partida")

	core.move_selection(1)
	assert_eq(core.get_selected_action(), DemoTitleScreenCore.ACTION_OPTIONS, "Debe navegar a Opciones")
	var act: String = core.activate_selected()
	assert_eq(act, DemoTitleScreenCore.ACTION_OPTIONS, "Debe activar Opciones")
	assert_true(core.is_options_open(), "Al activar Opciones debe marcar _options_open")

	core.move_selection(1)
	assert_eq(core.get_selected_action(), DemoTitleScreenCore.ACTION_OPTIONS, "Con Opciones abiertas no debe mover el cursor principal")
	core.close_options()
	assert_false(core.is_options_open(), "Debe cerrar Opciones")

	core.move_selection(1)
	assert_eq(core.get_selected_action(), DemoTitleScreenCore.ACTION_QUIT, "Debe navegar a Salir")


func test_demo_option_rows_exclude_return_to_hub() -> void:
	PlayerSessionCore.reset_to_defaults()
	var sm := StartMenuCore.new(null, ClavatStatsCore.new(), InventoryCore.new(), FollowCameraCore.new())
	var rows: Array[Dictionary] = DemoTitleScreenCore.build_demo_option_rows(sm)
	assert_true(rows.size() >= 8, "Debe incluir las opciones compartidas del juego")

	var ids: Array[String] = []
	for r in rows:
		ids.append(str(r.get("id", "")))
	assert_false(ids.has("return_hub"), "En la Pantalla de Título no debe existir opción de volver al Hub")
	assert_true(ids.has("volume_master"), "Debe incluir control de Volumen General")
	assert_true(ids.has("stepped_15fps"), "Debe incluir control de Animación 15/60 FPS")
	assert_true(ids.has("close_options"), "Debe incluir acción para cerrar Opciones")


func test_demo_title_scene_instantiates_cleanly() -> void:
	var packed := load("res://src/scenes/demo_title_screen.tscn") as PackedScene
	assert_not_null(packed, "demo_title_screen.tscn debe cargar correctamente")
	var inst := packed.instantiate() as GodotDemoTitleScreen
	assert_not_null(inst, "Debe instanciar GodotDemoTitleScreen")
	var core := inst.get_core()
	assert_eq(core.get_title_text(), "CoralBone", "El título en escena debe ser CoralBone")
	assert_true(core.get_corner_badge_text().begins_with("Demo técnica · v"), "Debe mostrar Demo técnica y versión")
	inst._setup_audio()
	inst._setup_options_menu()
	inst._apply_audio_volumes()
	var ev_down := InputEventKey.new()
	ev_down.keycode = KEY_S
	ev_down.pressed = true
	inst._unhandled_input(ev_down)
	assert_eq(core.get_selected_action(), DemoTitleScreenCore.ACTION_OPTIONS, "Pulsar S debe mover foco a Opciones")
	var ev_a := InputEventJoypadButton.new()
	ev_a.button_index = JOY_BUTTON_A
	ev_a.pressed = true
	inst._unhandled_input(ev_a)
	assert_true(core.is_options_open(), "Pulsar JOY_BUTTON_A sobre Opciones debe abrir el submenú")
	inst.free()


func test_skip_demo_title_once_flag_consumes_cleanly() -> void:
	PlayerSessionCore.reset_to_defaults()
	assert_false(PlayerSessionCore.consume_skip_demo_title_once(), "Por defecto no debe omitir la pantalla de título")
	PlayerSessionCore.set_skip_demo_title_once(true)
	assert_true(PlayerSessionCore.consume_skip_demo_title_once(), "La primera lectura debe consumir true")
	assert_false(PlayerSessionCore.consume_skip_demo_title_once(), "La segunda lectura debe volver a false")
