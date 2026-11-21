class_name GodotPlayerHealthHud
extends CanvasLayer
## Barras Clásicas VIT (Naranja) y PH (Cian) en la Esquina Inferior Izquierda (Fiel a FFCC: Ring of Fates NDS).
## Agnóstico a la escena: se sincroniza automáticamente con ClavatStatsCore desde GodotPlayerController.

var _root: Control
var _vit_ph_box: Control
var _vit_label: Label
var _vit_bar: ColorRect
var _ph_label: Label
var _ph_bar: ColorRect

var _current_hp: int = 120
var _max_hp: int = 120
var _current_sp: int = 100
var _max_sp: int = 100
var _hp_ratio: float = 1.0
var _sp_ratio: float = 1.0


func _ready() -> void:
	layer = 12
	_ensure_ui()


func _ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "PlayerHealthHudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_vit_ph_box = Control.new()
	_vit_ph_box.name = "RofBottomLeftGauges"
	_vit_ph_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vit_ph_box.anchor_left = 0.0
	_vit_ph_box.anchor_top = 1.0
	_vit_ph_box.anchor_right = 0.0
	_vit_ph_box.anchor_bottom = 1.0
	_vit_ph_box.offset_left = 16.0
	_vit_ph_box.offset_top = -82.0
	_vit_ph_box.offset_right = 220.0
	_vit_ph_box.offset_bottom = -12.0
	_root.add_child(_vit_ph_box)

	_vit_label = Label.new()
	_vit_label.name = "VitLabel"
	_vit_label.text = "VIT     %d/%d" % [_current_hp, _max_hp]
	_vit_label.position = Vector2(0.0, 0.0)
	_vit_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_vit_label.add_theme_constant_override("outline_size", 6)
	_vit_ph_box.add_child(_vit_label)

	var vit_bg := ColorRect.new()
	vit_bg.position = Vector2(0.0, 22.0)
	vit_bg.size = Vector2(192.0, 10.0)
	vit_bg.color = Color(0.08, 0.08, 0.10, 0.95)
	_vit_ph_box.add_child(vit_bg)

	_vit_bar = ColorRect.new()
	_vit_bar.name = "VitBar"
	_vit_bar.position = Vector2(2.0, 24.0)
	_vit_bar.size = Vector2(188.0 * _hp_ratio, 6.0)
	_vit_bar.color = Color(1.0, 0.68, 0.12, 1.0)
	_vit_ph_box.add_child(_vit_bar)

	_ph_label = Label.new()
	_ph_label.name = "PhLabel"
	_ph_label.text = "PH      %d/%d" % [_current_sp, _max_sp]
	_ph_label.position = Vector2(0.0, 36.0)
	_ph_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_ph_label.add_theme_constant_override("outline_size", 6)
	_vit_ph_box.add_child(_ph_label)

	var ph_bg := ColorRect.new()
	ph_bg.position = Vector2(0.0, 58.0)
	ph_bg.size = Vector2(192.0, 10.0)
	ph_bg.color = Color(0.08, 0.08, 0.10, 0.95)
	_vit_ph_box.add_child(ph_bg)

	_ph_bar = ColorRect.new()
	_ph_bar.name = "PhBar"
	_ph_bar.position = Vector2(2.0, 60.0)
	_ph_bar.size = Vector2(188.0 * _sp_ratio, 6.0)
	_ph_bar.color = Color(0.12, 0.92, 0.96, 1.0)
	_vit_ph_box.add_child(_ph_bar)


func set_health(current_hp: int, max_hp: int) -> void:
	set_vitals(current_hp, max_hp, _current_sp, _max_sp)


func set_vitals(current_hp: int, max_hp: int, current_sp: int, max_sp: int) -> void:
	_ensure_ui()
	_max_hp = maxi(1, max_hp)
	_current_hp = clampi(current_hp, 0, _max_hp)
	_hp_ratio = float(_current_hp) / float(_max_hp)

	_max_sp = maxi(1, max_sp)
	_current_sp = clampi(current_sp, 0, _max_sp)
	_sp_ratio = float(_current_sp) / float(_max_sp)

	if _vit_label != null:
		_vit_label.text = "VIT     %d/%d" % [_current_hp, _max_hp]
	if _vit_bar != null:
		_vit_bar.size = Vector2(188.0 * clampf(_hp_ratio, 0.0, 1.0), 6.0)
	if _ph_label != null:
		_ph_label.text = "PH      %d/%d" % [_current_sp, _max_sp]
	if _ph_bar != null:
		_ph_bar.size = Vector2(188.0 * clampf(_sp_ratio, 0.0, 1.0), 6.0)


func get_health_ratio() -> float:
	return _hp_ratio


func get_sp_ratio() -> float:
	return _sp_ratio


func get_hp_label_text() -> String:
	return _vit_label.text if _vit_label != null else ""


func get_sp_label_text() -> String:
	return _ph_label.text if _ph_label != null else ""


func set_hud_visible(is_visible: bool) -> void:
	visible = is_visible
	if _root != null:
		_root.visible = is_visible
