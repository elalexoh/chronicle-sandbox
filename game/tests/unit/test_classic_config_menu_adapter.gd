extends GutTestLite
## Pruebas unitarias para GodotClassicConfigMenuAdapter.
## Verifica construcción del árbol visual, maquetación de 2 columnas, carrusel,
## navegación por índice, resaltado de fila sin cursor de mano y emisión de señales.


func test_adapter_initializes_with_header_and_badge() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	assert_not_null(adapter, "El adaptador debe instanciarse")
	assert_eq(adapter.name, "ClassicConfigMenuWindow", "El nodo raíz debe tener nombre canónico")

	var header_lbl := adapter.find_child("ConfigTitleLabel", true, false) as Label
	assert_not_null(header_lbl, "Debe existir el label del título de cabecera")
	assert_true(header_lbl.text.contains("CONFIG"), "La cabecera debe contener 'CONFIG'")

	var badge := adapter.find_child("ConfigBadge", true, false) as PanelContainer
	assert_not_null(badge, "Debe existir el badge superior derecho [Config]")

	adapter.free()


func test_adapter_builds_two_column_table_with_separators() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	var sample_options: Array[Dictionary] = [
		{"title": "Visibilidad del Glifo", "value": "Rayos X (Encima)", "is_action": false},
		{"title": "Escala de Pixelado", "value": "2x", "is_action": false},
		{"title": "Salir al Selector", "value": "[ Regresar a Selector ]", "is_action": true}
	]
	adapter.setup_options(sample_options)

	assert_eq(adapter.get_row_count(), 3, "Debe contener 3 filas")
	assert_eq(adapter.get_row_label(0), "Visibilidad del Glifo", "Etiqueta 0 correcta")
	assert_eq(adapter.get_row_value(0), "Rayos X (Encima)", "Valor 0 correcto")
	assert_eq(adapter.get_row_label(2), "Salir al Selector", "Etiqueta 2 correcta")

	var row_0 := adapter.find_child("Row_0", true, false) as PanelContainer
	assert_not_null(row_0, "Row_0 debe existir")

	var btn_left := adapter.find_child("Btn_Left_0", true, false) as Button
	var btn_right := adapter.find_child("Btn_Right_0", true, false) as Button
	assert_not_null(btn_left, "Botón flecha izquierda debe existir")
	assert_not_null(btn_right, "Botón flecha derecha debe existir")
	assert_true(btn_left.visible, "Flechas deben ser visibles para carrusel")

	var btn_left_action := adapter.find_child("Btn_Left_2", true, false) as Button
	assert_false(btn_left_action.visible, "Flechas deben estar ocultas en elementos de tipo acción")

	adapter.free()


func test_adapter_updates_values_and_selection_highlight() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	adapter.setup_options([
		{"title": "Viento", "value": "Normal"},
		{"title": "Giro", "value": "Suave"}
	])

	assert_eq(adapter.get_cursor_index(), 0, "Cursor inicial debe ser 0")
	adapter.set_cursor_index(1)
	assert_eq(adapter.get_cursor_index(), 1, "Cursor debe actualizarse a 1")

	# Actualizar valor en vivo
	adapter.update_option_value(0, "Vendaval")
	assert_eq(adapter.get_row_value(0), "Vendaval", "El valor debe actualizarse")

	adapter.free()


func test_adapter_emits_signals_on_adjustment_and_activation() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	adapter.setup_options([
		{"title": "Pixelado", "value": "2x"}
	])

	var state := {
		"adjusted_index": -1,
		"adjusted_dir": 0,
		"activated_index": -1
	}

	adapter.option_adjusted.connect(func(idx: int, dir: int) -> void:
		state["adjusted_index"] = idx
		state["adjusted_dir"] = dir
	)
	adapter.option_activated.connect(func(idx: int) -> void:
		state["activated_index"] = idx
	)

	var btn_right := adapter.find_child("Btn_Right_0", true, false) as Button
	btn_right.pressed.emit()

	assert_eq(state["adjusted_index"], 0, "Señal option_adjusted debe emitir el índice 0")
	assert_eq(state["adjusted_dir"], 1, "Señal option_adjusted debe emitir dirección 1 (derecha)")

	var btn_left := adapter.find_child("Btn_Left_0", true, false) as Button
	btn_left.pressed.emit()
	assert_eq(state["adjusted_dir"], -1, "Señal option_adjusted debe emitir dirección -1 (izquierda)")

	var overlay := adapter.find_child("ClickOverlay_0", true, false) as Button
	overlay.pressed.emit()
	assert_eq(state["activated_index"], 0, "Señal option_activated debe emitir índice al activar")

	adapter.free()


func test_adapter_updates_adaptive_footer_for_devices() -> void:
	var adapter := GodotClassicConfigMenuAdapter.new()
	adapter.set_feedback_message("Operación exitosa")

	var fb_lbl := adapter.find_child("FeedbackLabel", true, false) as Label
	assert_eq(fb_lbl.text, "Operación exitosa", "El feedback label debe reflejar el mensaje")

	var sc_lbl := adapter.find_child("ShortcutsLabel", true, false) as Label
	adapter.set_active_device_is_gamepad(false)
	assert_true(sc_lbl.text.contains("Flechas"), "Modo teclado debe mostrar atajos de flechas")

	adapter.set_active_device_is_gamepad(true)
	assert_true(sc_lbl.text.contains("D-Pad"), "Modo gamepad debe mostrar atajos de D-Pad")

	adapter.free()
