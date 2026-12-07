extends GutTestLite

## Suite de pruebas unitarias para Spec 184 + Spec 185:
## Ergonomía PC (E = Interacción/Objetos/NPCs, Clic Der = Magia, Shift = Ring Lock, Q/Rueda = Ciclar)
## + Prompts dinámicos por dispositivo + Bloqueo Debug en Modo Demo (itch.io).


func test_new_keyboard_gameplay_bindings_and_legacy_keys_removed() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	# 1. Nuevos bindings ergonómicos (Spec 185)
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.set_simulated_key(KEY_J, true)
	adapter.set_simulated_key(KEY_E, true)
	adapter.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)
	adapter.set_simulated_key(KEY_SHIFT, true)
	adapter.set_simulated_key(KEY_Q, true)
	adapter.set_simulated_key(KEY_C, true)
	adapter.poll_frame()

	assert_true(adapter.is_button_b_just_pressed(), "Espacio debe disparar salto (B)")
	assert_true(adapter.is_button_a_just_pressed(), "J debe disparar ataque (A)")
	assert_true(adapter.is_button_x_just_pressed(), "E debe disparar interacción/levantar (X)")
	assert_true(adapter.is_button_y_held(), "Clic Derecho debe mantener Target Ring (Y)")
	assert_true(adapter.is_button_l_just_pressed(), "Shift debe disparar Ring Lock (L)")
	assert_true(adapter.is_button_r_just_pressed(), "Q debe ciclar magia (R)")
	assert_true(adapter.is_switch_party_just_pressed(), "C debe disparar switch_party")

	# 2. Rueda del ratón (Scroll Up / Scroll Down) cicla magia (R)
	adapter.clear_simulated_inputs()
	adapter.poll_frame()
	var wheel_up := InputEventMouseButton.new()
	wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_up.pressed = true
	assert_true(adapter.notify_mouse_wheel_event(wheel_up), "Debe aceptar Scroll Up")
	adapter.poll_frame()
	assert_true(adapter.is_button_r_just_pressed(), "Scroll Up debe disparar R just_pressed")

	var wheel_down := InputEventMouseButton.new()
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_down.pressed = true
	assert_true(adapter.notify_mouse_wheel_event(wheel_down), "Debe aceptar Scroll Down")
	adapter.poll_frame()
	assert_true(adapter.is_button_r_just_pressed(), "Scroll Down debe disparar R just_pressed")

	# 3. Teclas legacy eliminadas no deben disparar acciones ni Tab disparar L
	adapter.clear_simulated_inputs()
	adapter.poll_frame()

	adapter.set_simulated_key(KEY_K, true)
	adapter.set_simulated_key(KEY_F, true)
	adapter.set_simulated_key(KEY_I, true)
	adapter.set_simulated_key(KEY_U, true)
	adapter.set_simulated_key(KEY_Y, true)
	adapter.set_simulated_key(KEY_N, true)
	adapter.set_simulated_key(KEY_TAB, true)
	adapter.poll_frame()

	assert_false(adapter.is_button_a_held(), "K legacy no debe activar A")
	assert_false(adapter.is_button_x_held(), "F/I legacy no debe activar X")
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
	assert_eq(dev.get_prompt("magic"), "Clic Der")
	assert_eq(dev.get_prompt("ring_lock"), "[Shift]")
	assert_eq(dev.get_prompt("cycle_magic"), "Q / Rueda")
	assert_eq(dev.format_action_prompt("interact", "Hablar"), "[E] Hablar")
	assert_eq(dev.format_action_prompt("lift", "Levantar"), "[E] Levantar")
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
	assert_true(lbl.text.contains("[E] Hablar"), "NPC en modo Teclado debe mostrar [E] Hablar: %s" % lbl.text)
	npc.free()


func test_demo_mode_disables_all_debug_shortcuts_and_overlays() -> void:
	PlayerSessionCore.set_demo_mode_override(1)
	assert_true(PlayerSessionCore.is_demo_mode(), "Override 1 debe activar Modo Demo")

	var world := Node3D.new()
	var hud := CanvasLayer.new()
	world.add_child(hud)
	var player := GodotPlayerController.new()
	world.add_child(player)
	player._ready()
	var cam := GodotFollowCameraAdapter.new()
	world.add_child(cam)
	var bootstrap := GodotLevelGameplayBootstrap.new()
	world.add_child(bootstrap)
	bootstrap.setup(world, player, cam, null, InventoryCore.new(), hud, {
		"allow_party": false,
		"has_colorimetry": true,
	})

	# Atajos debug deben ser ignorados en Modo Demo
	var key_tab := InputEventKey.new()
	key_tab.keycode = KEY_TAB
	key_tab.pressed = true
	assert_false(bootstrap.handle_unhandled_input(key_tab), "TAB debug debe estar bloqueado en Modo Demo")
	assert_false(bootstrap.is_debug_mode_enabled(), "Debug mode no debe activarse en Modo Demo")

	var key_f1 := InputEventKey.new()
	key_f1.keycode = KEY_F1
	key_f1.pressed = true
	assert_false(bootstrap.handle_unhandled_input(key_f1), "F1 BootSelector debe estar bloqueado en Modo Demo")

	var key_3 := InputEventKey.new()
	key_3.keycode = KEY_3
	key_3.pressed = true
	assert_false(bootstrap.handle_unhandled_input(key_3), "Teclas pixel 1-6 deben estar bloqueadas en Modo Demo")

	var key_g := InputEventKey.new()
	key_g.keycode = KEY_G
	key_g.pressed = true
	assert_false(bootstrap.handle_unhandled_input(key_g), "Tecla G colorimetría debe estar bloqueada en Modo Demo")

	# Pausa con ESC sigue funcionando
	var key_esc := InputEventKey.new()
	key_esc.keycode = KEY_ESCAPE
	key_esc.pressed = true
	assert_true(bootstrap.handle_unhandled_input(key_esc), "ESC debe seguir abriendo pausa en Modo Demo")

	PlayerSessionCore.set_demo_mode_override(-1)
	world.free()
