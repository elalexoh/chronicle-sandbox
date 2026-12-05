class_name GodotRoguelikeLevelUpUI
extends CanvasLayer
## Modal de subida de nivel estilo Vampire Survivors: ofrece 1 de 3 mejoras aleatorias.

signal upgrade_selected(choice_id: String)

var _panel: PanelContainer
var _cards_hbox: HBoxContainer


func _ready() -> void:
	layer = 35
	visible = false
	_build_ui()


func open_choices(new_level: int, choices: Array[Dictionary]) -> void:
	if _cards_hbox == null:
		return
	for c in _cards_hbox.get_children():
		c.queue_free()

	for ch in choices:
		var cid: String = str(ch.get("id", ""))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 140)
		btn.text = "%s\n\n%s" % [str(ch.get("title", "Mejora")), str(ch.get("desc", ""))]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void:
			visible = false
			upgrade_selected.emit(cid)
		)
		_cards_hbox.add_child(btn)

	var title_lbl := _panel.find_child("TitleLabel", true, false) as Label
	if title_lbl != null:
		title_lbl.text = "¡NIVEL %d! Elige 1 mejora de hechizo" % new_level
	visible = true


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.04, 0.08, 0.72)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(600, 240)
	center.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = "¡SUBIDA DE NIVEL! Elige 1 mejora"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_cards_hbox = HBoxContainer.new()
	_cards_hbox.add_theme_constant_override("separation", 12)
	_cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_cards_hbox)
