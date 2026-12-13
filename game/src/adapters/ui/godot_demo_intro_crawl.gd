@tool
class_name GodotDemoIntroCrawl
extends Control
## Adaptador @tool Editor-First para la pantalla de introducción narrativa (Intro Crawl).
## Muestra el texto desplazándose suavemente desde la parte inferior hacia arriba sobre
## fondo oscuro degradado, con BGM suave y botón/atajo para saltar hacia el Stage 1.

@export_group("Texto y Ritmo")
@export_multiline var intro_text: String = DemoIntroCrawlCore.DEFAULT_INTRO_TEXT:
	set(value):
		intro_text = value
		_refresh_text()
@export_range(5.0, 45.0, 0.5) var scroll_duration_sec: float = 19.0
@export_range(0.0, 5.0, 0.2) var end_hold_sec: float = 1.6

@export_group("Fondo Degradado")
@export var gradient_top_color: Color = Color(0.02, 0.03, 0.06, 1.0):
	set(value):
		gradient_top_color = value
		_refresh_gradient()
@export var gradient_bottom_color: Color = Color(0.07, 0.10, 0.17, 1.0):
	set(value):
		gradient_bottom_color = value
		_refresh_gradient()

@export_group("Flujo y Audio")
@export var target_level_scene: String = "res://levels/poc_dungeon/poc_dungeon_level.tscn"
@export var intro_bgm_id: String = "bgm_dungeon"
@export_range(0.0, 1.0, 0.05) var bgm_volume_multiplier: float = 0.35

var _core: DemoIntroCrawlCore = null
var _bg_rect: TextureRect = null
var _gradient_tex: GradientTexture2D = null
var _clip_container: Control = null
var _text_label: Label = null
var _skip_button: Button = null
var _audio_adapter: GodotAudioAdapter = null
var _audio_director: AudioDirectorCore = null
var _screen_transition: GodotScreenTransitionAdapter = null
var _input_device: InputDeviceCore = InputDeviceCore.get_shared()
var _is_transitioning: bool = false


func _ready() -> void:
	_core = DemoIntroCrawlCore.new(scroll_duration_sec, end_hold_sec, intro_text)
	_build_ui()
	_refresh_gradient()
	_refresh_text()

	if Engine.is_editor_hint():
		return

	_setup_audio()
	_setup_transition()
	if not _input_device.device_changed.is_connected(_on_device_changed):
		_input_device.device_changed.connect(_on_device_changed)
	_update_skip_label()
	_update_text_position()


func get_core() -> DemoIntroCrawlCore:
	if _core == null:
		_core = DemoIntroCrawlCore.new(scroll_duration_sec, end_hold_sec, intro_text)
	return _core


func _build_ui() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_bg_rect = get_node_or_null("BackgroundGradient") as TextureRect
	if _bg_rect == null:
		_bg_rect = TextureRect.new()
		_bg_rect.name = "BackgroundGradient"
		_bg_rect.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg_rect)

	_clip_container = get_node_or_null("CrawlClipArea") as Control
	if _clip_container == null:
		_clip_container = Control.new()
		_clip_container.name = "CrawlClipArea"
		_clip_container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_clip_container.offset_top = 48.0
		_clip_container.offset_bottom = -64.0
		_clip_container.clip_contents = true
		_clip_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clip_container)

	_text_label = _clip_container.get_node_or_null("CrawlTextLabel") as Label
	if _text_label == null:
		_text_label = Label.new()
		_text_label.name = "CrawlTextLabel"
		_text_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_text_label.offset_left = 120.0
		_text_label.offset_right = -120.0
		_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_text_label.add_theme_font_size_override("font_size", 24)
		_text_label.add_theme_constant_override("line_spacing", 10)
		_text_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.84, 1.0))
		_text_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.92))
		_text_label.add_theme_constant_override("outline_size", 4)
		_clip_container.add_child(_text_label)

	_skip_button = get_node_or_null("SkipIntroButton") as Button
	if _skip_button == null:
		_skip_button = Button.new()
		_skip_button.name = "SkipIntroButton"
		_skip_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_skip_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_skip_button.offset_left = -220.0
		_skip_button.offset_top = -52.0
		_skip_button.offset_right = -20.0
		_skip_button.offset_bottom = -16.0
		_skip_button.add_theme_font_size_override("font_size", 15)
		add_child(_skip_button)
	if not Engine.is_editor_hint() and not _skip_button.pressed.is_connected(_on_skip_pressed):
		_skip_button.pressed.connect(_on_skip_pressed)


func _refresh_gradient() -> void:
	if _bg_rect == null:
		return
	if _gradient_tex == null:
		_gradient_tex = GradientTexture2D.new()
		_gradient_tex.width = 64
		_gradient_tex.height = 256
		_gradient_tex.fill = GradientTexture2D.FILL_LINEAR
		_gradient_tex.fill_from = Vector2(0.5, 0.0)
		_gradient_tex.fill_to = Vector2(0.5, 1.0)
	var grad := Gradient.new()
	grad.set_color(0, gradient_top_color)
	grad.set_color(1, gradient_bottom_color)
	_gradient_tex.gradient = grad
	_bg_rect.texture = _gradient_tex


func _refresh_text() -> void:
	if _text_label != null:
		_text_label.text = intro_text if intro_text.strip_edges() != "" else DemoIntroCrawlCore.DEFAULT_INTRO_TEXT


func _setup_audio() -> void:
	_audio_adapter = GodotAudioAdapter.new()
	_audio_adapter.name = "GodotAudioAdapter"
	add_child(_audio_adapter)
	_audio_director = AudioDirectorCore.new(_audio_adapter.get_port())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_MASTER, PlayerSessionCore.get_master_volume_pct())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_SFX, PlayerSessionCore.get_sfx_volume_pct())
	var low_bgm_pct: int = clampi(int(roundf(float(PlayerSessionCore.get_bgm_volume_pct()) * bgm_volume_multiplier)), 0, 100)
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_BGM, low_bgm_pct)
	if intro_bgm_id != "":
		_audio_director.play_bgm(intro_bgm_id)


func _setup_transition() -> void:
	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)


func _on_device_changed(_is_gamepad: bool) -> void:
	_update_skip_label()


func _update_skip_label() -> void:
	if _skip_button == null:
		return
	var ok_p: String = _input_device.get_prompt("ui_confirm")
	_skip_button.text = "[%s] Saltar" % ok_p


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _is_transitioning:
		return
	var core: DemoIntroCrawlCore = get_core()
	core.step(delta)
	_update_text_position()
	if core.is_finished():
		_finish_intro()


func _update_text_position() -> void:
	if _clip_container == null or _text_label == null:
		return
	var clip_h: float = maxf(240.0, _clip_container.size.y)
	var text_h: float = maxf(200.0, _text_label.get_minimum_size().y)
	var start_y: float = clip_h + 24.0
	var end_y: float = -text_h - 24.0
	var p: float = get_core().get_scroll_progress()
	_text_label.position.y = lerpf(start_y, end_y, p)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _is_transitioning:
		return
	_input_device.process_input_event(event)
	var skip_pressed: bool = false
	if event is InputEventKey:
		var k := event as InputEventKey
		skip_pressed = k.pressed and not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]
	elif event is InputEventJoypadButton:
		var j := event as InputEventJoypadButton
		skip_pressed = j.pressed and not j.is_echo() and j.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]
	if skip_pressed:
		_on_skip_pressed()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _on_skip_pressed() -> void:
	if _is_transitioning:
		return
	get_core().skip()
	if _audio_director != null:
		_audio_director.play_sfx("sfx_ui_confirm")
	_finish_intro()


func _finish_intro() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	PlayerSessionCore.set_skip_demo_title_once(true)
	if _audio_director != null:
		_audio_director.fade_out_bgm(0.35)
		_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_BGM, PlayerSessionCore.get_bgm_volume_pct())
	if _screen_transition != null and is_inside_tree():
		_screen_transition.transition_to_scene(target_level_scene)
	elif is_inside_tree():
		get_tree().change_scene_to_file(target_level_scene)
