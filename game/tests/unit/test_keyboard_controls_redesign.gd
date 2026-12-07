extends GutTestLite

## Suite de pruebas unitarias para Spec 184:
## Auditoría y Rediseño de Controles de Teclado y Ratón (Opción A: Action-RPG PC)
## + Prompts dinámicos por dispositivo en InputDeviceCore y adaptadores.


func test_new_keyboard_gameplay_bindings_and_legacy_keys_removed() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	# 1. Nuevos bindings ergonómicos (Option A)
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.set_simulated_key(KEY_J, true)
	adapter.set_simulated_key(KEY_F, true)
	adapter.set_simulated_key(KEY_SHIFT, true)
	adapter.set_simulated_key(KEY_Q, true)
	adapter.set_simulated_key(KEY_E, true)
	adapter.set_simulated_key(KEY_C, true)
	adapter.poll_frame()

	assert_true(adapter.is_button_b_just_pressed(), "Espacio debe disparar salto (B)")
	assert_true(adapter.is_button_a_just_pressed(), "J debe disparar ataque (A)")
	assert_true(adapter.is_button_x_just_pressed(), "F debe disparar levantar/lanzar (X)")
	assert_true(adapter.is_button_y_held(), "Shift debe mantener Target Ring (Y)")
	assert_true(adapter.is_button_l_just_pressed(), "Q debe disparar L")
	assert_true(adapter.is_button_r_just_pressed(), "E debe disparar R")
	assert_true(adapter.is_switch_party_just_pressed(), "C debe disparar switch_party")

	# 2. Teclas legacy eliminadas no deben disparar acciones ni Tab disparar L
	adapter.clear_simulated_inputs()
	adapter.poll_frame()

	adapter.set_simulated_key(KEY_K, true)
	adapter.set_simulated_key(KEY_I, true)
	adapter.set_simulated_key(KEY_U, true)
	adapter.set_simulated_key(KEY_Y, true)
	adapter.set_simulated_key(KEY_N, true)
	adapter.set_simulated_key(KEY_TAB, true)
	adapter.poll_frame()

	assert_false(adapter.is_button_a_held(), "K legacy no debe activar A")
	assert_false(adapter.is_button_x_held(), "I legacy no debe activar X")
	assert_false(adapter.is_button_y_held(), "U/Y legacy no deben activar Y")
	assert_false(adapter.is_switch_party_just_pressed(), "N legacy no debe activar switch_party")
	assert_false(adapter.is_button_l_held(), "Tab no debe activar L (libre para telemetría)")


func test_gamepad_1_to_1_nds_preserved_intact() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	adapter.set_simulated_button(JOY_BUTTON_A, true)
	adapter.set_simulated_button(JOY_BUTTON_B, true)
	adapter.set_simulated_button(JOY_BUTTON_Y, true)
	adapter.set_simulated_button(JOY_BUTTON_X, true)
	adapter.set_simulated_button(JOY_BUTTON_LEFT_SHOULDER, true)
	adapter.set_simulated_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	adapter.set_simulated_button(JOY_BUTTON_RIGHT_STICK, true)
	adapter.poll_frame()

	assert_true(adapter.is_button_b_just_pressed(), "Gamepad Sur (A) debe seguir saltando (B)")
	assert_true(adapter.is_button_a_just_pressed(), "Gamepad Este (B) debe seguir atacando (A)")
	assert_true(adapter.is_button_x_just_pressed(), "Gamepad Norte (Y) debe seguir levantando (X)")
	assert_true(adapter.is_button_y_held(), "Gamepad Oeste (X) debe seguir canalizando (Y)")
	assert_true(adapter.is_button_l_held(), "LB debe seguir activando L")
	assert_true(adapter.is_button_r_held(), "RB debe seguir activando R")
	assert_true(adapter.is_switch_party_just_pressed(), "R3 debe seguir cambiando party")


func test_ui_confirm_with_space_latches_jump_on_resume() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	adapter.acquire_input_block(&"dialogue")
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.poll_frame()

	# Al cerrar diálogo con Espacio aún pulsado, B (salto) queda latcheado
	adapter.release_input_block(&"dialogue")
	assert_true(adapter.is_action_latched(&"b"), "Espacio debe quedar latcheado al reanudar")
	adapter.poll_frame()
	assert_false(adapter.is_button_b_just_pressed(), "No debe saltar accidentalmente al cerrar diálogo con Espacio")

	adapter.set_simulated_key(KEY_SPACE, false)
	adapter.poll_frame()
	assert_false(adapter.is_action_latched(&"b"), "Debe liberar latch al soltar Espacio")


func test_dynamic_interaction_prompts_switch_by_active_device() -> void:
	var dev: InputDeviceCore = InputDeviceCore.get_shared()
	dev.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)

	assert_eq(dev.get_prompt("camera_preset"), "[Z/X]")
	assert_eq(dev.get_prompt("magic"), "Shift")
	assert_eq(dev.format_action_prompt("interact", "Hablar"), "[Clic Izq / J] Hablar")
	assert_eq(dev.format_action_prompt("lift", "Levantar"), "[F / Clic Der] Levantar")
	assert_true(dev.format_forest_shortcuts(false).contains("[Z/X]"), "Atajos de bosque deben mostrar [Z/X]")

	# Cambiar a Gamepad
	dev.set_active_device(InputDeviceCore.DEVICE_GAMEPAD)
	assert_eq(dev.format_action_prompt("interact", "Hablar"), "(B) Hablar")
	assert_eq(dev.format_action_prompt("lift", "Levantar"), "(Y) Levantar")
	assert_true(dev.format_ui_footer(true, "Forjar", "Cerrar").contains("[LB/RB]"), "Footer UI Gamepad debe mostrar [LB/RB]")

	# Verificar NPC interactable refleja el dispositivo activo
	var npc := GodotNpcInteractable.new()
	npc.npc_name = "Cubito"
	var lbl: Label3D = npc.get_npc_label()
	npc._is_player_near = true
	npc._refresh_label()
	assert_true(lbl.text.contains("(B) Hablar"), "NPC en modo Gamepad debe mostrar (B) Hablar: %s" % lbl.text)

	dev.set_active_device(InputDeviceCore.DEVICE_KEYBOARD)
	npc._refresh_label()
	assert_true(lbl.text.contains("[Clic Izq / J] Hablar"), "NPC en modo Teclado debe mostrar [Clic Izq / J] Hablar: %s" % lbl.text)
	npc.free()
