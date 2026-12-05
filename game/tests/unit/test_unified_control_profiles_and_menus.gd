extends GutTestLite
## Suite de pruebas unitarias para Unificación de Perfiles de Control y Menús (Spec 73).
## Valida:
## 1. Desacoplamiento de KEY_Z (cámara vs ataque) y KEY_C (cámara vs lift).
## 2. Activación de Lift & Carry con KEY_F.
## 3. Soporte de opciones deshabilitadas en GodotClassicConfigMenuAdapter.
## 4. Integración del Menú START en HubLevel y HubTownPrototype.
## 5. Estandarización de la etiqueta 'Volver al Hub' en niveles secundarios.


func test_input_adapter_key_mappings_no_collision() -> void:
	var adapter := GodotPlayerInputAdapter.new()

	# 1. Probar que KEY_Z activa cámara anterior y NO activa ataque
	adapter.set_simulated_key(KEY_Z, true)
	adapter.poll_frame()
	assert_true(adapter.is_camera_preset_prev_just_pressed(), "KEY_Z debe activar cámara anterior")
	assert_false(adapter.is_button_a_just_pressed(), "KEY_Z NO debe activar ataque (Button A)")
	assert_false(adapter.is_button_a_held(), "KEY_Z NO debe sostener ataque")

	adapter.clear_simulated_inputs()
	adapter.poll_frame()

	# 2. Probar que KEY_X activa cámara siguiente y KEY_C activa cambio de personaje (sin colisionar con lift)
	adapter.set_simulated_key(KEY_X, true)
	adapter.poll_frame()
	assert_true(adapter.is_camera_preset_next_just_pressed(), "KEY_X debe activar cámara siguiente")
	assert_false(adapter.is_button_x_just_pressed(), "KEY_X NO debe activar Lift & Carry (Button X)")
	assert_false(adapter.is_switch_party_just_pressed(), "KEY_X NO debe activar cambio de personaje")

	adapter.clear_simulated_inputs()
	adapter.poll_frame()

	adapter.set_simulated_key(KEY_N, true)
	adapter.poll_frame()
	assert_true(adapter.is_switch_party_just_pressed(), "KEY_N debe activar cambio de personaje")
	assert_false(adapter.is_camera_preset_next_just_pressed(), "KEY_N NO debe activar cámara siguiente")
	assert_false(adapter.is_button_x_just_pressed(), "KEY_N NO debe activar Lift & Carry (Button X)")

	adapter.clear_simulated_inputs()
	adapter.poll_frame()

	# 3. Probar que KEY_F activa Lift & Carry y NO altera presets de cámara
	adapter.set_simulated_key(KEY_F, true)
	adapter.poll_frame()
	assert_true(adapter.is_button_x_just_pressed(), "KEY_F debe activar Lift & Carry (Button X)")
	assert_false(adapter.is_camera_preset_next_just_pressed(), "KEY_F NO debe alterar cámara siguiente")
	assert_false(adapter.is_camera_preset_prev_just_pressed(), "KEY_F NO debe alterar cámara anterior")

	# 4. Probar que KEY_J sigue activando ataque
	adapter.clear_simulated_inputs()
	adapter.poll_frame()
	adapter.set_simulated_key(KEY_J, true)
	adapter.poll_frame()
	assert_true(adapter.is_button_a_just_pressed(), "KEY_J debe activar ataque (Button A)")


func test_config_menu_adapter_disabled_rows() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	var test_options: Array[Dictionary] = [
		{"title": "Pixelado", "value": "2x", "disabled": false},
		{"title": "Colorimetría", "value": "", "disabled": true},
		{"title": "Volver al Hub", "value": "[ Salir ]", "is_action": true, "disabled": false}
	]
	adapter.setup_options(test_options)

	assert_eq(adapter.get_row_count(), 3, "Debe contener 3 filas")
	assert_false(adapter.is_row_disabled(0), "Fila 0 debe estar activa")
	assert_true(adapter.is_row_disabled(1), "Fila 1 debe estar deshabilitada")
	assert_eq(adapter.get_row_value(1), "[No disponible]", "Valor por defecto en fila disabled debe ser [No disponible]")

	var state := {"adjusted": 0, "activated": 0}
	adapter.option_adjusted.connect(func(_idx: int, _dir: int) -> void: state["adjusted"] += 1)
	adapter.option_activated.connect(func(_idx: int) -> void: state["activated"] += 1)

	# Fila 1 (deshabilitada): ajustar o activar no debe emitir señal y retorna false
	adapter.set_cursor_index(1)
	var adj_res := adapter.adjust_current_option(1)
	assert_false(adj_res, "Ajustar fila disabled debe retornar false")
	assert_eq(state["adjusted"], 0, "No debe emitir señal option_adjusted en fila disabled")

	var act_res := adapter.activate_current_option()
	assert_false(act_res, "Activar fila disabled debe retornar false")
	assert_eq(state["activated"], 0, "No debe emitir señal option_activated en fila disabled")

	# Fila 0 (habilitada): ajustar debe retornar true y emitir señal
	adapter.set_cursor_index(0)
	var adj_ok := adapter.adjust_current_option(1)
	assert_true(adj_ok, "Ajustar fila activa debe retornar true")
	assert_eq(state["adjusted"], 1, "Debe emitir señal option_adjusted")

	adapter.free()


func test_hub_level_start_menu_integration() -> void:
	var hub := CentralHubLevel.new()
	hub._ready()

	assert_not_null(hub.get_start_menu_core(), "HubLevel debe poseer StartMenuCore")
	assert_not_null(hub.get_config_menu_adapter(), "HubLevel debe poseer GodotClassicConfigMenuAdapter")
	assert_false(hub.is_start_menu_open(), "El menú START debe iniciar cerrado")

	var player := hub.get_player()
	assert_not_null(player, "Debe existir jugador en HubLevel")
	assert_true(player.auto_physics_step, "Físicas del jugador deben estar activas")

	# Abrir menú
	hub.set_start_menu_open(true)
	assert_true(hub.is_start_menu_open(), "El menú START debe reportar abierto")
	assert_false(player.auto_physics_step, "Físicas del jugador deben detenerse en pausa")

	# Verificar opciones del menú
	var adapter := hub.get_config_menu_adapter()
	assert_not_null(adapter, "Debe existir adapter")
	assert_eq(adapter.get_row_label(0), "Escala de Pixelado", "Fila 0 es pixelado")
	assert_true(adapter.is_row_disabled(1), "Colorimetría debe estar disabled en Hub")
	assert_true(adapter.is_row_disabled(2), "Viento debe estar disabled en Hub")
	assert_eq(adapter.get_row_label(11), "Salir al Selector", "Fila 11 en Hub debe ser Salir al Selector")

	# Cerrar menú
	hub.set_start_menu_open(false)
	assert_false(hub.is_start_menu_open(), "El menú START debe reportar cerrado")
	assert_true(player.auto_physics_step, "Físicas del jugador deben reanudarse")

	hub.clean_up()
	hub.free()


func test_hub_town_prototype_start_menu_integration() -> void:
	var packed := load("res://levels/hub_town_prototype/hub_town_prototype.tscn") as PackedScene
	assert_not_null(packed)
	var proto := packed.instantiate() as HubTownPrototype
	proto._ready()

	assert_not_null(proto.get_start_menu_core(), "HubTownPrototype debe poseer StartMenuCore")
	assert_not_null(proto.get_config_menu_adapter(), "HubTownPrototype debe poseer GodotClassicConfigMenuAdapter")
	assert_false(proto.is_start_menu_open(), "El menú START debe iniciar cerrado")

	# Abrir menú
	proto.set_start_menu_open(true)
	assert_true(proto.is_start_menu_open(), "El menú START debe reportar abierto")

	var adapter := proto.get_config_menu_adapter()
	assert_not_null(adapter, "Debe existir adapter")
	assert_true(adapter.get_row_count() > 0, "El adapter debe tener filas configuradas")
	assert_eq(adapter.get_row_label(adapter.get_row_count() - 1), "Volver al Hub", "Última fila en Prototype debe ser Volver al Hub")

	proto.free()


func test_levels_return_to_hub_label_consistency() -> void:
	# 1. TutorialLevel
	var tut_packed := load("res://levels/tutorial/tutorial_level.tscn") as PackedScene
	assert_not_null(tut_packed)
	var tutorial := tut_packed.instantiate() as TutorialLevel
	tutorial._ready()
	tutorial._refresh_rof_hud()
	var tut_menu := tutorial.get_start_menu_core()
	assert_not_null(tut_menu, "Tutorial debe tener StartMenuCore")
	tut_menu.set_open(true)
	tutorial._refresh_start_menu_ui()
	var tut_adapter: GodotClassicConfigMenuAdapter = tutorial.find_child("ClassicConfigMenuAdapter", true, false) as GodotClassicConfigMenuAdapter
	assert_not_null(tut_adapter, "Tutorial debe tener ClassicConfigMenuAdapter")
	assert_eq(tut_adapter.get_row_label(10), "Volver al Hub", "Tutorial Level debe tener 'Volver al Hub' en fila 10")
	assert_true(tut_adapter.is_row_disabled(1), "Colorimetría debe estar disabled en Tutorial")
	assert_true(tut_adapter.is_row_disabled(2), "Viento debe estar disabled en Tutorial")
	tutorial.free()

	# 2. ForestLevel
	var for_packed := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(for_packed)
	var forest := for_packed.instantiate() as ForestLevel
	forest._ready()
	forest.set_start_menu_open(true)
	var forest_adapter := forest.get_start_menu_panel() as GodotClassicConfigMenuAdapter
	assert_not_null(forest_adapter, "Forest debe tener ClassicConfigMenuAdapter")
	assert_eq(forest_adapter.get_row_label(11), "Volver al Hub", "Forest Level debe tener 'Volver al Hub' en fila 11")
	forest.free()
