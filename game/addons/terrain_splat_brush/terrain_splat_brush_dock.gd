@tool
class_name TerrainSplatBrushDock
extends HBoxContainer
## Panel inferior del editor para el pincel Splatmap y Follaje sobre Cyclops.

signal paint_mode_toggled(active: bool)
signal mode_switched(paint_mode: int)
signal brush_selected(brush_type: int)
signal foliage_preset_selected(preset_id: String)
signal eraser_toggled(active: bool)
signal radius_changed(value: float)
signal strength_changed(value: float)
signal hardness_changed(value: float)
signal spacing_changed(value: float)
signal normal_align_changed(value: float)
signal save_requested()
signal reproject_foliage_requested()
signal clear_requested()
signal grass_style_toggled(cozy_enabled: bool)

var _toggle_paint_btn: Button = null
var _eraser_btn: Button = null
var _grass_style_btn: Button = null
var _status_label: Label = null

var _mode_tex_btn: Button = null
var _mode_fol_btn: Button = null
var _texture_section: VBoxContainer = null
var _foliage_section: VBoxContainer = null
var _texture_sliders: VBoxContainer = null
var _foliage_sliders: VBoxContainer = null
var _reproject_btn: Button = null

var _brush_buttons: Dictionary = {}
var _foliage_buttons: Dictionary = {}

var _radius_label: Label = null
var _strength_label: Label = null
var _hardness_label: Label = null
var _spacing_label: Label = null
var _align_label: Label = null


func _init() -> void:
	name = "Pincel Cyclops"
	custom_minimum_size = Vector2(0, 155)
	add_theme_constant_override("separation", 14)
	_build_ui()


func _build_ui() -> void:
	# Columna 1: Control Principal y Modo
	var col_main := VBoxContainer.new()
	col_main.custom_minimum_size = Vector2(200, 0)
	add_child(col_main)

	_toggle_paint_btn = Button.new()
	_toggle_paint_btn.text = "Modo Pincel: OFF"
	_toggle_paint_btn.toggle_mode = true
	_toggle_paint_btn.toggled.connect(_on_paint_toggled)
	col_main.add_child(_toggle_paint_btn)

	var mode_row := HBoxContainer.new()
	var mode_group := ButtonGroup.new()
	_mode_tex_btn = Button.new()
	_mode_tex_btn.text = "Textura"
	_mode_tex_btn.toggle_mode = true
	_mode_tex_btn.button_group = mode_group
	_mode_tex_btn.button_pressed = true
	_mode_tex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_tex_btn.pressed.connect(func() -> void: _switch_mode_ui(TerrainBrushConfig.PaintMode.TEXTURE))
	mode_row.add_child(_mode_tex_btn)

	_mode_fol_btn = Button.new()
	_mode_fol_btn.text = "Follaje"
	_mode_fol_btn.toggle_mode = true
	_mode_fol_btn.button_group = mode_group
	_mode_fol_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_fol_btn.pressed.connect(func() -> void: _switch_mode_ui(TerrainBrushConfig.PaintMode.FOLIAGE))
	mode_row.add_child(_mode_fol_btn)
	col_main.add_child(mode_row)

	_eraser_btn = Button.new()
	_eraser_btn.text = "Goma de Borrar: OFF (Shift)"
	_eraser_btn.toggle_mode = true
	_eraser_btn.toggled.connect(func(active: bool) -> void:
		_eraser_btn.text = "Goma de Borrar: ON" if active else "Goma de Borrar: OFF (Shift)"
		eraser_toggled.emit(active)
	)
	col_main.add_child(_eraser_btn)

	_grass_style_btn = Button.new()
	_grass_style_btn.text = "Estilo Pasto: Cozy Toon"
	_grass_style_btn.toggle_mode = true
	_grass_style_btn.button_pressed = true
	_grass_style_btn.toggled.connect(func(cozy_on: bool) -> void:
		_grass_style_btn.text = "Estilo Pasto: Cozy Toon" if cozy_on else "Estilo Pasto: Legacy"
		grass_style_toggled.emit(cozy_on)
	)
	col_main.add_child(_grass_style_btn)

	_status_label = Label.new()
	_status_label.text = "Añade TerrainSplatManager / TerrainFoliageManager"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_main.add_child(_status_label)

	add_child(VSeparator.new())

	# Columna 2: Capas / Presets
	var col_palette := VBoxContainer.new()
	col_palette.custom_minimum_size = Vector2(220, 0)
	add_child(col_palette)

	_texture_section = VBoxContainer.new()
	var brushes_title := Label.new()
	brushes_title.text = "Capas de Superficie:"
	_texture_section.add_child(brushes_title)

	var tex_grid := GridContainer.new()
	tex_grid.columns = 2
	var tex_group := ButtonGroup.new()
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
		btn.button_group = tex_group
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.modulate = TerrainBrushConfig.get_brush_preview_color(b_type).lightened(0.25)
		btn.pressed.connect(func() -> void: brush_selected.emit(b_type))
		if b_type == TerrainBrushConfig.BrushType.DIRT_ROAD:
			btn.button_pressed = true
		tex_grid.add_child(btn)
		_brush_buttons[b_type] = btn
	_texture_section.add_child(tex_grid)
	col_palette.add_child(_texture_section)

	_foliage_section = VBoxContainer.new()
	_foliage_section.visible = false
	var fol_title := Label.new()
	fol_title.text = "Presets de Follaje:"
	_foliage_section.add_child(fol_title)

	var fol_group := ButtonGroup.new()
	var preset_ids: Array[String] = TerrainBrushConfig.get_foliage_preset_ids()
	for i: int in range(preset_ids.size()):
		var pid: String = preset_ids[i]
		var preset: Dictionary = TerrainBrushConfig.get_foliage_preset(pid)
		var btn := Button.new()
		btn.text = str(preset.get("label", pid))
		btn.toggle_mode = true
		btn.button_group = fol_group
		btn.modulate = (preset.get("preview_color", Color.WHITE) as Color).lightened(0.25)
		btn.pressed.connect(func() -> void: foliage_preset_selected.emit(pid))
		if i == 0:
			btn.button_pressed = true
		_foliage_section.add_child(btn)
		_foliage_buttons[pid] = btn
	col_palette.add_child(_foliage_section)

	add_child(VSeparator.new())

	# Columna 3: Parámetros de Brocha
	var col_params := VBoxContainer.new()
	col_params.custom_minimum_size = Vector2(210, 0)
	add_child(col_params)

	_radius_label = _add_slider_row_to(
		col_params,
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

	_texture_sliders = VBoxContainer.new()
	_strength_label = _add_slider_row_to(
		_texture_sliders,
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

	_hardness_label = _add_slider_row_to(
		_texture_sliders,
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
	col_params.add_child(_texture_sliders)

	_foliage_sliders = VBoxContainer.new()
	_foliage_sliders.visible = false
	_spacing_label = _add_slider_row_to(
		_foliage_sliders,
		"Espaciado",
		TerrainBrushConfig.MIN_FOLIAGE_SPACING,
		TerrainBrushConfig.MAX_FOLIAGE_SPACING,
		0.05,
		TerrainBrushConfig.DEFAULT_FOLIAGE_SPACING,
		func(v: float) -> void:
			if _spacing_label != null:
				_spacing_label.text = "Espaciado: %.2f m" % v
			spacing_changed.emit(v)
	)
	_spacing_label.text = "Espaciado: %.2f m" % TerrainBrushConfig.DEFAULT_FOLIAGE_SPACING

	_align_label = _add_slider_row_to(
		_foliage_sliders,
		"Alineación Normal",
		0.0,
		1.0,
		0.05,
		TerrainBrushConfig.DEFAULT_NORMAL_ALIGN,
		func(v: float) -> void:
			if _align_label != null:
				_align_label.text = "Alineación Normal: %d%%" % int(roundf(v * 100.0))
			normal_align_changed.emit(v)
	)
	_align_label.text = "Alineación Normal: %d%%" % int(roundf(TerrainBrushConfig.DEFAULT_NORMAL_ALIGN * 100.0))
	col_params.add_child(_foliage_sliders)

	add_child(VSeparator.new())

	# Columna 4: Acciones
	var col_actions := VBoxContainer.new()
	col_actions.custom_minimum_size = Vector2(180, 0)
	add_child(col_actions)

	_reproject_btn = Button.new()
	_reproject_btn.text = "Re-proyectar Follaje"
	_reproject_btn.visible = false
	_reproject_btn.pressed.connect(func() -> void: reproject_foliage_requested.emit())
	col_actions.add_child(_reproject_btn)

	var save_btn := Button.new()
	save_btn.text = "Guardar (.png / .tres)"
	save_btn.pressed.connect(func() -> void: save_requested.emit())
	col_actions.add_child(save_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Limpiar Todo"
	clear_btn.pressed.connect(func() -> void: clear_requested.emit())
	col_actions.add_child(clear_btn)


func _add_slider_row_to(
	parent: Container,
	label_prefix: String,
	min_val: float,
	max_val: float,
	step_val: float,
	initial_val: float,
	on_changed: Callable
) -> Label:
	var lbl := Label.new()
	lbl.text = "%s: %.2f" % [label_prefix, initial_val]
	parent.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step_val
	slider.value = initial_val
	slider.value_changed.connect(on_changed)
	parent.add_child(slider)
	return lbl


func _switch_mode_ui(mode: int) -> void:
	var is_tex: bool = (mode == TerrainBrushConfig.PaintMode.TEXTURE)
	if _texture_section != null:
		_texture_section.visible = is_tex
	if _texture_sliders != null:
		_texture_sliders.visible = is_tex
	if _foliage_section != null:
		_foliage_section.visible = not is_tex
	if _foliage_sliders != null:
		_foliage_sliders.visible = not is_tex
	if _reproject_btn != null:
		_reproject_btn.visible = not is_tex
	mode_switched.emit(mode)


func _on_paint_toggled(active: bool) -> void:
	_toggle_paint_btn.text = "Modo Pincel: ON" if active else "Modo Pincel: OFF"
	paint_mode_toggled.emit(active)


func set_surface_status(status_text: String) -> void:
	if _status_label == null:
		return
	if status_text.is_empty():
		_status_label.text = "Sin Managers en escena"
	else:
		_status_label.text = status_text


func set_paint_mode_ui(active: bool) -> void:
	if _toggle_paint_btn != null and _toggle_paint_btn.button_pressed != active:
		_toggle_paint_btn.button_pressed = active


func set_grass_style_enabled(cozy_enabled: bool) -> void:
	if _grass_style_btn == null:
		return
	_grass_style_btn.set_block_signals(true)
	_grass_style_btn.button_pressed = cozy_enabled
	_grass_style_btn.text = "Estilo Pasto: Cozy Toon" if cozy_enabled else "Estilo Pasto: Legacy"
	_grass_style_btn.set_block_signals(false)
