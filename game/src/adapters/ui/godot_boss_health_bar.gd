class_name GodotBossHealthBar
extends CanvasLayer
## Barra de vida de Jefe estilo Final Fantasy Crystal Chronicles (HUD top-center).
## Marco oscuro con gemas ámbar laterales, pista gris para vida perdida y relleno rojo carmesí.

class _FFCCBarCanvas extends Control:
	var ratio: float = 1.0

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 24.0 or h <= 6.0:
			return

		var cap_r: float = h * 0.55
		var track_x: float = cap_r
		var track_w: float = w - (cap_r * 2.0)
		var bar_h: float = h * 0.62
		var bar_y: float = (h - bar_h) * 0.5

		# Marco exterior oscuro
		draw_rect(Rect2(track_x - 2.0, bar_y - 2.0, track_w + 4.0, bar_h + 4.0), Color(0.08, 0.07, 0.09, 0.96), true)
		draw_rect(Rect2(track_x - 1.0, bar_y - 1.0, track_w + 2.0, bar_h + 2.0), Color(0.24, 0.21, 0.26, 1.0), true)

		# Pista gris de vida perdida
		draw_rect(Rect2(track_x, bar_y, track_w, bar_h), Color(0.45, 0.45, 0.48, 0.95), true)

		# Relleno rojo carmesí proporcional a HP
		var clamped_ratio: float = clampf(ratio, 0.0, 1.0)
		if clamped_ratio > 0.0:
			var fill_w: float = track_w * clamped_ratio
			draw_rect(Rect2(track_x, bar_y, fill_w, bar_h), Color(0.82, 0.08, 0.14, 1.0), true)
			draw_rect(Rect2(track_x, bar_y, fill_w, maxf(1.0, bar_h * 0.28)), Color(0.96, 0.24, 0.28, 1.0), true)

		# Remates laterales tipo ojo/gema ámbar FFCC
		_draw_end_gem(Vector2(cap_r, h * 0.5), cap_r)
		_draw_end_gem(Vector2(w - cap_r, h * 0.5), cap_r)

	func _draw_end_gem(center: Vector2, radius: float) -> void:
		var outer := PackedVector2Array([
			center + Vector2(-radius * 1.15, 0.0),
			center + Vector2(0.0, -radius * 0.85),
			center + Vector2(radius * 1.15, 0.0),
			center + Vector2(0.0, radius * 0.85),
		])
		draw_colored_polygon(outer, Color(0.11, 0.09, 0.12, 1.0))

		var gem_r: float = radius * 0.48
		draw_circle(center, gem_r, Color(0.86, 0.46, 0.12, 1.0))
		draw_circle(center + Vector2(-gem_r * 0.22, -gem_r * 0.22), gem_r * 0.35, Color(1.0, 0.82, 0.36, 1.0))


var _root_control: Control
var _bar_canvas: _FFCCBarCanvas
var _hp_label: Label
var _current_hp: int = 100
var _max_hp: int = 100
var _ratio: float = 1.0
var _show_hp_numbers: bool = true


func _ready() -> void:
	layer = 10
	_ensure_ui()


func _ensure_ui() -> void:
	if _root_control != null:
		return
	_root_control = Control.new()
	_root_control.name = "BossHealthBarRoot"
	_root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_control)

	_bar_canvas = _FFCCBarCanvas.new()
	_bar_canvas.name = "FFCCBossBar"
	_bar_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_canvas.anchor_left = 0.5
	_bar_canvas.anchor_right = 0.5
	_bar_canvas.anchor_top = 0.0
	_bar_canvas.anchor_bottom = 0.0
	_bar_canvas.offset_left = -180.0
	_bar_canvas.offset_right = 180.0
	_bar_canvas.offset_top = 18.0
	_bar_canvas.offset_bottom = 36.0
	_bar_canvas.ratio = _ratio
	_root_control.add_child(_bar_canvas)

	_hp_label = Label.new()
	_hp_label.name = "BossHPLabel"
	_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_label.anchor_left = 0.5
	_hp_label.anchor_right = 0.5
	_hp_label.anchor_top = 0.0
	_hp_label.anchor_bottom = 0.0
	_hp_label.offset_left = -100.0
	_hp_label.offset_right = 100.0
	_hp_label.offset_top = 37.0
	_hp_label.offset_bottom = 57.0
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.90, 0.95))
	_hp_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 0.95))
	_hp_label.add_theme_constant_override("outline_size", 3)
	_hp_label.visible = _show_hp_numbers
	_hp_label.text = "%d / %d" % [_current_hp, _max_hp]
	_root_control.add_child(_hp_label)


func set_health(current_hp: int, max_hp: int) -> void:
	_ensure_ui()
	_max_hp = maxi(1, max_hp)
	_current_hp = clampi(current_hp, 0, _max_hp)
	_ratio = float(_current_hp) / float(_max_hp)
	if _bar_canvas != null:
		_bar_canvas.ratio = _ratio
		_bar_canvas.queue_redraw()
	if _hp_label != null:
		_hp_label.text = "%d / %d" % [_current_hp, _max_hp]
		_hp_label.visible = _show_hp_numbers


func set_show_hp_numbers(enabled: bool) -> void:
	_show_hp_numbers = enabled
	if _hp_label != null:
		_hp_label.visible = _show_hp_numbers


func get_hp_label_text() -> String:
	return _hp_label.text if _hp_label != null else ""


func get_health_ratio() -> float:
	return _ratio


func set_bar_visible(bar_visible: bool) -> void:
	visible = bar_visible
	if _root_control != null:
		_root_control.visible = bar_visible


func is_bar_visible() -> bool:
	return visible
