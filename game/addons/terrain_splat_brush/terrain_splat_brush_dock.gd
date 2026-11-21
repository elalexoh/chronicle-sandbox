@tool
class_name TerrainSplatBrushDock
extends VBoxContainer
## Panel de control del pincel Splatmap en el editor de Godot.

signal paint_mode_toggled(active: bool)
signal brush_selected(brush_type: int)
signal radius_changed(value: float)
signal strength_changed(value: float)
signal hardness_changed(value: float)
signal save_requested()
signal clear_requested()

var _toggle_paint_btn: Button = null
var _status_label: Label = null
var _brush_buttons: Dictionary = {}
var _radius_label: Label = null
var _strength_label: Label = null
var _hardness_label: Label = null


func _init() -> void:
	name = "Pincel Mapa"
	custom_minimum_size = Vector2(210, 0)
	_build_ui()


func _build_ui() -> void:
	var title := Label.new()
	title.text = "Pincel de Zonas (Splatmap)"
	add_child(title)

	_toggle_paint_btn = Button.new()
	_toggle_paint_btn.text = "Modo Pincel: OFF"
	_toggle_paint_btn.toggle_mode = true
	_toggle_paint_btn.toggled.connect(_on_paint_toggled)
	add_child(_toggle_paint_btn)

	_status_label = Label.new()
	_status_label.text = "Selecciona o añade un\nGodotTerrainSplatSurface"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status_label)

	add_child(HSeparator.new())

	var brushes_title := Label.new()
	brushes_title.text = "Brochas:"
	add_child(brushes_title)

	var group := ButtonGroup.new()
	var brush_order: Array[int] = [
		TerrainBrushConfig.BrushType.GRASS,
		TerrainBrushConfig.BrushType.DIRT_ROAD,
		TerrainBrushConfig.BrushType.STONE_PATH,
		TerrainBrushConfig.BrushType.DRY_GRASS,
		TerrainBrushConfig.BrushType.SAND_SHORE,
	]
	for b_type: int in brush_order:
		var btn := Button.new()
		btn.text = TerrainBrushConfig.get_brush_label(b_type)
		btn.toggle_mode = true
		btn.button_group = group
		btn.modulate = TerrainBrushConfig.get_brush_preview_color(b_type).lightened(0.25)
		btn.pressed.connect(func() -> void: brush_selected.emit(b_type))
		if b_type == TerrainBrushConfig.BrushType.DIRT_ROAD:
			btn.button_pressed = true
		add_child(btn)
		_brush_buttons[b_type] = btn

	add_child(HSeparator.new())

	_radius_label = _add_slider_row(
		"Radio",
		TerrainBrushConfig.MIN_RADIUS,
		TerrainBrushConfig.MAX_RADIUS,
		0.1,
		TerrainBrushConfig.DEFAULT_RADIUS,
		func(v: float) -> void:
			if _radius_label != null:
				_radius_label.text = "Radio: %.1f m" % v
			radius_changed.emit(v)
	)
	_radius_label.text = "Radio: %.1f m" % TerrainBrushConfig.DEFAULT_RADIUS

	_strength_label = _add_slider_row(
		"Intensidad",
		0.05,
		1.0,
		0.05,
		TerrainBrushConfig.DEFAULT_STRENGTH,
		func(v: float) -> void:
			if _strength_label != null:
				_strength_label.text = "Intensidad: %d%%" % int(roundf(v * 100.0))
			strength_changed.emit(v)
	)
	_strength_label.text = "Intensidad: %d%%" % int(roundf(TerrainBrushConfig.DEFAULT_STRENGTH * 100.0))

	_hardness_label = _add_slider_row(
		"Dureza",
		0.0,
		0.95,
		0.05,
		TerrainBrushConfig.DEFAULT_HARDNESS,
		func(v: float) -> void:
			if _hardness_label != null:
				_hardness_label.text = "Dureza: %d%%" % int(roundf(v * 100.0))
			hardness_changed.emit(v)
	)
	_hardness_label.text = "Dureza: %d%%" % int(roundf(TerrainBrushConfig.DEFAULT_HARDNESS * 100.0))

	add_child(HSeparator.new())

	var save_btn := Button.new()
	save_btn.text = "Guardar Splatmap (.png)"
	save_btn.pressed.connect(func() -> void: save_requested.emit())
	add_child(save_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Limpiar Todo (Pasto)"
	clear_btn.pressed.connect(func() -> void: clear_requested.emit())
	add_child(clear_btn)


func _add_slider_row(
	label_prefix: String,
	min_val: float,
	max_val: float,
	step_val: float,
	initial_val: float,
	on_changed: Callable
) -> Label:
	var lbl := Label.new()
	lbl.text = "%s: %.2f" % [label_prefix, initial_val]
	add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step_val
	slider.value = initial_val
	slider.value_changed.connect(on_changed)
	add_child(slider)
	return lbl


func _on_paint_toggled(active: bool) -> void:
	_toggle_paint_btn.text = "Modo Pincel: ON" if active else "Modo Pincel: OFF"
	paint_mode_toggled.emit(active)


func set_surface_status(surface_name: String) -> void:
	if _status_label == null:
		return
	if surface_name.is_empty():
		_status_label.text = "Sin GodotTerrainSplatSurface en escena"
	else:
		_status_label.text = "Superficie: %s" % surface_name


func set_paint_mode_ui(active: bool) -> void:
	if _toggle_paint_btn != null and _toggle_paint_btn.button_pressed != active:
		_toggle_paint_btn.button_pressed = active
