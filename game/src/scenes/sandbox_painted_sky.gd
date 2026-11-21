class_name SandboxPaintedSky
extends Node3D
## Escena sandbox interactiva para calibrar y previsualizar el cielo procedural de Painted Valley.
## Permite al usuario rotar la cámara 360°, mover la hora continua de 12.0h a 20.4h (puesta de sol),
## alternar entre presets y ajustar la cobertura y escala de las nubes cúmulo.

@onready var _camera: Camera3D = $CameraPivot/Camera3D
@onready var _pivot: Node3D = $CameraPivot
@onready var _sky_adapter: PaintedSkyAdapter = $WorldEnvironment

var _hud_layer: CanvasLayer
var _lbl_info: Label
var _lbl_time: Label
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_build_ui()
	_update_hud()


func _build_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "CanvasLayer"
	add_child(_hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_left = 24.0
	margin.offset_top = -140.0
	margin.offset_right = -24.0
	margin.offset_bottom = -16.0
	_hud_layer.add_child(margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.18, 0.90)
	style.border_color = Color(0.38, 0.50, 0.72, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18.0
	style.content_margin_top = 12.0
	style.content_margin_right = 18.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", style)
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "CIELO Y NUBES PROCEDURALES (Painted Valley)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	_lbl_time = Label.new()
	_lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_time)

	_lbl_info = Label.new()
	_lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lbl_info)

	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vbox.add_child(flow)

	_create_btn(flow, "[1] Noon (12h)", func(): _apply_preset(0))
	_create_btn(flow, "[2] Afternoon (16h)", func(): _apply_preset(1))
	_create_btn(flow, "[3] Golden (18.5h)", func(): _apply_preset(2))
	_create_btn(flow, "[4] Sunset (20.4h)", func(): _apply_preset(3))
	_create_btn(flow, "[←] -0.5h", func(): _adjust_hour(-0.5))
	_create_btn(flow, "[→] +0.5h", func(): _adjust_hour(0.5))
	_create_btn(flow, "[T] Torre Cumulus", func(): _set_view_tower())
	_create_btn(flow, "[M] Picos Alpinos", func(): _set_view_peaks())
	_create_btn(flow, "[W] Panorámica", func(): _set_view_wide())
	_create_btn(flow, "[H] Montañas On/Off", func(): _toggle_mountains())

	var btn_return := Button.new()
	btn_return.text = "[ESC] Volver al Selector"
	btn_return.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_return.pressed.connect(func(): get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn"))
	vbox.add_child(btn_return)


func _set_view_tower() -> void:
	if _pivot != null and _camera != null:
		_pivot.rotation = Vector3(deg_to_rad(12.0), deg_to_rad(-8.0), 0.0)
		_camera.fov = 60.0

func _set_view_peaks() -> void:
	if _pivot != null and _camera != null:
		_pivot.rotation = Vector3(deg_to_rad(5.0), deg_to_rad(8.0), 0.0)
		_camera.fov = 44.0

func _set_view_wide() -> void:
	if _pivot != null and _camera != null:
		_pivot.rotation = Vector3(deg_to_rad(7.0), deg_to_rad(0.0), 0.0)
		_camera.fov = 72.0

func _toggle_mountains() -> void:
	if _sky_adapter != null:
		_sky_adapter.show_mountains = not _sky_adapter.show_mountains

func hide_hud() -> void:
	if _hud_layer != null:
		_hud_layer.queue_free()
		_hud_layer = null
	for child in get_children():
		if child is CanvasLayer:
			child.queue_free()


func _create_btn(parent: Control, txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = event.pressed
			_last_mouse_pos = event.position
	elif event is InputEventMouseMotion and _is_dragging:
		var delta: Vector2 = event.position - _last_mouse_pos
		_last_mouse_pos = event.position
		if _pivot != null:
			_pivot.rotation.y -= delta.x * 0.005
			_pivot.rotation.x = clampf(_pivot.rotation.x - delta.y * 0.005, -1.2, 1.2)

	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_1: _apply_preset(0)
			KEY_2: _apply_preset(1)
			KEY_3: _apply_preset(2)
			KEY_4: _apply_preset(3)
			KEY_LEFT: _adjust_hour(-0.25)
			KEY_RIGHT: _adjust_hour(0.25)
			KEY_T: _set_view_tower()
			KEY_M: _set_view_peaks()
			KEY_W: _set_view_wide()
			KEY_H: _toggle_mountains()
			KEY_C:
				if event.shift_pressed: _adjust_coverage(-0.05)
				else: _adjust_coverage(0.05)
			KEY_ESCAPE:
				get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")


func _apply_preset(idx: int) -> void:
	if _sky_adapter != null:
		_sky_adapter.apply_preset(idx)
	_update_hud()


func _adjust_hour(delta: float) -> void:
	if _sky_adapter != null:
		_sky_adapter.hour = clampf(_sky_adapter.hour + delta, 12.0, 20.4)
	_update_hud()


func _adjust_coverage(delta: float) -> void:
	if _sky_adapter != null:
		_sky_adapter.cloud_coverage = clampf(_sky_adapter.cloud_coverage + delta, 0.1, 0.9)
	_update_hud()


func _update_hud() -> void:
	if _lbl_time == null or _lbl_info == null:
		return
	var h: float = _sky_adapter.hour if _sky_adapter != null else 12.0
	var cov: float = _sky_adapter.cloud_coverage if _sky_adapter != null else 0.52
	var elev: float = _sky_adapter.get_core().sun_elevation if _sky_adapter != null and _sky_adapter.get_core() != null else 50.0

	var h_int: int = int(h)
	var m_int: int = int((h - float(h_int)) * 60.0)
	var time_str: String = "%02d:%02d" % [h_int, m_int]

	_lbl_time.text = "Hora: %s (%.1f h) | Elevación Solar: %.1f° | Cobertura Nubes: %.2f" % [time_str, h, elev, cov]
	_lbl_info.text = "Arrastrar Ratón 360° | [← / →] Ajustar Hora Continua | [1-4] Presets | [C / Shift+C] Cobertura"
