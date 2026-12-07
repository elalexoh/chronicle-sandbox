extends GutTestLite

## Suite de pruebas unitarias para Spec 145:
## Bloqueo de controles en menús/diálogos, reset de estado en curso e Input Latch al reanudar.


func test_input_adapter_blocks_all_inputs_and_supports_nested_tokens() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	adapter.set_simulated_key(KEY_W, true)
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.set_simulated_key(KEY_J, true)
	adapter.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)

	adapter.acquire_input_block(&"dialogue")
	adapter.acquire_input_block(&"shop_blacksmith")
	adapter.poll_frame()

	assert_true(adapter.is_input_blocked(), "Debe estar bloqueado con 2 tokens")
	assert_eq(adapter.get_dpad_vector(), Vector2.ZERO, "D-Pad debe ser ZERO mientras está bloqueado")
	assert_false(adapter.is_button_b_just_pressed(), "B just_pressed debe ser false bloqueado")
	assert_false(adapter.is_button_a_just_pressed(), "A just_pressed debe ser false bloqueado")
	assert_false(adapter.is_button_a_held(), "A held debe ser false bloqueado")
	assert_false(adapter.is_button_y_held(), "Y held debe ser false bloqueado")

	# Liberar solo uno de los tokens mantiene el bloqueo
	adapter.release_input_block(&"shop_blacksmith")
	adapter.poll_frame()
	assert_true(adapter.is_input_blocked(), "Debe seguir bloqueado hasta liberar el último token")
	assert_eq(adapter.get_dpad_vector(), Vector2.ZERO, "D-Pad sigue bloqueado con token restante")

	# Liberar el último token desbloquea el adaptador
	adapter.release_input_block(&"dialogue")
	assert_false(adapter.is_input_blocked(), "Debe desbloquearse al liberar todos los tokens")


func test_resume_input_latch_blocks_held_actions_until_released_but_allows_movement() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)

	adapter.acquire_input_block(&"pause_menu")
	# El jugador mantiene B (Espacio), A (J), X (E), Y (Clic Der) y dirección W al cerrar menú
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.set_simulated_key(KEY_J, true)
	adapter.set_simulated_key(KEY_E, true)
	adapter.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)
	adapter.set_simulated_key(KEY_W, true)
	adapter.poll_frame()

	# Reanudar
	adapter.release_input_block(&"pause_menu")
	assert_true(adapter.is_action_latched(&"b"), "B debe quedar latcheado al reanudar si seguía pulsado")
	assert_true(adapter.is_action_latched(&"a"), "A debe quedar latcheado al reanudar si seguía pulsado")
	assert_true(adapter.is_action_latched(&"x"), "X debe quedar latcheado al reanudar si seguía pulsado")
	assert_true(adapter.is_action_latched(&"y"), "Y debe quedar latcheado al reanudar si seguía pulsado")

	# Frame 1 tras reanudar (todo sigue pulsado): acciones bloqueadas, movimiento inmediato
	adapter.poll_frame()
	assert_false(adapter.is_button_b_just_pressed(), "B no debe disparar salto accidental tras reanudar")
	assert_false(adapter.is_button_a_just_pressed(), "A no debe disparar ataque accidental tras reanudar")
	assert_false(adapter.is_button_a_held(), "A held debe seguir false mientras esté latcheado")
	assert_false(adapter.is_button_x_just_pressed(), "X no debe disparar lift accidental tras reanudar")
	assert_false(adapter.is_button_x_held(), "X held debe seguir false mientras esté latcheado")
	assert_false(adapter.is_button_y_held(), "Y held debe seguir false mientras esté latcheado")
	assert_eq(adapter.get_dpad_vector(), Vector2(0.0, -1.0), "Movimiento D-Pad debe reanudarse de inmediato")

	# Soltar físicamente B y A durante 1 frame libera su latch
	adapter.set_simulated_key(KEY_SPACE, false)
	adapter.set_simulated_key(KEY_J, false)
	adapter.poll_frame()
	assert_false(adapter.is_action_latched(&"b"), "B debe liberar el latch al soltarse")
	assert_false(adapter.is_action_latched(&"a"), "A debe liberar el latch al soltarse")
	assert_true(adapter.is_action_latched(&"y"), "Y sigue latcheado mientras Shift siga pulsado")

	# Volver a pulsar B y A en el siguiente frame sí dispara just_pressed
	adapter.set_simulated_key(KEY_SPACE, true)
	adapter.set_simulated_key(KEY_J, true)
	adapter.poll_frame()
	assert_true(adapter.is_button_b_just_pressed(), "B debe responder normalmente tras soltar y volver a pulsar")
	assert_true(adapter.is_button_a_just_pressed(), "A debe responder normalmente tras soltar y volver a pulsar")


func test_magic_caster_cancel_channeling_aborts_without_casting() -> void:
	var adapter := GodotPlayerInputAdapter.new()
	adapter.set_ignore_hardware_inputs(true)
	var feedback := FakeMagicFeedback.new()
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), adapter, feedback)
	var inv := InventoryCore.new()
	inv.ensure_minimum_magicite_for_testing(5, true)

	# Iniciar canalización con [Y] (Clic Derecho en ratón)
	adapter.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)
	adapter.poll_frame()
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)
	assert_true(caster.is_channeling(), "Debe estar canalizando con Clic Derecho pulsado")

	# Cancelar canalización al abrir UI
	caster.cancel_channeling()
	assert_false(caster.is_channeling(), "cancel_channeling debe detener la canalización")
	assert_false(caster.has_active_ring(), "cancel_channeling debe desactivar el anillo activo")
	assert_eq(feedback.spell_cast_events.size(), 0, "No debe lanzar ningún hechizo al cancelar")


func test_player_controller_cancels_active_actions_on_ui_pause() -> void:
	var player := GodotPlayerController.new()
	player._ready()
	player.velocity = Vector3(3.5, 0.0, -2.0)

	var adapter: GodotPlayerInputAdapter = player.get_input_adapter()
	adapter.set_ignore_hardware_inputs(true)
	var feedback := FakeMagicFeedback.new()
	var caster := MagicCasterCore.new(MagicSpellConfig.new(), adapter, feedback)
	var inv := InventoryCore.new()
	inv.ensure_minimum_magicite_for_testing(5, true)
	player.set_magic_caster(caster)

	adapter.set_simulated_mouse_button(MOUSE_BUTTON_RIGHT, true)
	adapter.poll_frame()
	caster.step_magic(Vector3.ZERO, 0.0, true, false, inv, [], 1.0 / 60.0)
	assert_true(caster.is_channeling())

	player.cancel_active_actions_for_ui_pause()
	assert_eq(player.velocity, Vector3.ZERO, "La velocidad debe ponerse a cero al pausar")
	assert_false(caster.is_channeling(), "La canalización mágica debe cancelarse al pausar")

	player.free()


func test_bootstrap_composite_ui_blocking_and_camera_shortcuts() -> void:
	var root := Node3D.new()
	var player := GodotPlayerController.new()
	root.add_child(player)
	player._ready()
	player.enable_auto_physics_step(true)

	var cam_adapter := GodotFollowCameraAdapter.new()
	root.add_child(cam_adapter)

	var hud := CanvasLayer.new()
	root.add_child(hud)

	var bootstrap := GodotLevelGameplayBootstrap.new()
	root.add_child(bootstrap)
	bootstrap.setup(root, player, cam_adapter, null, InventoryCore.new(), hud, {
		"allow_party": false,
		"allow_magic": true,
		"allow_camera_shortcuts": true,
	})

	var dlg_core := DialogueCore.new()
	var dlg_ui := GodotDialogueFloatingUI.new()
	dlg_ui.setup(dlg_core)
	hud.add_child(dlg_ui)
	bootstrap.register_dialogue_ui(dlg_ui)

	var shop_core := ShopCore.new(InventoryCore.new())
	var bs_core := BlacksmithCore.new(InventoryCore.new(), PlayerSessionCore.get_party_roster())
	var shop_ui := GodotShopBlacksmithUI.new()
	shop_ui.setup(shop_core, bs_core)
	root.add_child(shop_ui)
	bootstrap.register_shop_ui(shop_ui)

	# Simular apertura de diálogo + tienda
	bootstrap.acquire_ui_block(&"dialogue")
	assert_true(bootstrap.is_ui_blocked(), "Bootstrap debe reportar bloqueo activo")
	assert_false(player.auto_physics_step, "Físicas del jugador deben pausarse")
	assert_true(player.get_input_adapter().is_input_blocked(), "InputAdapter debe bloquearse")

	# Atajo de cámara KEY_X debe ser ignorado mientras hay UI modal abierta
	var cam_ev := InputEventKey.new()
	cam_ev.keycode = KEY_X
	cam_ev.pressed = true
	assert_false(bootstrap.handle_unhandled_input(cam_ev), "Atajo de cámara no debe dispararse en diálogo")

	shop_ui.open_shop()
	assert_true(bootstrap.is_ui_blocked())
	bootstrap.release_ui_block(&"dialogue")
	assert_true(bootstrap.is_ui_blocked(), "Debe seguir bloqueado mientras la tienda siga abierta")

	shop_ui.close()
	assert_false(bootstrap.is_ui_blocked(), "Debe reanudar cuando todas las UIs se cierran")
	assert_true(player.auto_physics_step, "Físicas del jugador deben reanudarse")
	assert_false(player.get_input_adapter().is_input_blocked(), "InputAdapter debe desbloquearse")

	root.free()
