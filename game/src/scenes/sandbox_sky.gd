class_name SandboxSky
extends Node3D
## Escena sandbox interactiva para calibrar y previsualizar el cielo de GodotSkys y nubes.
## Permite al usuario rotar la cámara 360°, probar los 7 tipos de nubes, regular densidad,
## velocidad de viento y alternar entre los presets de Painted Valley.

@onready var _camera: Camera3D = $CameraPivot/Camera3D
@onready var _pivot: Node3D = $CameraPivot
@onready var _sky_adapter: GodotSkyAdapter = $WorldEnvironment

var _lbl_info: Label
var _lbl_preset: Label
var _current_preset_idx: int = 0
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_build_ui()
	_update_hud()


func _build_ui() -> void:
	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	margin.offset_left = 24.0
	margin.offset_top = 18.0
	margin.offset_right = -24.0
	hud_layer.add_child(margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.88)
	style.border_color = Color(0.35, 0.42, 0.58, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16.0
	style.content_margin_top = 12.0
	style.content_margin_right = 16.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", style)
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "SANDBOX DE CIELO Y NUBES (GodotSkys)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	_lbl_preset = Label.new()
	_lbl_preset.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_preset)

	_lbl_info = Label.new()
	_lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lbl_info)

	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vbox.add_child(flow)

	_create_btn(flow, "[1] Noon", func(): _apply_preset(0))
	_create_btn(flow, "[2] Afternoon", func(): _apply_preset(1))
	_create_btn(flow, "[3] Golden", func(): _apply_preset(2))
	_create_btn(flow, "[4] Sunset", func(): _apply_preset(3))
	_create_btn(flow, "[C] Nubes (+)", func(): _cycle_cloud(1))
	_create_btn(flow, "[D] Densidad (+)", func(): _adjust_density(0.1))
	_create_btn(flow, "[Shift+D] Densidad (-)", func(): _adjust_density(-0.1))

	var btn_return := Button.new()
	btn_return.text = "[ESC] Volver al Selector"
	btn_return.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_return.pressed.connect(func(): get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn"))
	vbox.add_child(btn_return)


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
			KEY_C: _cycle_cloud(1)
			KEY_D:
				if event.shift_pressed: _adjust_density(-0.1)
				else: _adjust_density(0.1)
			KEY_ESCAPE:
				get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")


func _apply_preset(idx: int) -> void:
	_current_preset_idx = idx
	if _sky_adapter != null:
		_sky_adapter.apply_preset(idx)
	_update_hud()


func _cycle_cloud(delta: int) -> void:
	if _sky_adapter != null:
		var cur: int = _sky_adapter.cloud_preset_index
		var nxt: int = posmod(cur - 1 + delta, 7) + 1
		_sky_adapter.cloud_preset_index = nxt
	_update_hud()


func _adjust_density(delta: float) -> void:
	if _sky_adapter != null:
		_sky_adapter.cloud_density = clampf(_sky_adapter.cloud_density + delta, 0.1, 1.8)
	_update_hud()


func _update_hud() -> void:
	var names: Array[String] = ["Noon (Mediodía)", "Afternoon (Tarde)", "Golden Hour (Dorada)", "Sunset (Puesta de Sol)"]
	var p_name: String = names[_current_preset_idx] if _current_preset_idx < names.size() else "Custom"
	var cloud_idx: int = _sky_adapter.cloud_preset_index if _sky_adapter != null else 1
	var density: float = _sky_adapter.cloud_density if _sky_adapter != null else 0.7

	_lbl_preset.text = "Preset Activo: %s | Nube: clouds_%02d.tres | Densidad: %.2f" % [p_name, cloud_idx, density]
	_lbl_info.text = "Click Izq + Arrastrar para rotar cámara 360° | [1-4] Presets | [C] Cambiar Nube | [D / Shift+D] Densidad"
