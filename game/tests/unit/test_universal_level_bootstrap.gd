extends "res://tests/test_case.gd"
## Suite de pruebas unitarias para Spec 122: GodotLevelGameplayBootstrap, GodotPauseMenuHost,
## setters públicos de StartMenuCore, SSOT de PlayerSessionCore y BootSelector.


func test_start_menu_core_public_setters_and_session_sync() -> void:
	PlayerSessionCore.reset_to_defaults()
	var menu := StartMenuCore.new()
	menu.set_free_360_movement(true)
	menu.set_camera_relative_axes(false)
	menu.set_smooth_character_turn(false)
	menu.set_stepped_15fps(false)
	menu.set_show_debug_hitbox(true)
	menu.set_show_debug_telemetry(true)

	assert_true(menu.is_free_360_movement_enabled())
	assert_false(menu.is_camera_relative_axes_enabled())
	assert_false(menu.is_smooth_character_turn_enabled())
	assert_false(menu.is_stepped_15fps_enabled())
	assert_true(menu.is_showing_debug_hitbox())
	assert_true(menu.is_showing_debug_telemetry())

	PlayerSessionCore.sync_from_start_menu(menu)
	var menu2 := StartMenuCore.new()
	PlayerSessionCore.apply_to_start_menu(menu2)
	assert_true(menu2.is_free_360_movement_enabled())
	assert_false(menu2.is_camera_relative_axes_enabled())
	assert_false(menu2.is_smooth_character_turn_enabled())
	assert_false(menu2.is_stepped_15fps_enabled())
	assert_true(menu2.is_showing_debug_hitbox())
	assert_true(menu2.is_showing_debug_telemetry())
	PlayerSessionCore.reset_to_defaults()


func test_pause_menu_host_uniform_size_and_real_pixel_scale() -> void:
	PlayerSessionCore.reset_to_defaults()
	var hud := CanvasLayer.new()
	var svc := SubViewportContainer.new()
	var host := GodotPauseMenuHost.new()
	var menu := StartMenuCore.new()

	host.setup(hud, menu, null, null, {
		"subviewport_container": svc,
		"show_pixel_scale": true,
	})

	var panel := host.get_start_menu_panel()
	assert_not_null(panel, "Debe construir StartMenuPanel")
	assert_eq(panel.custom_minimum_size, Vector2(680.0, 420.0), "Tamaño uniforme 680x420")

	host.apply_pixel_scale(3)
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 3, "Debe actualizar PlayerSessionCore")
	assert_eq(svc.stretch_shrink, 3, "Debe aplicar stretch_shrink real al SubViewportContainer")

	host.free()
	svc.free()
	hud.free()
	PlayerSessionCore.reset_to_defaults()


func test_level_bootstrap_rebinds_magic_on_leader_switch() -> void:
	PlayerSessionCore.reset_to_defaults()
	PlayerSessionCore.set_ally_enabled(true)
	var world := Node3D.new()
	var hud := CanvasLayer.new()
	var player := GodotPlayerController.new()
	world.add_child(player)
	var cam := GodotFollowCameraAdapter.new()
	var inv := InventoryCore.new()
	var bootstrap := GodotLevelGameplayBootstrap.new()
	world.add_child(bootstrap)

	bootstrap.setup(world, player, cam, null, inv, hud, {
		"allow_party": true,
		"spawn_ally_in_scene": true,
		"allow_magic": true,
		"magic_world_node": world,
	})

	var party := bootstrap.get_party_orchestrator()
	var magic := bootstrap.get_magic_orchestrator()
	assert_not_null(party, "Debe crear GodotPartyOrchestrator")
	assert_not_null(magic, "Debe crear GodotMagicSystemOrchestrator")

	var switched: bool = party.switch_leader()
	assert_true(switched, "Debe alternar líder")
	var new_leader := party.get_active_leader_node()
	assert_eq(new_leader.get_magic_caster(), magic.get_magic_caster_core(), "Bootstrap debe re-vincular magia al nuevo líder")

	world.free()
	hud.free()
	cam.free()
	PlayerSessionCore.reset_to_defaults()


func test_boot_selector_routes_tutorial_to_canonical_level_and_nav_covers_all() -> void:
	var selector := BootSelector.new()
	selector._ready()
	assert_eq(selector._nav_buttons.size(), 10, "Debe incluir los 10 botones principales en _nav_buttons")
	assert_eq(BootSelector.PATH_TUTORIAL_SCENE, PlayerSessionCore.SCENE_TUTORIAL_DUNGEON, "Tutorial debe apuntar a tutorial_level.tscn")
	selector.free()


func test_level_bootstrap_handles_camera_shortcuts_and_pause_p() -> void:
	PlayerSessionCore.reset_to_defaults()
	var world := Node3D.new()
	var hud := CanvasLayer.new()
	var player := GodotPlayerController.new()
	world.add_child(player)
	var cam := GodotFollowCameraAdapter.new()
	var bootstrap := GodotLevelGameplayBootstrap.new()
	world.add_child(bootstrap)
	bootstrap.setup(world, player, cam, null, InventoryCore.new(), hud, {"allow_party": false})

	var key_x := InputEventKey.new()
	key_x.keycode = KEY_X
	key_x.pressed = true
	assert_true(bootstrap.handle_unhandled_input(key_x), "KEY_X debe ciclar cámara en Bootstrap")
	assert_eq(int(bootstrap.get_start_menu_core().get_camera_preset()), int(FollowCameraConfig.Preset.PANORAMIC), "Debe avanzar a PANORAMIC")

	var yaw_before: float = cam.get_camera_core().get_yaw_deg()
	bootstrap.step_camera_orbit_input(1.0, 0.0, 0.1)
	cam.get_camera_core().step_camera(Vector3.ZERO, Vector3.ZERO, 0.1)
	assert_ne(cam.get_camera_core().get_yaw_deg(), yaw_before, "Flechas deben orbitar yaw de cámara suavemente")

	var input_adapter: GodotPlayerInputAdapter = player.get_input_adapter()
	if input_adapter != null:
		input_adapter.set_ignore_hardware_inputs(true)
		input_adapter.set_simulated_key(KEY_RIGHT, true)
		input_adapter.poll_frame()
		assert_eq(input_adapter.get_dpad_vector(), Vector2.ZERO, "Las flechas no deben mover al personaje")
		input_adapter.clear_simulated_inputs()

	var key_3 := InputEventKey.new()
	key_3.keycode = KEY_3
	key_3.pressed = true
	assert_true(bootstrap.handle_unhandled_input(key_3), "KEY_3 debe cambiar escala de pixelado en Bootstrap")
	assert_eq(PlayerSessionCore.get_active_pixel_scale(), 3, "KEY_3 debe activar pixelado 3x")

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	col.shape = box
	body.add_child(col)
	world.add_child(body)

	var key_tab := InputEventKey.new()
	key_tab.keycode = KEY_TAB
	key_tab.pressed = true
	assert_false(bootstrap.is_debug_mode_enabled(), "Modo debug debe iniciar desactivado por defecto")
	assert_null(col.get_node_or_null("_DebugColMesh"), "No debe crear mallas debug de colisión hasta activar debug")
	assert_true(bootstrap.handle_unhandled_input(key_tab), "KEY_TAB debe alternar modo debug")
	assert_true(bootstrap.is_debug_mode_enabled(), "Modo debug debe activarse con KEY_TAB")
	var dbg_col_mesh := col.get_node_or_null("_DebugColMesh") as MeshInstance3D
	assert_not_null(dbg_col_mesh, "Debe generar _DebugColMesh al activar modo debug in-game")
	assert_true(dbg_col_mesh.visible, "_DebugColMesh debe quedar visible al activar debug")
	var badge := hud.get_node_or_null("DebugModeBadge") as Label
	assert_not_null(badge, "Debe crear DebugModeBadge en HUD")
	assert_true(badge.visible, "DebugModeBadge debe ser visible al activar debug")

	var joy_select := InputEventJoypadButton.new()
	joy_select.button_index = JOY_BUTTON_BACK
	joy_select.pressed = true
	assert_true(bootstrap.handle_unhandled_input(joy_select), "JOY_BUTTON_BACK (Select) debe alternar modo debug")
	assert_false(bootstrap.is_debug_mode_enabled(), "Modo debug debe desactivarse con Select")
	assert_false(badge.visible, "DebugModeBadge debe ocultarse al desactivar debug")

	var key_p := InputEventKey.new()
	key_p.keycode = KEY_P
	key_p.pressed = true
	assert_true(bootstrap.handle_unhandled_input(key_p), "KEY_P debe abrir el menú de pausa")
	assert_true(bootstrap.is_pause_menu_open(), "El menú debe quedar abierto")

	world.free()
	hud.free()
	cam.free()
	PlayerSessionCore.reset_to_defaults()
