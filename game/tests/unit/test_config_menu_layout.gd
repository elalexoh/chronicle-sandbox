extends GutTestLite
## Pruebas de integración para la Maquetación Clásica del Menú de Configuración (Spec 33).
## Valida apertura directa en Configuración, recuento de 10 filas de opciones,
## ausencia de puntero visual de mano, resaltado de fila activa y ajuste de carrusel en vivo.


func test_config_menu_opens_directly_without_legacy_tabs() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	# Abrir menú modal y entrar a Opciones
	forest.set_start_menu_open(true)
	forest.get_start_menu_core().enter_screen(StartMenuCore.Screen.OPTIONS)
	forest._refresh_start_menu_ui()

	var panel := forest.get_start_menu_panel()
	assert_not_null(panel, "El panel de configuración debe existir")
	assert_true(panel.visible, "El panel de configuración debe estar visible al abrir")

	# Verificar que el panel es una instancia de GodotClassicConfigMenuAdapter
	assert_true(panel is GodotClassicConfigMenuAdapter, "El panel debe ser GodotClassicConfigMenuAdapter")
	var adapter: GodotClassicConfigMenuAdapter = panel as GodotClassicConfigMenuAdapter

	# Verificar que tiene las 12 opciones de configuración (incluyendo Tipo de Cámara y Aliado IA)
	assert_eq(adapter.get_row_count(), 12, "El menú debe contar con 12 filas de opciones")

	# Comprobar etiquetas canónicas
	assert_eq(adapter.get_row_label(0), "Escala de Pixelado", "Fila 0 debe ser Escala de Pixelado")
	assert_eq(adapter.get_row_label(1), "Colorimetría (Hora del Sol)", "Fila 1 debe ser Colorimetría")
	assert_eq(adapter.get_row_label(2), "Intensidad del Viento", "Fila 2 debe ser Intensidad del Viento")
	assert_eq(adapter.get_row_label(3), "Visibilidad del Glifo", "Fila 3 debe ser Visibilidad del Glifo")
	assert_eq(adapter.get_row_label(4), "Tipo de Cámara", "Fila 4 debe ser Tipo de Cámara")
	assert_eq(adapter.get_row_label(10), "Aliado IA (Player 2)", "Fila 10 debe ser Aliado IA (Player 2)")
	assert_eq(adapter.get_row_label(11), "Volver al Hub", "Fila 11 debe ser Volver al Hub")

	# Verificar que no existen cursores o sprites de mano señalando
	var hand_cursor := panel.find_child("*Hand*", true, false)
	assert_true(hand_cursor == null, "No debe existir ningún sprite o cursor de mano visual")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


func test_config_menu_carousel_navigation_and_cycling() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	forest.set_start_menu_open(true)
	forest.get_start_menu_core().enter_screen(StartMenuCore.Screen.OPTIONS)
	forest._refresh_start_menu_ui()
	var adapter := forest.get_start_menu_panel() as GodotClassicConfigMenuAdapter
	assert_not_null(adapter, "El adaptador debe estar disponible")

	# Probar ajuste de pixelado a través del carrusel del adaptador
	var initial_scale := forest.get_current_scale()
	adapter.option_adjusted.emit(0, 1) # Flecha derecha en fila 0 (Pixelado)
	assert_true(forest.get_current_scale() > initial_scale, "Flecha derecha debe aumentar la escala de pixelado")

	adapter.option_adjusted.emit(0, -1) # Flecha izquierda
	assert_eq(forest.get_current_scale(), initial_scale, "Flecha izquierda debe disminuir la escala de pixelado")

	# Probar ajuste de modo de glifo en fila 3
	var magic_vis := forest.get_magic_visual_adapter()
	assert_not_null(magic_vis, "Debe tener GodotMagicVisualAdapter")
	var initial_glyph_mode := magic_vis.get_visibility_mode()
	adapter.option_adjusted.emit(3, 1) # Flecha derecha en glifo
	assert_ne(magic_vis.get_visibility_mode(), initial_glyph_mode, "Ajustar glifo debe cambiar de modo")

	# Probar feedback label actualizado
	var feedback_lbl := adapter.find_child("FeedbackLabel", true, false) as Label
	assert_not_null(feedback_lbl, "FeedbackLabel debe existir")
	assert_true(feedback_lbl.text.contains("glifo"), "FeedbackLabel debe reflejar la acción del glifo")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()


func test_config_menu_gamepad_navigation_in_level() -> void:
	var scene := load("res://levels/forest/forest_level.tscn") as PackedScene
	var forest := scene.instantiate() as ForestLevel

	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(forest)
	else:
		forest._ready()

	# 1. Abrir menú con botón START de Gamepad
	var joy_start := InputEventJoypadButton.new()
	joy_start.button_index = JOY_BUTTON_START
	joy_start.pressed = true
	forest._unhandled_input(joy_start)

	var menu_core := forest.get_start_menu_core()
	assert_true(menu_core.is_open(), "Botón START debe abrir el menú")
	menu_core.enter_screen(StartMenuCore.Screen.OPTIONS)
	forest._refresh_start_menu_ui()
	assert_eq(menu_core.get_cursor_index(), 0, "Cursor inicial debe ser fila 0")

	# 2. Navegar hacia abajo con D-Pad Down
	var joy_down := InputEventJoypadButton.new()
	joy_down.button_index = JOY_BUTTON_DPAD_DOWN
	joy_down.pressed = true
	forest._unhandled_input(joy_down)
	assert_eq(menu_core.get_cursor_index(), 1, "D-Pad Down debe mover cursor a fila 1")

	# 3. Ajustar opción con D-Pad Right en fila 1 (Colorimetría)
	assert_eq(forest.get_current_preset_index(), 0, "Preset inicial debe ser Noon")
	var joy_right := InputEventJoypadButton.new()
	joy_right.button_index = JOY_BUTTON_DPAD_RIGHT
	joy_right.pressed = true
	forest._unhandled_input(joy_right)
	assert_eq(forest.get_current_preset_index(), 1, "D-Pad Right debe avanzar preset a Afternoon")

	# 4. Ajustar opción con D-Pad Left en fila 1
	var joy_left := InputEventJoypadButton.new()
	joy_left.button_index = JOY_BUTTON_DPAD_LEFT
	joy_left.pressed = true
	forest._unhandled_input(joy_left)
	assert_eq(forest.get_current_preset_index(), 0, "D-Pad Left debe retroceder preset a Noon")

	# 5. Navegar hacia arriba con D-Pad Up
	var joy_up := InputEventJoypadButton.new()
	joy_up.button_index = JOY_BUTTON_DPAD_UP
	joy_up.pressed = true
	forest._unhandled_input(joy_up)
	assert_eq(menu_core.get_cursor_index(), 0, "D-Pad Up debe devolver cursor a fila 0")

	# 6. Botón B en Opciones vuelve a ROOT, y B en ROOT cierra el menú
	var joy_b := InputEventJoypadButton.new()
	joy_b.button_index = JOY_BUTTON_B
	joy_b.pressed = true
	forest._unhandled_input(joy_b)
	assert_true(menu_core.is_open(), "Primer (B) en Opciones vuelve a ROOT")
	assert_eq(menu_core.get_current_screen(), StartMenuCore.Screen.ROOT)
	forest._unhandled_input(joy_b)
	assert_false(menu_core.is_open(), "Segundo (B) desde ROOT debe cerrar el menú")

	if forest.get_parent() != null:
		forest.get_parent().remove_child(forest)
	forest.free()
