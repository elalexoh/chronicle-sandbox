@tool
class_name GodotClassicConfigMenuAdapter
extends PanelContainer
## Adaptador UI del Menú de Configuración Clásico estilo JRPG (FFVII / Tactics / FFCC).
## Presenta una ventana modal reticular de dos columnas con divisores visuales limpios,
## carrusel horizontal alineado (◀  Valor  ▶), resaltado de fila activa sin puntero visual
## y pie de página adaptativo según el dispositivo activo (Gamepad / Teclado).

signal option_adjusted(index: int, step_dir: int)
signal option_activated(index: int)
@warning_ignore("unused_signal")
signal menu_close_requested()

const COLOR_BG_PANEL := Color(0.10, 0.12, 0.16, 0.96)
const COLOR_BORDER_PANEL := Color(0.72, 0.75, 0.82, 0.95)
const COLOR_BADGE_BG := Color(0.18, 0.22, 0.30, 0.95)
const COLOR_BADGE_BORDER := Color(0.60, 0.65, 0.75, 0.90)

const COLOR_ROW_SELECTED_BG := Color(0.22, 0.32, 0.48, 0.88)
const COLOR_ROW_SELECTED_BORDER := Color(0.55, 0.75, 0.98, 0.85)
const COLOR_ROW_NORMAL_BG := Color(0.0, 0.0, 0.0, 0.0)

const COLOR_TEXT_SELECTED := Color(1.0, 0.95, 0.60, 1.0)
const COLOR_TEXT_NORMAL := Color(0.82, 0.85, 0.90, 1.0)
const COLOR_TEXT_MUTED := Color(0.55, 0.58, 0.65, 1.0)
const COLOR_TEXT_DISABLED := Color(0.48, 0.50, 0.56, 0.70)
const COLOR_TEXT_DISABLED_SELECTED := Color(0.68, 0.70, 0.76, 0.85)
const COLOR_DIVIDER := Color(0.35, 0.40, 0.48, 0.70)
const COLOR_ROW_LINE := Color(0.22, 0.25, 0.32, 0.60)

var _options: Array[Dictionary] = []
var _cursor_index: int = 0
var _is_gamepad: bool = false
var _feedback_message: String = ""

# Referencias a nodos visuales internos
var _main_vbox: VBoxContainer
var _table_vbox: VBoxContainer
var _feedback_label: Label
var _footer_shortcuts_label: Label
var _row_containers: Array[PanelContainer] = []
var _row_name_labels: Array[Label] = []
var _row_value_labels: Array[Label] = []
var _row_left_buttons: Array[Button] = []
var _row_right_buttons: Array[Button] = []


func _init() -> void:
	name = "ClassicConfigMenuWindow"
	_setup_base_styles()
	_build_skeleton()


func _setup_base_styles() -> void:
	var win_style := StyleBoxFlat.new()
	win_style.bg_color = COLOR_BG_PANEL
	win_style.border_width_left = 3
	win_style.border_width_top = 3
	win_style.border_width_right = 3
	win_style.border_width_bottom = 3
	win_style.border_color = COLOR_BORDER_PANEL
	win_style.corner_radius_top_left = 8
	win_style.corner_radius_top_right = 8
	win_style.corner_radius_bottom_left = 8
	win_style.corner_radius_bottom_right = 8
	win_style.content_margin_left = 18.0
	win_style.content_margin_right = 18.0
	win_style.content_margin_top = 12.0
	win_style.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", win_style)


func _build_skeleton() -> void:
	_main_vbox = VBoxContainer.new()
	_main_vbox.name = "MainVBox"
	_main_vbox.add_theme_constant_override("separation", 6)
	add_child(_main_vbox)

	# 1. Cabecera retro con Inset y Badge superior derecho
	var header_hbox := HBoxContainer.new()
	header_hbox.name = "HeaderHBox"
	header_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	_main_vbox.add_child(header_hbox)

	var title_lbl := Label.new()
	title_lbl.name = "ConfigTitleLabel"
	title_lbl.text = "— CONFIG ——————————————————————————————————————————————"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.modulate = Color(0.92, 0.94, 0.98, 1.0)
	title_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 1.0))
	header_hbox.add_child(title_lbl)

	var badge_panel := PanelContainer.new()
	badge_panel.name = "ConfigBadge"
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = COLOR_BADGE_BG
	badge_style.border_width_left = 2
	badge_style.border_width_top = 2
	badge_style.border_width_right = 2
	badge_style.border_width_bottom = 2
	badge_style.border_color = COLOR_BADGE_BORDER
	badge_style.corner_radius_top_left = 6
	badge_style.corner_radius_top_right = 6
	badge_style.corner_radius_bottom_left = 6
	badge_style.corner_radius_bottom_right = 6
	badge_style.content_margin_left = 14.0
	badge_style.content_margin_right = 14.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_panel.add_theme_stylebox_override("panel", badge_style)

	var badge_lbl := Label.new()
	badge_lbl.text = "Config"
	badge_lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
	badge_panel.add_child(badge_lbl)
	header_hbox.add_child(badge_panel)

	# Separador de cabecera
	var sep_top := HSeparator.new()
	sep_top.add_theme_color_override("separator_color", COLOR_DIVIDER)
	_main_vbox.add_child(sep_top)

	# 2. Contenedor de la tabla reticular
	_table_vbox = VBoxContainer.new()
	_table_vbox.name = "TableVBox"
	_table_vbox.add_theme_constant_override("separation", 2)
	_main_vbox.add_child(_table_vbox)

	# 3. Pie de página con separador, mensaje y atajos
	var sep_bot := HSeparator.new()
	sep_bot.add_theme_color_override("separator_color", COLOR_DIVIDER)
	_main_vbox.add_child(sep_bot)

	_feedback_label = Label.new()
	_feedback_label.name = "FeedbackLabel"
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.modulate = Color(0.70, 0.88, 1.0, 1.0)
	_main_vbox.add_child(_feedback_label)

	_footer_shortcuts_label = Label.new()
	_footer_shortcuts_label.name = "ShortcutsLabel"
	_footer_shortcuts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_shortcuts_label.modulate = Color(0.85, 0.90, 0.96, 0.90)
	_main_vbox.add_child(_footer_shortcuts_label)
	_update_footer_text()


## Configura el catálogo de opciones y reconstruye la tabla.
## Cada elemento de `options` puede contener:
## - "title": String (nombre a la izquierda)
## - "value": String (texto en el carrusel central)
## - "is_action": bool (si es botón de acción directa sin flechas)
## - "disabled": bool (si la opción no está disponible en este entorno)
func setup_options(options: Array[Dictionary]) -> void:
	_options = options.duplicate(true)
	for opt in _options:
		if bool(opt.get("disabled", false)) and str(opt.get("value", "")) == "":
			opt["value"] = "[No disponible]"
	_rebuild_table_rows()
	_refresh_row_selection()


func is_row_disabled(index: int) -> bool:
	if index >= 0 and index < _options.size():
		return bool(_options[index].get("disabled", false))
	return false


func adjust_current_option(dir: int) -> bool:
	if is_row_disabled(_cursor_index):
		set_feedback_message("Esta opción no está disponible en este entorno.")
		return false
	option_adjusted.emit(_cursor_index, dir)
	return true


func activate_current_option() -> bool:
	if is_row_disabled(_cursor_index):
		set_feedback_message("Esta opción no está disponible en este entorno.")
		return false
	option_activated.emit(_cursor_index)
	return true


func set_cursor_index(idx: int) -> void:
	if _options.is_empty():
		_cursor_index = 0
		return
	_cursor_index = posmod(idx, _options.size())
	_refresh_row_selection()


func get_cursor_index() -> int:
	return _cursor_index


func get_row_count() -> int:
	return _options.size()


func get_row_label(index: int) -> String:
	if index >= 0 and index < _options.size():
		return str(_options[index].get("title", ""))
	return ""


func get_row_value(index: int) -> String:
	if index >= 0 and index < _options.size():
		return str(_options[index].get("value", ""))
	return ""


func update_option_value(index: int, new_value: String) -> void:
	if index >= 0 and index < _options.size():
		_options[index]["value"] = new_value
		if index < _row_value_labels.size():
			_row_value_labels[index].text = new_value


func set_feedback_message(msg: String) -> void:
	_feedback_message = msg
	if _feedback_label != null:
		_feedback_label.text = _feedback_message


func set_active_device_is_gamepad(is_gamepad: bool) -> void:
	_is_gamepad = is_gamepad
	_update_footer_text()


func _update_footer_text() -> void:
	if _footer_shortcuts_label == null:
		return
	if _is_gamepad:
		_footer_shortcuts_label.text = "[D-Pad ↑/↓: Elegir | D-Pad ←/→: Ajustar | (A): Confirmar | (B) o [Start]: Cerrar]"
	else:
		_footer_shortcuts_label.text = "[WASD / Flechas: Elegir | Flechas ←/→: Ajustar | Enter/Espacio: Confirmar | ESC: Cerrar]"


func _rebuild_table_rows() -> void:
	for child in _table_vbox.get_children():
		child.queue_free()

	_row_containers.clear()
	_row_name_labels.clear()
	_row_value_labels.clear()
	_row_left_buttons.clear()
	_row_right_buttons.clear()

	for i in range(_options.size()):
		var opt: Dictionary = _options[i]
		var is_action: bool = bool(opt.get("is_action", false))
		var is_disabled: bool = bool(opt.get("disabled", false))

		# Fila: PanelContainer para permitir background highlight
		var row_panel := PanelContainer.new()
		row_panel.name = "Row_%d" % i
		row_panel.custom_minimum_size = Vector2(640.0, 28.0)
		_table_vbox.add_child(row_panel)
		_row_containers.append(row_panel)

		var row_hbox := HBoxContainer.new()
		row_hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(row_hbox)

		# Columna 1: Título / Nombre de la opción (Izquierda, ancho fijo proporcional)
		var name_lbl := Label.new()
		name_lbl.name = "Label_Name_%d" % i
		name_lbl.text = "   " + str(opt.get("title", ""))
		name_lbl.custom_minimum_size = Vector2(250.0, 0.0)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row_hbox.add_child(name_lbl)
		_row_name_labels.append(name_lbl)

		# Divisor Vertical
		var v_sep := VSeparator.new()
		v_sep.add_theme_color_override("separator_color", COLOR_DIVIDER)
		row_hbox.add_child(v_sep)

		# Columna 2: Carrusel Centrado con Flechas Alineadas (Opción B)
		var carousel_hbox := HBoxContainer.new()
		carousel_hbox.name = "Carousel_%d" % i
		carousel_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carousel_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		carousel_hbox.add_theme_constant_override("separation", 8)
		row_hbox.add_child(carousel_hbox)

		var btn_left := Button.new()
		btn_left.name = "Btn_Left_%d" % i
		btn_left.text = "◀"
		btn_left.flat = true
		btn_left.focus_mode = Control.FOCUS_NONE
		btn_left.visible = not is_action and not is_disabled
		var idx: int = i
		btn_left.pressed.connect(func() -> void:
			set_cursor_index(idx)
			if is_disabled:
				set_feedback_message("Esta opción no está disponible en este entorno.")
				return
			option_adjusted.emit(idx, -1)
		)
		carousel_hbox.add_child(btn_left)
		_row_left_buttons.append(btn_left)

		var val_lbl := Label.new()
		val_lbl.name = "Label_Value_%d" % i
		val_lbl.text = str(opt.get("value", ""))
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val_lbl.custom_minimum_size = Vector2(200.0, 0.0)
		carousel_hbox.add_child(val_lbl)
		_row_value_labels.append(val_lbl)

		var btn_right := Button.new()
		btn_right.name = "Btn_Right_%d" % i
		btn_right.text = "▶"
		btn_right.flat = true
		btn_right.focus_mode = Control.FOCUS_NONE
		btn_right.visible = not is_action and not is_disabled
		btn_right.pressed.connect(func() -> void:
			set_cursor_index(idx)
			if is_disabled:
				set_feedback_message("Esta opción no está disponible en este entorno.")
				return
			option_adjusted.emit(idx, 1)
		)
		carousel_hbox.add_child(btn_right)
		_row_right_buttons.append(btn_right)

		# Soporte para clic en la fila completa
		var row_click_btn := Button.new()
		row_click_btn.name = "ClickOverlay_%d" % i
		row_click_btn.flat = true
		row_click_btn.focus_mode = Control.FOCUS_NONE
		row_click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		row_click_btn.pressed.connect(func() -> void:
			set_cursor_index(idx)
			if is_disabled:
				set_feedback_message("Esta opción no está disponible en este entorno.")
				return
			option_activated.emit(idx)
		)
		row_panel.add_child(row_click_btn)

		# Línea horizontal divisoria entre filas (excepto la última)
		if i < _options.size() - 1:
			var h_sep := HSeparator.new()
			h_sep.add_theme_color_override("separator_color", COLOR_ROW_LINE)
			_table_vbox.add_child(h_sep)


func _refresh_row_selection() -> void:
	for i in range(_row_containers.size()):
		var panel: PanelContainer = _row_containers[i]
		var is_selected: bool = (i == _cursor_index)

		var style := StyleBoxFlat.new()
		if is_selected:
			style.bg_color = COLOR_ROW_SELECTED_BG
			style.border_width_left = 1
			style.border_width_top = 1
			style.border_width_right = 1
			style.border_width_bottom = 1
			style.border_color = COLOR_ROW_SELECTED_BORDER
			style.corner_radius_top_left = 4
			style.corner_radius_top_right = 4
			style.corner_radius_bottom_left = 4
			style.corner_radius_bottom_right = 4
			style.content_margin_top = 2.0
			style.content_margin_bottom = 2.0
		else:
			style.bg_color = COLOR_ROW_NORMAL_BG
			style.content_margin_top = 2.0
			style.content_margin_bottom = 2.0

		panel.add_theme_stylebox_override("panel", style)

		var is_disabled: bool = is_row_disabled(i)
		if i < _row_name_labels.size():
			if is_disabled:
				_row_name_labels[i].modulate = COLOR_TEXT_DISABLED_SELECTED if is_selected else COLOR_TEXT_DISABLED
			else:
				_row_name_labels[i].modulate = COLOR_TEXT_SELECTED if is_selected else COLOR_TEXT_NORMAL
		if i < _row_value_labels.size():
			if is_disabled:
				_row_value_labels[i].modulate = COLOR_TEXT_DISABLED_SELECTED if is_selected else COLOR_TEXT_DISABLED
			else:
				_row_value_labels[i].modulate = COLOR_TEXT_SELECTED if is_selected else COLOR_TEXT_NORMAL
		if i < _row_left_buttons.size():
			_row_left_buttons[i].modulate = COLOR_TEXT_SELECTED if is_selected else COLOR_TEXT_MUTED
		if i < _row_right_buttons.size():
			_row_right_buttons[i].modulate = COLOR_TEXT_SELECTED if is_selected else COLOR_TEXT_MUTED
