class_name GodotMagicWizardUI
extends CanvasLayer
## Menú modal de 2 pestañas del NPC Mago para configurar el Modo de Casteo,
## mezclar/reordenar cartas del mazo (SpellDeckTuning) y controlar las oleadas.

signal config_changed()
signal instant_cast_toggled(enabled: bool)
signal start_wave_requested()
signal reset_waves_requested()
signal ui_closed()

var _tuning: SpellDeckTuning
var _instant_cast_enabled: bool = false

var _backdrop: ColorRect
var _panel: PanelContainer
var _instant_check: CheckButton
var _cards_container: VBoxContainer
var _dmg_slider: HSlider
var _dmg_val_label: Label
var _spread_slider: HSlider
var _spread_val_label: Label
var _multi_slider: HSlider
var _multi_val_label: Label


func _ready() -> void:
	layer = 30
	visible = false
	_build_ui()


func open_with_state(tuning: SpellDeckTuning, instant_cast: bool) -> void:
	_tuning = tuning
	_instant_cast_enabled = instant_cast
	if _instant_check != null:
		_instant_check.button_pressed = _instant_cast_enabled
	_sync_sliders_from_tuning()
	_rebuild_cards_list()
	visible = true


func close_ui() -> void:
	if not visible:
		return
	visible = false
	ui_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.04, 0.05, 0.09, 0.65)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 420)
	center.add_child(_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(root_vbox)

	var title := Label.new()
	title.text = "Mago Alquimista — Configuración de Hechizos y Arena"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vbox.add_child(title)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	## Pestaña 1: Modo de Casteo y Oleadas
	var tab1 := VBoxContainer.new()
	tab1.name = "Modo & Oleadas"
	tab1.add_theme_constant_override("separation", 12)
	tabs.add_child(tab1)

	_instant_check = CheckButton.new()
	_instant_check.text = "Casteo Libre Instantáneo (sin detenerse ni bloquearse, funciona saltando)"
	_instant_check.toggled.connect(func(pressed: bool) -> void:
		_instant_cast_enabled = pressed
		instant_cast_toggled.emit(pressed)
	)
	tab1.add_child(_instant_check)

	var hint_lbl := Label.new()
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.text = "• Desactivado: Mantén [Y] para apuntar con el anillo en el suelo.\n• Activado: Pulsa [Y] o [A] (sin arma) para disparar al instante mientras corres o saltas."
	tab1.add_child(hint_lbl)

	var wave_hbox := HBoxContainer.new()
	wave_hbox.add_theme_constant_override("separation", 10)
	tab1.add_child(wave_hbox)

	var btn_start_wave := Button.new()
	btn_start_wave.text = "Iniciar / Siguiente Oleada"
	btn_start_wave.pressed.connect(func() -> void:
		start_wave_requested.emit()
		close_ui()
	)
	wave_hbox.add_child(btn_start_wave)

	var btn_reset_wave := Button.new()
	btn_reset_wave.text = "Reiniciar Oleadas"
	btn_reset_wave.pressed.connect(func() -> void:
		reset_waves_requested.emit()
	)
	wave_hbox.add_child(btn_reset_wave)

	## Pestaña 2: Mezclador de Cartas y Propiedades
	var tab2 := VBoxContainer.new()
	tab2.name = "Mezclador de Hechizos"
	tab2.add_theme_constant_override("separation", 8)
	tabs.add_child(tab2)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 175)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab2.add_child(scroll)

	_cards_container = VBoxContainer.new()
	_cards_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_cards_container)

	_dmg_slider = _add_slider_row(tab2, "Multiplicador Daño:", 0.5, 4.0, 0.25)
	_dmg_val_label = _dmg_slider.get_meta("val_label") as Label
	_dmg_slider.value_changed.connect(func(v: float) -> void:
		if _tuning != null:
			_tuning.damage_multiplier = v
		_dmg_val_label.text = "%.2fx" % v
		config_changed.emit()
	)

	_spread_slider = _add_slider_row(tab2, "Multiplicador Dispersión:", 0.0, 2.5, 0.25)
	_spread_val_label = _spread_slider.get_meta("val_label") as Label
	_spread_slider.value_changed.connect(func(v: float) -> void:
		if _tuning != null:
			_tuning.spread_multiplier = v
		_spread_val_label.text = "%.2fx" % v
		config_changed.emit()
	)

	_multi_slider = _add_slider_row(tab2, "Multicast Adicional:", 0.0, 3.0, 1.0)
	_multi_val_label = _multi_slider.get_meta("val_label") as Label
	_multi_slider.value_changed.connect(func(v: float) -> void:
		if _tuning != null:
			_tuning.multicast_bonus = int(v)
		_multi_val_label.text = "+%d" % int(v)
		config_changed.emit()
	)

	var btn_close := Button.new()
	btn_close.text = "Cerrar [Esc]"
	btn_close.pressed.connect(close_ui)
	root_vbox.add_child(btn_close)


func _add_slider_row(
	parent: Control,
	label_text: String,
	min_v: float,
	max_v: float,
	step_v: float
) -> HSlider:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(56, 0)
	row.add_child(val_lbl)
	slider.set_meta("val_label", val_lbl)
	return slider


func _sync_sliders_from_tuning() -> void:
	if _tuning == null:
		return
	_dmg_slider.set_value_no_signal(_tuning.damage_multiplier)
	_dmg_val_label.text = "%.2fx" % _tuning.damage_multiplier
	_spread_slider.set_value_no_signal(_tuning.spread_multiplier)
	_spread_val_label.text = "%.2fx" % _tuning.spread_multiplier
	_multi_slider.set_value_no_signal(float(_tuning.multicast_bonus))
	_multi_val_label.text = "+%d" % _tuning.multicast_bonus


func _rebuild_cards_list() -> void:
	if _cards_container == null or _tuning == null:
		return
	for child in _cards_container.get_children():
		child.queue_free()

	var cards: Array[SpellCard] = _tuning.get_cards()
	for i in range(cards.size()):
		var card: SpellCard = cards[i]
		var row := HBoxContainer.new()
		_cards_container.add_child(row)

		var chk := CheckBox.new()
		chk.button_pressed = _tuning.is_card_enabled(i)
		chk.text = "%d. %s" % [i + 1, card.card_name]
		chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		chk.toggled.connect(func(on: bool) -> void:
			_tuning.set_card_enabled(idx, on)
			config_changed.emit()
		)
		row.add_child(chk)

		var btn_up := Button.new()
		btn_up.text = "↑"
		btn_up.disabled = (i == 0)
		btn_up.pressed.connect(func() -> void:
			_tuning.move_card(idx, idx - 1)
			_rebuild_cards_list()
			config_changed.emit()
		)
		row.add_child(btn_up)

		var btn_down := Button.new()
		btn_down.text = "↓"
		btn_down.disabled = (i == cards.size() - 1)
		btn_down.pressed.connect(func() -> void:
			_tuning.move_card(idx, idx + 1)
			_rebuild_cards_list()
			config_changed.emit()
		)
		row.add_child(btn_down)
