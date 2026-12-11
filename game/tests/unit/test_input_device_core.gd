extends GutTestLite

## Pruebas unitarias para InputDeviceCore.
## Valida estado inicial, conmutación de dispositivos, procesamiento de eventos InputEvent,
## prompts por acción y formateo de atajos contextuales para los HUDs.

func test_initial_state_defaults_to_keyboard() -> void:
	var core := InputDeviceCore.new()
	assert_eq(core.get_active_device(), InputDeviceCore.DEVICE_KEYBOARD, "El dispositivo inicial debe ser Teclado")
	assert_true(core.is_keyboard(), "is_keyboard() debe retornar true por defecto")
	assert_false(core.is_gamepad(), "is_gamepad() debe retornar false por defecto")


func test_set_active_device_and_signal() -> void:
	var core := InputDeviceCore.new()
	var signal_emitted: Array = []
	core.device_changed.connect(func(dev: int) -> void: signal_emitted.append(dev))

	var changed := core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_true(changed, "set_active_device debe retornar true cuando cambia")
	assert_true(core.is_gamepad(), "Debe ser gamepad ahora")
	assert_eq(signal_emitted.size(), 1, "Debe emitirse la señal device_changed")
	assert_eq(signal_emitted[0], InputDeviceCore.DEVICE_GAMEPAD)

	# Cambiar al mismo dispositivo no debe notificar ni cambiar
	var no_change := core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_false(no_change, "set_active_device debe retornar false si ya tenía ese dispositivo")
	assert_eq(signal_emitted.size(), 1, "No debe emitir señal duplicada")


func test_process_input_event_transitions() -> void:
	var core := InputDeviceCore.new()

	# 1. Evento de Gamepad Button debe conmutar a Gamepad
	var joy_btn := InputEventJoypadButton.new()
	joy_btn.button_index = JOY_BUTTON_A
	joy_btn.pressed = true
	var changed_to_pad := core.process_input_event(joy_btn)
	assert_true(changed_to_pad, "JoypadButton debe conmutar a Gamepad")
	assert_true(core.is_gamepad(), "El estado debe ser Gamepad")

	# 2. Evento de Teclado debe conmutar a Teclado
	var key_evt := InputEventKey.new()
	key_evt.keycode = KEY_W
	key_evt.pressed = true
	var changed_to_kb := core.process_input_event(key_evt)
	assert_true(changed_to_kb, "InputEventKey debe conmutar a Teclado")
	assert_true(core.is_keyboard(), "El estado debe ser Teclado")

	# 3. JoypadMotion bajo el umbral de deadzone (drift) no debe conmutar
	var joy_drift := InputEventJoypadMotion.new()
	joy_drift.axis = JOY_AXIS_LEFT_X
	joy_drift.axis_value = 0.15 # Menor al umbral 0.35
	var changed_drift := core.process_input_event(joy_drift)
	assert_false(changed_drift, "Movimiento menor al deadzone no debe activar Gamepad")
	assert_true(core.is_keyboard(), "Debe mantenerse en Teclado")

	# 4. JoypadMotion con magnitud suficiente debe conmutar a Gamepad
	var joy_motion := InputEventJoypadMotion.new()
	joy_motion.axis = JOY_AXIS_LEFT_X
	joy_motion.axis_value = 0.85
	var changed_motion := core.process_input_event(joy_motion)
	assert_true(changed_motion, "JoypadMotion sobre el umbral debe conmutar a Gamepad")
	assert_true(core.is_gamepad(), "Debe ser Gamepad ahora")


func test_action_prompts_for_devices() -> void:
	var core := InputDeviceCore.new()

	# Pruebas en Teclado
	core.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)
	assert_eq(core.get_prompt("toggle_hud"), "[TAB]")
	assert_eq(core.get_prompt("wind"), "[V]")
	assert_eq(core.get_prompt("jump"), "Espacio")
	assert_eq(core.get_prompt("dash"), "[Ctrl]")
	assert_eq(core.get_prompt("confirm"), "[Enter / Espacio]")

	# Pruebas en Gamepad
	core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_eq(core.get_prompt("toggle_hud"), "[Back]")
	assert_eq(core.get_prompt("menu"), "[Start]")
	assert_eq(core.get_prompt("jump"), "(A)")
	assert_eq(core.get_prompt("dash"), "[LT/RT]")
	assert_eq(core.get_prompt("confirm"), "(A)")
	assert_eq(core.get_prompt("cancel"), "(B)")


func test_format_shortcuts_for_contexts() -> void:
	var core := InputDeviceCore.new()

	# Selector de Escenas
	core.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)
	assert_true(core.format_boot_shortcuts().contains("[1], [2], [3] o [4]"))
	core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_true(core.format_boot_shortcuts().contains("[D-Pad ↑/↓]"))
	assert_true(core.format_boot_shortcuts().contains("(A)"))

	# Bosque
	core.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)
	var forest_kb := core.format_forest_shortcuts(false)
	assert_true(forest_kb.contains("[TAB] Ocultar HUD"))
	assert_true(forest_kb.contains("[V] Viento"))
	core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	var forest_pad := core.format_forest_shortcuts(false)
	assert_true(forest_pad.contains("[Back] Ocultar HUD"))
	assert_true(forest_pad.contains("[Start] Configuración"))

	# Tutorial
	core.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)
	assert_true(core.format_tutorial_shortcuts(false).contains("[TAB] Telemetría"))
	core.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_true(core.format_tutorial_shortcuts(false).contains("[Back] Telemetría"))


func test_handle_input_event_alias() -> void:
	var core := InputDeviceCore.new()
	assert_true(core.is_keyboard())

	var joy_btn := InputEventJoypadButton.new()
	joy_btn.button_index = JOY_BUTTON_START
	joy_btn.pressed = true

	# handle_input_event debe comportarse igual a process_input_event
	var changed := core.handle_input_event(joy_btn)
	assert_true(changed, "handle_input_event debe retornar true al conmutar")
	assert_true(core.is_gamepad(), "Debe conmutar a gamepad")

	var key_evt := InputEventKey.new()
	key_evt.keycode = KEY_SPACE
	key_evt.pressed = true
	changed = core.handle_input_event(key_evt)
	assert_true(changed, "handle_input_event debe retornar true al volver a teclado")
	assert_true(core.is_keyboard(), "Debe conmutar a teclado")
