extends GutTestLite

## Pruebas de integración para la escena principal de la Mazmorra Tutorial (main.tscn).
## Valida instanciación, prompts adaptativos en el HUD inferior,
## conmutación de telemetría de depuración con [Back] y paridad de D-Pad para pixelado.

func test_tutorial_main_scene_instantiates_and_has_adaptive_hud() -> void:
	var scene := load("res://src/scenes/main.tscn") as PackedScene
	assert_not_null(scene, "La escena main.tscn debe existir y ser válida")

	var main_scene := scene.instantiate() as Node
	assert_not_null(main_scene, "Debe instanciarse correctamente la escena principal")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(main_scene)
	else:
		main_scene._ready()

	# 1. Verificar presencia de componentes clave
	assert_not_null(main_scene.get_input_device(), "Debe contar con InputDeviceCore")
	var rof_hud: Label = main_scene.get_rof_hud_label()
	assert_not_null(rof_hud, "Debe contar con Label de HUD de Ring of Fates")

	# 2. Verificar prompts iniciales de Teclado
	assert_true(main_scene.get_input_device().is_keyboard(), "Por defecto debe estar en modo Teclado")
	assert_true(rof_hud.text.contains("Magia [E/R]"), "En teclado debe mostrar prompt [E/R]")
	assert_true(rof_hud.text.contains("[ESC]: Menú"), "En teclado debe mostrar prompt [ESC]")

	# 3. Simular evento de Gamepad: JOY_BUTTON_BACK para conmutar telemetría y cambiar a Gamepad
	var joy_back := InputEventJoypadButton.new()
	joy_back.button_index = JOY_BUTTON_BACK
	joy_back.pressed = true
	main_scene._unhandled_input(joy_back)

	assert_true(main_scene.get_input_device().is_gamepad(), "El dispositivo activo debe cambiar a Gamepad")
	assert_true(rof_hud.text.contains("Magia [RB]"), "En Gamepad debe mostrar prompt [RB]")
	assert_true(rof_hud.text.contains("[Start]: Menú"), "En Gamepad debe mostrar prompt [Start]")

	var debug_hud: Label = main_scene.get_debug_hud_label()
	if debug_hud != null:
		assert_true(debug_hud.visible, "JOY_BUTTON_BACK debe hacer visible la telemetría de depuración")

	# 4. Comprobar que en Gameplay el D-Pad no altera la escala de resolución (reservado a movimiento)
	var initial_scale: int = main_scene.get_current_pixel_scale()
	var joy_dpad_up := InputEventJoypadButton.new()
	joy_dpad_up.button_index = JOY_BUTTON_DPAD_UP
	joy_dpad_up.pressed = true
	main_scene._unhandled_input(joy_dpad_up)

	assert_eq(main_scene.get_current_pixel_scale(), initial_scale, "En Gameplay el D-Pad no debe alterar la escala de resolución")

	# 5. Abrir menú con Start
	var joy_start := InputEventJoypadButton.new()
	joy_start.button_index = JOY_BUTTON_START
	joy_start.pressed = true
	main_scene._unhandled_input(joy_start)
	assert_true(main_scene.get_start_menu_core().is_open(), "JOY_BUTTON_START debe abrir el Menú START")

	# 6. Paridad Universal de Magia y VFX en el Tutorial
	assert_not_null(main_scene.get_magic_visual_adapter(), "El Tutorial debe instanciar GodotMagicVisualAdapter con paridad total al Bosque")
	var opts: Array[Dictionary] = main_scene._build_config_options_list()
	assert_eq(opts.size(), 10, "El menú debe tener 10 opciones clásicas")
	assert_eq(str(opts[1].get("title", "")), "Visibilidad del Glifo", "La opción 1 debe ser Visibilidad del Glifo")

	if main_scene.has_method("clean_up"):
		main_scene.clean_up()
	if main_scene.get_parent() != null:
		main_scene.get_parent().remove_child(main_scene)
	main_scene.free()


func test_tutorial_director_infinite_loop_from_stage_5_to_stage_1() -> void:
	## Validar que al cruzar la NorthGate del último Stage (Stage 5), se reinicia al Stage 1
	var stages: Array[StageDefinition] = []
	for i in range(5):
		stages.append(StageDefinitionBuilder.tutorial_stage(i))

	var director := TutorialStageDirectorCore.new(stages, 4) # Iniciar en Stage 5 (index 4)
	assert_eq(director.get_current_stage(), 4, "Debe iniciar en Stage 5")
	assert_true(director.loop_sequence, "loop_sequence debe estar activo por defecto")

	# Forzar puerta abierta del altar
	director._completed_stages[4] = true
	assert_true(director.is_north_gate_open(), "La puerta norte debe estar abierta")

	# Simular que el jugador cruza hacia el portal norte (Z <= -4.8 + margin)
	var trans := director.evaluate_stage_progress(
		Vector3(0.0, 0.0, -5.0),
		true,
		[],
		null,
		null,
		null
	)
	assert_true(bool(trans.get("changed", false)), "Debe disparar cambio de stage")
	assert_eq(int(trans.get("new_stage", -1)), 0, "Debe regresar al Stage 1 (índice 0) en bucle infinito continuo")
	assert_eq(str(trans.get("direction", "")), "NORTH", "La dirección debe ser NORTH")
