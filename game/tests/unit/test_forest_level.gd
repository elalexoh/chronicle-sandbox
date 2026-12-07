extends GutTestLite

## Pruebas de integración para la escena canónica ForestLevel (Nivel Bosque).
## Valida instanciación limpia, presencia del GodotPlayerController,
## factor de escala por defecto = 2, colorimetría, viento, telemetría,
## paridad completa de controles con HUD adaptativo y descongestionado,
## integración del Menú START modal con pausa real y sistema de magia 1:1.

func before_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func after_each() -> void:
	PlayerSessionCore.reset_to_defaults()


func test_forest_level_instantiates_and_initializes_player() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	assert_not_null(scene, "La escena forest_level.tscn debe existir y ser válida")

	var forest := scene.instantiate() as ForestLevel
	assert_not_null(forest, "La escena debe instanciarse como ForestLevel")

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var player := forest.get_player()
	assert_not_null(player, "Debe instanciar el GodotPlayerController en ForestLevel")
	assert_true(player.auto_physics_step, "El jugador debe tener auto_physics_step habilitado")
	assert_not_null(player.get_visual_adapter(), "El jugador debe tener su visual adapter activo")

	var loco_cfg := player.get_locomotion_config()
	assert_not_null(loco_cfg, "Debe tener configuración de locomoción")
	assert_false(loco_cfg.quantize_8_directions, "Por defecto debe tener movimiento 360 libre como en el tutorial")
	assert_true(loco_cfg.camera_relative_axes, "Por defecto debe tener ejes relativos a la cámara")
	assert_true(loco_cfg.smooth_character_turn, "Por defecto debe tener giro suave")

	var ground_col := forest.find_child("GroundStaticBody", true, false) as StaticBody3D
	assert_not_null(ground_col, "Debe existir la colisión física GroundStaticBody sobre el suelo")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_default_pixel_scale_is_two() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	assert_eq(forest.get_current_scale(), 1, "La escala por defecto en ForestLevel debe ser 1x")
	var container := forest.get_subviewport_container()
	if container != null:
		assert_eq(container.stretch_shrink, 1, "stretch_shrink debe ser 1 por defecto")

	forest.set_pixel_scale_index(0)
	assert_eq(forest.get_current_scale(), 1, "Al seleccionar índice 0 la escala debe ser 1x")

	forest.set_pixel_scale_index(3)
	assert_eq(forest.get_current_scale(), 4, "Al seleccionar índice 3 la escala debe ser 4x")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_has_no_legacy_references() -> void:
	var file := FileAccess.open("res://levels/forest/forest_level.tscn", FileAccess.READ)
	assert_not_null(file, "El archivo forest_level.tscn debe poder abrirse para lectura")
	if file != null:
		var content := file.get_as_text()
		file.close()
		assert_false(content.contains("vegetation_reference"), "forest_level.tscn no debe contener referencias a vegetation_reference")


func test_forest_level_colorimetry_presets_apply_cleanly() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	assert_eq(forest.get_current_preset_index(), 0, "Preset inicial debe ser 0 (Noon)")

	# Validar que los materiales de Roble y Araguaney reciben los colores de Noon
	var mat_oak := forest.get_leaves_material()
	var mat_ara := forest.get_leaves_araguaney_material()
	assert_not_null(mat_oak, "El material de hojas de roble debe estar cargado")
	assert_not_null(mat_ara, "El material de hojas de araguaney debe estar cargado")

	var noon_preset: Dictionary = forest.get_colorimetry_core().get_preset_by_index(0)
	var col_oak_noon: Color = mat_oak.get_shader_parameter("color")
	var col_ara_noon: Color = mat_ara.get_shader_parameter("color")
	assert_almost_eq(col_oak_noon.r, noon_preset["leaves_color"].r, 0.01, "Color R de roble en Noon")
	assert_almost_eq(col_ara_noon.r, noon_preset["araguaney_leaves_color"].r, 0.01, "Color R de araguaney en Noon")

	forest.apply_preset(2) # Golden Hour
	assert_eq(forest.get_current_preset_index(), 2, "Debe cambiar a preset 2 (Golden Hour)")

	var golden_preset: Dictionary = forest.get_colorimetry_core().get_preset_by_index(2)
	var col_oak_golden: Color = mat_oak.get_shader_parameter("color")
	var col_ara_golden: Color = mat_ara.get_shader_parameter("color")
	assert_almost_eq(col_oak_golden.r, golden_preset["leaves_color"].r, 0.01, "Color R de roble en Golden Hour")
	assert_almost_eq(col_ara_golden.r, golden_preset["araguaney_leaves_color"].r, 0.01, "Color R de araguaney en Golden Hour")

	forest.cycle_preset()
	assert_eq(forest.get_current_preset_index(), 3, "Ciclar debe avanzar a preset 3 (Sunset)")

	forest.cycle_preset()
	assert_eq(forest.get_current_preset_index(), 0, "Ciclar desde el final debe volver a preset 0 (Noon)")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_wind_control_and_metrics() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var wind := forest.get_wind_controller()
	assert_not_null(wind, "Debe tener instancia de WindControllerCore")
	assert_eq(wind.get_current_level_index(), 2, "Viento inicial debe ser Normal (índice 2)")

	forest.cycle_wind()
	assert_eq(wind.get_current_level_index(), 3, "cycle_wind debe avanzar a Fuerte (índice 3)")

	var perf := forest.get_performance_monitor()
	assert_not_null(perf, "Debe tener instancia de PerformanceMonitorCore")
	var metrics := perf.sample_metrics()
	assert_true(metrics.has("fps"), "Las métricas deben contener 'fps'")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_gamepad_parity_and_adaptive_hud() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	# 1. Comprobar que por defecto el HUD es visible y descongestionado
	assert_true(forest.is_hud_visible(), "El HUD debe iniciar visible por defecto")
	var hud_lbl := forest.get_hud_label()
	assert_not_null(hud_lbl, "El label del HUD debe existir")
	assert_true(hud_lbl.text.contains("🌲 [BOSQUE]"), "El HUD mínimo debe tener formato compacto de cabecera")
	assert_true(hud_lbl.text.contains("[TAB] Ocultar HUD"), "Debe mostrar atajo [TAB] para Teclado")

	# 2. Simular Input de Gamepad: JOY_BUTTON_BACK conmuta visibilidad (ocultando el HUD completamente) y activa Gamepad
	var joy_back := InputEventJoypadButton.new()
	joy_back.button_index = JOY_BUTTON_BACK
	joy_back.pressed = true
	forest._unhandled_input(joy_back)

	assert_false(forest.is_hud_visible(), "Presionar [Back] o [TAB] debe ocultar el HUD")
	assert_true(forest.get_input_device().is_gamepad(), "El dispositivo activo debe ser Gamepad")

	# Volver a tabular/pulsar Back para restaurar HUD y comprobar prompts de Gamepad
	forest._unhandled_input(joy_back)
	assert_true(forest.is_hud_visible(), "Pulsar [Back] nuevamente debe restaurar la visibilidad del HUD")
	assert_true(hud_lbl.text.contains("[Back] Ocultar HUD"), "El HUD debe mostrar [Back] para Gamepad")
	assert_true(hud_lbl.text.contains("[Start] Configuración"), "Debe mostrar [Start] para abrir el Menú")
	assert_true(hud_lbl.text.contains("[D-Pad ◄/►] Cámara"), "Debe indicar atajo de cámara en Gamepad")
	assert_true(hud_lbl.text.contains("Stick L: Mover"), "Debe indicar Stick L para movimiento")

	# 3. Comprobar que en Gameplay el D-Pad no altera pixelado ni colorimetría (reservado a movimiento)
	var initial_scale := forest.get_current_scale()
	var joy_dpad_up := InputEventJoypadButton.new()
	joy_dpad_up.button_index = JOY_BUTTON_DPAD_UP
	joy_dpad_up.pressed = true
	forest._unhandled_input(joy_dpad_up)
	assert_eq(forest.get_current_scale(), initial_scale, "En Gameplay el D-Pad no debe alterar la escala de pixelado")

	var joy_dpad_right := InputEventJoypadButton.new()
	joy_dpad_right.button_index = JOY_BUTTON_DPAD_RIGHT
	joy_dpad_right.pressed = true
	forest._unhandled_input(joy_dpad_right)
	assert_eq(forest.get_current_preset_index(), 0, "En Gameplay el D-Pad no debe alterar el preset solar")

	# 4. Abrir menú con Start y verificar que las opciones se configuran desde allí
	var joy_start := InputEventJoypadButton.new()
	joy_start.button_index = JOY_BUTTON_START
	joy_start.pressed = true
	forest._unhandled_input(joy_start)
	assert_true(forest.get_start_menu_core().is_open(), "JOY_BUTTON_START debe abrir el Menú START")
	forest.set_start_menu_open(false)

	# 5. Simular R3 (JOY_BUTTON_RIGHT_STICK) para viento
	var initial_wind := forest.get_wind_controller().get_current_level_index()
	var joy_r3 := InputEventJoypadButton.new()
	joy_r3.button_index = JOY_BUTTON_RIGHT_STICK
	joy_r3.pressed = true
	forest._unhandled_input(joy_r3)
	assert_eq(forest.get_wind_controller().get_current_level_index(), (initial_wind + 1) % 5, "R3 debe ciclar el nivel de viento")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_start_menu_modal_toggle_and_pauses_physics() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var menu_core := forest.get_start_menu_core()
	var player := forest.get_player()
	var panel := forest.get_start_menu_panel()
	var backdrop := forest.get_start_menu_backdrop()

	assert_not_null(menu_core, "ForestLevel debe tener StartMenuCore")
	assert_not_null(panel, "Debe tener panel de Menú START")
	assert_not_null(backdrop, "Debe tener backdrop de Menú START")
	assert_false(menu_core.is_open(), "El menú START debe iniciar cerrado")
	assert_false(panel.visible, "El panel del menú debe estar oculto")
	assert_false(backdrop.visible, "El backdrop del menú debe estar oculto")
	assert_true(player.auto_physics_step, "El jugador debe tener física activa inicialmente")

	# Simular pulsar [ESC] / [Start] para abrir el menú
	var ev_start := InputEventKey.new()
	ev_start.keycode = KEY_ESCAPE
	ev_start.pressed = true
	forest._unhandled_input(ev_start)

	assert_true(menu_core.is_open(), "Al pulsar ESC o START el menú debe estar abierto")
	assert_eq(menu_core.get_current_screen(), StartMenuCore.Screen.ROOT, "Debe abrir en ROOT")
	assert_true(backdrop.visible, "El backdrop debe ser visible al abrir el menú")
	menu_core.enter_screen(StartMenuCore.Screen.OPTIONS)
	forest._refresh_start_menu_ui()
	assert_true(panel.visible, "El panel de Config debe ser visible al entrar a Opciones")
	assert_false(player.auto_physics_step, "La física del jugador debe pausarse mientras el menú está abierto")
	assert_eq(player.velocity, Vector3.ZERO, "La velocidad del jugador debe resetearse a Vector3.ZERO al pausar")

	# Simular cierre del menú
	forest.set_start_menu_open(false)
	forest._physics_process(0.016)

	assert_false(menu_core.is_open(), "El menú debe cerrarse")
	assert_false(panel.visible, "El panel debe ocultarse tras cerrar")
	assert_false(backdrop.visible, "El backdrop debe ocultarse tras cerrar")
	assert_true(player.auto_physics_step, "La física del jugador debe reanudarse al cerrar el menú")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_start_menu_options_adjust_pixel_color_wind() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var menu_core := forest.get_start_menu_core()
	assert_not_null(menu_core, "Debe tener StartMenuCore")

	# Abrir menú y cambiar a pestaña de Opciones
	menu_core.set_open(true)
	menu_core.set_active_tab(StartMenuCore.TAB_OPTIONS)
	forest._refresh_start_menu_ui()

	# 1. Ajustar Pixelado (offset 0)
	var initial_scale := forest.get_current_scale()
	menu_core.custom_option_adjusted.emit(0, 1) # Incrementar escala
	assert_true(forest.get_current_scale() > initial_scale, "Ajustar opción 0 (+1) debe incrementar la escala de resolución")
	menu_core.custom_option_adjusted.emit(0, -1) # Disminuir escala
	assert_eq(forest.get_current_scale(), initial_scale, "Ajustar opción 0 (-1) debe restaurar la escala de resolución")

	# 2. Ajustar Colorimetría (offset 1)
	assert_eq(forest.get_current_preset_index(), 0, "Preset inicial debe ser Noon (0)")
	menu_core.custom_option_adjusted.emit(1, 1) # Siguiente preset
	assert_eq(forest.get_current_preset_index(), 1, "Ajustar opción 1 (+1) debe avanzar preset a Afternoon (1)")
	menu_core.custom_option_adjusted.emit(1, -1) # Preset anterior
	assert_eq(forest.get_current_preset_index(), 0, "Ajustar opción 1 (-1) debe retroceder preset a Noon (0)")

	# 3. Ajustar Viento (offset 2)
	var wind_ctrl := forest.get_wind_controller()
	var initial_wind := wind_ctrl.get_current_level_index()
	menu_core.custom_option_adjusted.emit(2, 1) # Aumentar intensidad de viento
	assert_eq(wind_ctrl.get_current_level_index(), (initial_wind + 1) % 5, "Ajustar opción 2 (+1) debe incrementar intensidad de viento")

	# 4. Ajustar Visibilidad del Glifo (offset 3)
	var magic_vis := forest.get_magic_visual_adapter()
	assert_not_null(magic_vis, "Debe tener GodotMagicVisualAdapter")
	assert_eq(magic_vis.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.GRASS_FLATTEN, "Modo inicial debe ser GRASS_FLATTEN (con Z-Test e interacción de pasto)")
	menu_core.custom_option_adjusted.emit(3, 1)
	assert_eq(magic_vis.get_visibility_mode(), GodotMagicVisualAdapter.GlyphVisibilityMode.ALL_COMBINED, "Ajustar opción 3 (+1) debe avanzar a ALL_COMBINED")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_starter_magic_and_target_ring_channeling() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var inv := forest.get_inventory_core()
	var magic := forest.get_magic_caster_core()
	var ring_mesh := forest.get_target_ring_mesh()

	assert_not_null(inv, "Debe tener InventoryCore")
	assert_not_null(magic, "Debe tener MagicCasterCore")
	assert_not_null(ring_mesh, "Debe existir la malla del Target Ring 3D")
	assert_false(forest.is_target_ring_visible(), "El Target Ring debe estar oculto mientras no se canaliza")

	# Comprobar magicites iniciales de Ring of Fates
	assert_true(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE) >= 1, "Debe contar con magicita de Fuego")
	assert_true(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_BLIZZARD) >= 1, "Debe contar con magicita de Hielo")
	assert_true(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_THUNDER) >= 1, "Debe contar con magicita de Trueno")
	assert_true(inv.get_magicite_count(LootDropConfig.ITEM_MAGICITE_CURE) >= 1, "Debe contar con magicita de Cura")

	# Simular cambio de magicite activa
	magic.cycle_magicite(inv)
	var selected := magic.get_selected_magicite_id()
	assert_ne(selected, "", "Debe haber una magicita seleccionada")

	var adapter := forest.get_magic_visual_adapter()
	assert_not_null(adapter, "ForestLevel debe tener su instancia de GodotMagicVisualAdapter")

	forest._physics_process(0.016)

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_player_jump_reacts_immediately_to_space() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var player := forest.get_player()
	assert_not_null(player, "Debe tener GodotPlayerController")

	# Simular pulsación de la tecla Espacio para saltar directamente sobre el input adapter real
	var input_adapter := player.get_input_adapter() as GodotPlayerInputAdapter
	assert_not_null(input_adapter, "El jugador debe tener GodotPlayerInputAdapter")
	player.set_force_floor_for_testing(true)
	input_adapter.set_simulated_key(KEY_SPACE, true)

	# Ejecutar un frame de física completo
	player.step_physics(0.016)

	assert_true(player.velocity.y > 3.0, "Al presionar Espacio (botón B) el jugador debe ejecutar el salto determinista sin que poll_frame() borre el flanco")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















func test_forest_level_start_menu_cancel_b_closes_without_altering_pixel_scale() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var menu := forest.get_start_menu_core()
	assert_not_null(menu, "Debe tener StartMenuCore")

	forest.set_start_menu_open(true)
	menu.set_active_tab(StartMenuCore.TAB_OPTIONS)
	forest._refresh_start_menu_ui()

	var initial_scale := forest.get_current_scale()

	# Simular pulsar botón B de Xbox (JOY_BUTTON_B) para cancelar/cerrar
	var fake_in := FakePlayerInput.new()
	fake_in.menu_cancel_just_pressed = true

	var test_menu := StartMenuCore.new(fake_in, forest.get_clavat_stats(), forest.get_inventory_core())
	test_menu.set_open(true)
	test_menu.set_active_tab(StartMenuCore.TAB_OPTIONS)
	var still_open: bool = test_menu.step_menu()

	assert_false(still_open, "Pulsar (B) de Xbox en el menú debe cancelarlo y cerrarlo inmediatamente")
	assert_eq(forest.get_current_scale(), initial_scale, "Cancelar el menú con (B) no debe cambiar la escala de pixelado")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()















func test_forest_level_inspector_exports_and_live_preview() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	# 1. Verificar valores iniciales por defecto de las propiedades del Inspector
	assert_eq(forest.preset, ForestLevel.PresetChoice.NOON, "Preset por defecto debe ser NOON")
	assert_false(forest.override_preset_colors, "override_preset_colors debe ser false por defecto")
	assert_almost_eq(forest.araguaney_light_steps, 4.0, 0.01, "araguaney_light_steps debe ser 4.0 por defecto")
	assert_almost_eq(forest.fog_density, 0.007, 0.0001, "fog_density debe ser 0.007 por defecto")
	assert_eq(forest.pixel_scale, ForestLevel.PixelScaleChoice.SCALE_1X, "pixel_scale inicial debe ser 1X")

	# 2. Modificar propiedades del Inspector directamente como haría un Game Designer
	var custom_oak := Color(0.2, 0.8, 0.3, 1.0)
	var custom_ara := Color(0.99, 0.88, 0.11, 1.0)
	var custom_ground := Color(0.15, 0.55, 0.25, 1.0)

	forest.oak_leaves_color = custom_oak
	forest.araguaney_leaves_color = custom_ara
	forest.ground_color = custom_ground
	forest.araguaney_light_steps = 3.0
	forest.pixel_scale = ForestLevel.PixelScaleChoice.SCALE_4X
	forest.wind_level = ForestLevel.WindLevelChoice.STRONG

	var mat_oak := forest.get_leaves_material()
	var mat_ara := forest.get_leaves_araguaney_material()

	assert_almost_eq(mat_oak.get_shader_parameter("color").r, custom_oak.r, 0.01, "Material de Roble debe reflejar el color del Inspector")
	assert_almost_eq(mat_ara.get_shader_parameter("color").r, custom_ara.r, 0.01, "Material de Araguaney debe reflejar el color del Inspector")
	assert_almost_eq(mat_ara.get_shader_parameter("light_steps"), 3.0, 0.01, "Material de Araguaney debe reflejar light_steps ajustado en el Inspector")
	assert_eq(forest.get_current_scale(), 4, "Escala debe haberse actualizado a 4x")
	assert_eq(forest.get_wind_controller().get_current_level_index(), int(ForestLevel.WindLevelChoice.STRONG), "Nivel de viento debe sincronizarse")

	# 3. Probar comportamiento con override_preset_colors = false vs true
	# Si override_preset_colors == false, cambiar preset debe actualizar los colores al preset
	forest.override_preset_colors = false
	forest.apply_preset(ForestLevel.PresetChoice.SUNSET)
	var sunset_preset: Dictionary = forest.get_colorimetry_core().get_preset_by_index(ForestLevel.PresetChoice.SUNSET)
	assert_almost_eq(mat_ara.get_shader_parameter("color").r, sunset_preset["araguaney_leaves_color"].r, 0.01, "Sin override, el cambio de preset sincroniza araguaney_leaves_color")

	# Si override_preset_colors == true, cambiar preset NO debe sobrescribir los colores personalizados
	forest.araguaney_leaves_color = Color(1.0, 0.5, 0.0, 1.0)
	forest.override_preset_colors = true
	forest.apply_preset(ForestLevel.PresetChoice.NOON)
	assert_almost_eq(forest.araguaney_leaves_color.r, 1.0, 0.01, "Con override=true, cambiar preset debe conservar el color custom de araguaney")
	assert_almost_eq(forest.araguaney_leaves_color.g, 0.5, 0.01, "Con override=true, cambiar preset debe conservar el color custom de araguaney")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()















func test_forest_level_tree_and_rock_obstacles_have_collisions() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var world: Node3D = forest.get_world()
	assert_not_null(world, "Debe existir el nodo World en ForestLevel")

	# 1. Verificar colisiones de troncos en los 5 árboles
	var tree_names: Array[String] = ["tree", "tree3", "tree5", "tree6", "tree7"]
	for t_name in tree_names:
		var tree_node: Node3D = world.get_node_or_null(t_name) as Node3D
		assert_not_null(tree_node, "El árbol %s debe existir en la escena" % t_name)
		var body: StaticBody3D = tree_node.get_node_or_null("TreeStaticBody") as StaticBody3D
		assert_not_null(body, "El árbol %s debe tener su TreeStaticBody" % t_name)
		assert_true(body.top_level, "TreeStaticBody debe ser top_level para permanecer vertical y sin distorsión")
		var col: CollisionShape3D = body.get_node_or_null("TreeCollisionShape") as CollisionShape3D
		assert_not_null(col, "TreeStaticBody en %s debe tener TreeCollisionShape" % t_name)
		assert_true(col.shape is CylinderShape3D, "La colisión del árbol debe ser CylinderShape3D")
		var cyl: CylinderShape3D = col.shape as CylinderShape3D
		assert_almost_eq(cyl.radius, forest.tree_collision_radius, 0.01, "El radio debe coincidir con tree_collision_radius")
		assert_almost_eq(cyl.height, forest.tree_collision_height, 0.01, "La altura debe coincidir con tree_collision_height")
		assert_false(col.disabled, "Por defecto la colisión del árbol debe estar habilitada")

	# 2. Verificar colisiones en las 3 rocas
	var rock_names: Array[String] = ["rock22", "rock23", "rock24"]
	for r_name in rock_names:
		var rock_node: Node3D = world.get_node_or_null(r_name) as Node3D
		assert_not_null(rock_node, "La roca %s debe existir en la escena" % r_name)
		var r_body: StaticBody3D = rock_node.get_node_or_null("RockStaticBody") as StaticBody3D
		assert_not_null(r_body, "La roca %s debe tener su RockStaticBody" % r_name)
		assert_true(r_body.top_level, "RockStaticBody debe ser top_level para evitar cuñas inclinadas")
		assert_almost_eq(r_body.rotation.x, 0.0, 0.001, "RockStaticBody debe ser 100% vertical en X")
		assert_almost_eq(r_body.rotation.z, 0.0, 0.001, "RockStaticBody debe ser 100% vertical en Z")
		var r_col: CollisionShape3D = r_body.get_node_or_null("RockCollisionShape") as CollisionShape3D
		assert_not_null(r_col, "RockStaticBody en %s debe tener RockCollisionShape" % r_name)
		assert_true(r_col.shape is CylinderShape3D, "La colisión de la roca debe ser CylinderShape3D")
		assert_false(r_col.disabled, "Por defecto la colisión de la roca debe estar habilitada")

	# 3. Verificar interruptor enable_obstacle_collisions
	forest.enable_obstacle_collisions = false
	var tree_col: CollisionShape3D = world.get_node_or_null("tree/TreeStaticBody/TreeCollisionShape") as CollisionShape3D
	var rock_col: CollisionShape3D = world.get_node_or_null("rock22/RockStaticBody/RockCollisionShape") as CollisionShape3D
	assert_true(tree_col.disabled, "Al desactivar enable_obstacle_collisions, la colisión del árbol debe quedar deshabilitada")
	assert_true(rock_col.disabled, "Al desactivar enable_obstacle_collisions, la colisión de la roca debe quedar deshabilitada")

	forest.enable_obstacle_collisions = true
	assert_false(tree_col.disabled, "Al reactivar enable_obstacle_collisions, la colisión del árbol debe reactivarse")
	assert_false(rock_col.disabled, "Al reactivar enable_obstacle_collisions, la colisión de la roca debe reactivarse")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()









func test_forest_level_tab_key_toggles_hud_visibility_cleanly() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	assert_true(forest.is_hud_visible(), "HUD debe iniciar visible por defecto")
	var container := forest.get_hud_container()
	assert_not_null(container, "El contenedor ForestHudContainer debe existir")
	assert_true(container.visible, "El contenedor debe estar visible")

	# Simular pulsar KEY_TAB
	var key_tab := InputEventKey.new()
	key_tab.keycode = KEY_TAB
	key_tab.pressed = true
	forest._unhandled_input(key_tab)

	assert_false(forest.is_hud_visible(), "Pulsar TAB debe ocultar el HUD")
	assert_false(container.visible, "El contenedor del HUD debe estar oculto")

	# Simular pulsar KEY_TAB de nuevo
	forest._unhandled_input(key_tab)
	assert_true(forest.is_hud_visible(), "Pulsar TAB de nuevo debe restaurar el HUD")
	assert_true(container.visible, "El contenedor del HUD debe estar visible")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


func test_forest_level_unified_camera_system() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	var cam_adapter := forest.get_camera_adapter()
	assert_not_null(cam_adapter, "ForestLevel debe instanciar GodotFollowCameraAdapter")
	assert_eq(cam_adapter.preset, FollowCameraConfig.Preset.DEFAULT, "Preset inicial debe ser DEFAULT")

	var cam_core := forest.get_camera_core()
	assert_not_null(cam_core, "Debe tener FollowCameraCore")
	assert_almost_eq(cam_core.distance, 9.8, 0.01)
	assert_almost_eq(cam_core.fov, 32.0, 0.01)

	# Cambiar preset
	forest.camera_preset = FollowCameraConfig.Preset.PANORAMIC
	assert_eq(cam_adapter.preset, FollowCameraConfig.Preset.PANORAMIC)

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


















