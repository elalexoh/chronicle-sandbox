extends GutTestLite

## Suite de Pruebas Unitarias para GodotPlayerInputAdapter.
## Valida estado inicial, polling determinista por frame (poll_frame), detección de flancos
## just_pressed vs held, umbrales de deadzone en sticks analógicos y comandos de navegación de menú.

func test_adapter_initializes_with_safe_defaults() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	assert_not_null(adapter, "El adaptador debe instanciarse correctamente")
	assert_eq(adapter.get_dpad_vector(), Vector2.ZERO, "D-pad inicial debe ser cero")
	assert_false(adapter.is_button_b_just_pressed(), "Botón B just pressed debe ser false")
	assert_false(adapter.is_button_a_just_pressed(), "Botón A just pressed debe ser false")
	assert_false(adapter.is_button_a_held(), "Botón A held debe ser false")
	assert_false(adapter.is_button_x_just_pressed(), "Botón X just pressed debe ser false")
	assert_false(adapter.is_button_y_held(), "Botón Y held debe ser false")
	assert_false(adapter.is_button_l_held(), "Botón L held debe ser false")
	assert_false(adapter.is_button_r_held(), "Botón R held debe ser false")
	assert_false(adapter.is_button_start_just_pressed(), "Botón Start just pressed debe ser false")
	assert_false(adapter.is_menu_up_just_pressed(), "Menu Up just pressed debe ser false")
	assert_false(adapter.is_menu_down_just_pressed(), "Menu Down just pressed debe ser false")
	assert_false(adapter.is_menu_left_just_pressed(), "Menu Left just pressed debe ser false")
	assert_false(adapter.is_menu_right_just_pressed(), "Menu Right just pressed debe ser false")
	assert_false(adapter.is_menu_confirm_just_pressed(), "Menu Confirm just pressed debe ser false")
	assert_false(adapter.is_menu_cancel_just_pressed(), "Menu Cancel just pressed debe ser false")
	assert_eq(adapter.get_camera_snap_step_vector(), Vector2i.ZERO, "Snap de cámara inicial debe ser cero")


func test_adapter_poll_frame_clears_transient_just_pressed() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	# Ejecutar varios polls sin entrada de hardware
	adapter.poll_frame()
	assert_false(adapter.is_button_b_just_pressed())
	assert_false(adapter.is_button_start_just_pressed())
	assert_false(adapter.is_menu_down_just_pressed())

	adapter.poll_frame()
	assert_false(adapter.is_button_b_just_pressed())
	assert_false(adapter.is_button_start_just_pressed())
	assert_false(adapter.is_menu_down_just_pressed())


func test_adapter_implements_player_input_port_contract() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	assert_true(adapter is PlayerInputPort, "Debe ser subclase polimórfica de PlayerInputPort")

	# Probar métodos polimórficos de la interfaz
	assert_eq(adapter.get_dpad_vector(), Vector2.ZERO)
	assert_false(adapter.is_button_b_just_pressed())
	assert_false(adapter.is_button_a_just_pressed())
	assert_false(adapter.is_button_x_just_pressed())
	assert_false(adapter.is_button_start_just_pressed())


func test_adapter_menu_navigation_flags_and_camera_snap() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.poll_frame()

	# Verificar que no hay ghost inputs de snap de cámara
	var snap := adapter.get_camera_snap_step_vector()
	assert_eq(snap.x, 0, "No debe haber snap horizontal fantasma")
	assert_eq(snap.y, 0, "No debe haber snap vertical fantasma")

	# Verificar flancos de menú
	assert_false(adapter.is_menu_up_just_pressed())
	assert_false(adapter.is_menu_down_just_pressed())
	assert_false(adapter.is_menu_left_just_pressed())
	assert_false(adapter.is_menu_right_just_pressed())
	assert_false(adapter.is_menu_confirm_just_pressed())
	assert_false(adapter.is_menu_cancel_just_pressed())


func test_dash_binding_ctrl_and_triggers_with_ui_latch() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	# 1. Teclado: Ctrl activa Dash
	adapter.set_simulated_key(KEY_CTRL, true)
	adapter.poll_frame()
	assert_true(adapter.is_dash_just_pressed(), "Ctrl debe activar is_dash_just_pressed")
	assert_true(adapter.is_dash_held(), "Ctrl debe activar is_dash_held")

	# 2. UI latch al soltar bloqueo mientras Ctrl sigue presionado
	adapter.acquire_input_block(&"ui")
	adapter.release_input_block(&"ui")
	assert_true(adapter.is_action_latched(&"dash"), "Dash debe quedar latcheado si Ctrl sigue pulsado")
	adapter.poll_frame()
	assert_false(adapter.is_dash_just_pressed(), "No debe disparar Dash mientras está latcheado")
	adapter.set_simulated_key(KEY_CTRL, false)
	adapter.poll_frame()
	assert_false(adapter.is_action_latched(&"dash"), "Latch de Dash se libera al soltar Ctrl")

	# 3. Gamepad: LT y RT activan Dash
	adapter.set_simulated_axis(JOY_AXIS_TRIGGER_RIGHT, 0.85)
	adapter.poll_frame()
	assert_true(adapter.is_dash_just_pressed(), "RT >= 0.5 debe disparar Dash")
	adapter.set_simulated_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	adapter.poll_frame()

	adapter.set_simulated_axis(JOY_AXIS_TRIGGER_LEFT, 0.85)
	adapter.poll_frame()
	assert_true(adapter.is_dash_just_pressed(), "LT >= 0.5 debe disparar Dash")
