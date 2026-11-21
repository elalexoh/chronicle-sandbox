class_name SandboxTransitions
extends Control
## Escena de prueba y calibración interactiva para las transiciones modulares de pantalla.
## Permite al Game Designer y desarrollador probar en vivo los 4 presets canónicos
## (Fade Negro, Horizontal Wipe, Iris Circular y Cortinilla Rombo) con teclado o gamepad.

var _transition_adapter: GodotScreenTransitionAdapter

var _lbl_status: Label
var _lbl_duration: Label
var _preview_canvas: Control
var _bg_stage_a: ColorRect
var _bg_stage_b: ColorRect
var _current_stage_idx: int = 0

var _custom_duration: float = 0.35


func _ready() -> void:
	if has_node("TransitionAdapter"):
		_transition_adapter = get_node("TransitionAdapter") as GodotScreenTransitionAdapter
	else:
		_transition_adapter = GodotScreenTransitionAdapter.new()
		add_child(_transition_adapter)

	_build_ui()
	_update_stage_view()


func _build_ui() -> void:
	# Lienzo de fondo que alterna de color para notar el cambio de escena/stage
	_preview_canvas = Control.new()
	_preview_canvas.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_preview_canvas)

	_bg_stage_a = ColorRect.new()
	_bg_stage_a.set_anchors_preset(PRESET_FULL_RECT)
	_bg_stage_a.color = Color(0.12, 0.22, 0.28, 1.0)
	_preview_canvas.add_child(_bg_stage_a)

	_bg_stage_b = ColorRect.new()
	_bg_stage_b.set_anchors_preset(PRESET_FULL_RECT)
	_bg_stage_b.color = Color(0.28, 0.16, 0.12, 1.0)
	_bg_stage_b.visible = false
	_preview_canvas.add_child(_bg_stage_b)

	# Panel frontal con información y botones con anclaje superior ancho adaptable
	var margin_container := MarginContainer.new()
	margin_container.set_anchors_preset(PRESET_TOP_WIDE)
	margin_container.offset_left = 32.0
	margin_container.offset_top = 20.0
	margin_container.offset_right = -32.0
	add_child(margin_container)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.10, 0.15, 0.88)
	panel_style.border_color = Color(0.35, 0.42, 0.55, 0.9)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", panel_style)
	margin_container.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "SANDBOX DE TRANSICIONES MODULARES (Retro DS)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	_lbl_status = Label.new()
	_lbl_status.text = "Estado: IDLE | Escena Simulada: Stage A"
	_lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lbl_status)

	_lbl_duration = Label.new()
	_lbl_duration.text = "Duración Fade: 0.35s | [↑/↓] Ajustar Duración"
	_lbl_duration.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_duration)

	# HFlowContainer permite que los botones se adapten a 1 o más filas según la resolución
	var flow_btns := HFlowContainer.new()
	flow_btns.alignment = FlowContainer.ALIGNMENT_CENTER
	flow_btns.add_theme_constant_override("h_separation", 8)
	flow_btns.add_theme_constant_override("v_separation", 6)
	vbox.add_child(flow_btns)

	_create_button(flow_btns, "[1] Fade", func() -> void: trigger_preset(ScreenTransitionCore.Preset.FADE_BLACK))
	_create_button(flow_btns, "[2] Wipe Horiz", func() -> void: trigger_preset(ScreenTransitionCore.Preset.HORIZONTAL_WIPE))
	_create_button(flow_btns, "[3] Wipe Diag", func() -> void: trigger_preset(ScreenTransitionCore.Preset.DIAGONAL_WIPE))
	_create_button(flow_btns, "[4] Iris Radial", func() -> void: trigger_preset(ScreenTransitionCore.Preset.CIRCLE_IRIS))
	_create_button(flow_btns, "[5] Rombo DS", func() -> void: trigger_preset(ScreenTransitionCore.Preset.DIAMOND_WIPE))
	_create_button(flow_btns, "[6] Disolver Ruido", func() -> void: trigger_preset(ScreenTransitionCore.Preset.NOISE_DISSOLVE))

	var btn_return := Button.new()
	btn_return.text = "[ESC] Volver al Menú"
	btn_return.size_flags_horizontal = SIZE_SHRINK_CENTER
	btn_return.pressed.connect(_return_to_boot_selector)
	vbox.add_child(btn_return)


func _create_button(parent: Control, btn_text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = btn_text
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_1:
				trigger_preset(ScreenTransitionCore.Preset.FADE_BLACK)
			KEY_2:
				trigger_preset(ScreenTransitionCore.Preset.HORIZONTAL_WIPE)
			KEY_3:
				trigger_preset(ScreenTransitionCore.Preset.DIAGONAL_WIPE)
			KEY_4:
				trigger_preset(ScreenTransitionCore.Preset.CIRCLE_IRIS)
			KEY_5:
				trigger_preset(ScreenTransitionCore.Preset.DIAMOND_WIPE)
			KEY_6:
				trigger_preset(ScreenTransitionCore.Preset.NOISE_DISSOLVE)
			KEY_UP:
				_adjust_duration(0.05)
			KEY_DOWN:
				_adjust_duration(-0.05)
			KEY_ESCAPE:
				_return_to_boot_selector()


func _adjust_duration(delta: float) -> void:
	_custom_duration = clampf(_custom_duration + delta, 0.1, 1.5)
	if _transition_adapter != null:
		_transition_adapter.fade_out_duration = _custom_duration
		_transition_adapter.fade_in_duration = _custom_duration
	_lbl_duration.text = "Duración Fade: %.2fs | [↑/↓] Ajustar Duración" % _custom_duration


func trigger_preset(preset: int) -> void:
	if _transition_adapter == null or _transition_adapter.is_input_blocked():
		return

	var preset_name: String = "Fade Negro"
	match preset:
		ScreenTransitionCore.Preset.HORIZONTAL_WIPE: preset_name = "Horizontal Wipe"
		ScreenTransitionCore.Preset.DIAGONAL_WIPE: preset_name = "Diagonal Wipe"
		ScreenTransitionCore.Preset.CIRCLE_IRIS: preset_name = "Iris Radial"
		ScreenTransitionCore.Preset.DIAMOND_WIPE: preset_name = "Rombo DS"
		ScreenTransitionCore.Preset.NOISE_DISSOLVE: preset_name = "Disolver Ruido"

	_lbl_status.text = "Ejecutando: %s..." % preset_name

	_transition_adapter.transition_action(func() -> void:
		_current_stage_idx = 1 if _current_stage_idx == 0 else 0
		_update_stage_view()
	, preset)


func _update_stage_view() -> void:
	_bg_stage_a.visible = (_current_stage_idx == 0)
	_bg_stage_b.visible = (_current_stage_idx == 1)
	var stage_name: String = "Stage A (Bosque Azul)" if _current_stage_idx == 0 else "Stage B (Cueva Rojiza)"
	_lbl_status.text = "Estado: IDLE | Escena Simulada: %s" % stage_name


func _return_to_boot_selector() -> void:
	if _transition_adapter != null:
		_transition_adapter.transition_to_scene("res://src/scenes/boot_selector.tscn", ScreenTransitionCore.Preset.FADE_BLACK)
	else:
		get_tree().change_scene_to_file("res://src/scenes/boot_selector.tscn")
