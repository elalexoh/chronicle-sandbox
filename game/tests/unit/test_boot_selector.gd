extends GutTestLite
## Suite de pruebas unitarias para BootSelector con soporte de Teclado y Gamepad.

func test_boot_selector_instantiates_and_has_buttons() -> void:
	var scene := load("res://src/scenes/boot_selector.tscn") as PackedScene
	assert_not_null(scene, "La escena boot_selector.tscn debe existir")

	var selector := scene.instantiate() as BootSelector
	assert_not_null(selector, "Debe instanciarse como BootSelector")

	selector._ready()

	assert_not_null(selector.get_tutorial_button(), "El botón de Mazmorra Tutorial debe existir")
	assert_not_null(selector.get_sandbox_button(), "El botón de Painted Valley debe existir")
	assert_not_null(selector.get_showroom_button(), "El botón de Showroom debe existir")
	assert_not_null(selector.get_inicio_button(), "El botón de Inicio Cyclops debe existir")
	assert_not_null(selector.get_hub_town_button(), "El botón de Hub Town Prototype debe existir")
	assert_not_null(selector.get_toon_hatching_button(), "El botón de Sala Toon Hatching debe existir")
	assert_not_null(selector.get_transitions_button(), "El botón de Transiciones debe existir")
	assert_not_null(selector.get_sky_button(), "El botón de GodotSkys debe existir")
	assert_not_null(selector.get_painted_sky_button(), "El botón de Painted Valley Sky debe existir")
	assert_not_null(selector.get_anime_2d_button(), "El botón de Anime Sky 2D debe existir")
	assert_not_null(selector.get_ghibli_3d_button(), "El botón de Ghibli Clouds 3D debe existir")
	assert_not_null(selector.get_footer_label(), "El pie de ayuda debe existir")

	# Verificar foco inicial
	assert_eq(selector.get_focused_index(), 0, "El índice enfocado inicial debe ser 0 (Tutorial)")

	selector.free()


func test_boot_selector_gamepad_navigation_and_adaptive_footer() -> void:
	var selector := BootSelector.new()
	selector._ready()

	var footer := selector.get_footer_label()
	assert_true(footer.text.contains("[1]"), "Inicialmente debe mostrar atajos de Teclado")

	# Simular evento D-Pad Down de Gamepad
	var joy_down := InputEventJoypadButton.new()
	joy_down.button_index = JOY_BUTTON_DPAD_DOWN
	joy_down.pressed = true
	selector._unhandled_input(joy_down)

	assert_eq(selector.get_focused_index(), 1, "D-Pad Down debe enfocar el botón 1 (Bosque)")
	assert_true(selector.get_input_device().is_gamepad(), "El dispositivo activo debe ser Gamepad")
	assert_true(footer.text.contains("[D-Pad ↑/↓]"), "El pie debe adaptarse a prompts de Gamepad")

	# Simular evento D-Pad Up de Gamepad
	var joy_up := InputEventJoypadButton.new()
	joy_up.button_index = JOY_BUTTON_DPAD_UP
	joy_up.pressed = true
	selector._unhandled_input(joy_up)

	assert_eq(selector.get_focused_index(), 0, "D-Pad Up debe volver a enfocar el botón 0 (Tutorial)")

	# Conmutar de vuelta a teclado al pulsar una tecla
	var key_evt := InputEventKey.new()
	key_evt.keycode = KEY_DOWN
	key_evt.pressed = true
	selector._unhandled_input(key_evt)

	assert_eq(selector.get_focused_index(), 1, "Flecha Abajo en teclado debe enfocar botón 1")
	assert_true(selector.get_input_device().is_keyboard(), "El dispositivo debe volver a ser Teclado")
	assert_true(footer.text.contains("[1]"), "El pie debe volver a mostrar atajos de Teclado")

	selector.free()
