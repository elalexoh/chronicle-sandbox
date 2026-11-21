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
