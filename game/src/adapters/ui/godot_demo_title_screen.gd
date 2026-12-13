@tool
class_name GodotDemoTitleScreen
extends Control
## Adaptador @tool Editor-First para la Pantalla de Título de la Demo Técnica.
## Muestra únicamente el título sobre fondo oscuro degradado, etiqueta discreta de demo + versión
## en una esquina, y las opciones Empezar partida, Opciones y Salir.

@export_group("Título y Versión")
@export var title_text: String = "CoralBone":
	set(value):
		title_text = value
		_refresh_labels()
@export var badge_prefix: String = "Demo técnica":
	set(value):
		badge_prefix = value
		_refresh_labels()
@export var override_version: String = "":
	set(value):
		override_version = value
		_refresh_labels()

@export_group("Fondo Degradado")
@export var gradient_top_color: Color = Color(0.03, 0.04, 0.08, 1.0):
	set(value):
		gradient_top_color = value
		_refresh_gradient()
@export var gradient_bottom_color: Color = Color(0.10, 0.14, 0.24, 1.0):
	set(value):
		gradient_bottom_color = value
		_refresh_gradient()

@export_group("Flujo y Audio")
@export var target_level_scene: String = "res://src/scenes/demo_intro_crawl.tscn"
@export var play_title_bgm: bool = true
@export var title_bgm_id: String = "bgm_dungeon"

var _core: DemoTitleScreenCore = null
var _bg_rect: TextureRect = null
var _gradient_tex: GradientTexture2D = null
var _title_label: Label = null
var _corner_badge_label: Label = null
var _footer_hint_label: Label = null
var _buttons: Array[Button] = []

var _options_dimmer: ColorRect = null
var _options_center: CenterContainer = null
var _config_adapter: GodotClassicConfigMenuAdapter = null
var _start_menu_core: StartMenuCore = null
var _option_rows: Array[Dictionary] = []
var _options_cursor: int = 0

var _audio_adapter: GodotAudioAdapter = null
var _audio_director: AudioDirectorCore = null
var _screen_transition: GodotScreenTransitionAdapter = null
var _input_device: InputDeviceCore = InputDeviceCore.get_shared()
var _is_transitioning: bool = false


func _ready() -> void:
	var ver: String = override_version.strip_edges()
	if ver == "":
		ver = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	_core = DemoTitleScreenCore.new(ver, title_text)

	_build_ui()
	_refresh_gradient()
	_refresh_labels()

	if Engine.is_editor_hint():
		return

	_setup_audio()
	_setup_options_menu()
	_setup_transition()
	if not _input_device.device_changed.is_connected(_on_device_changed):
		_input_device.device_changed.connect(_on_device_changed)
	_update_footer_hint()

	if not _buttons.is_empty():
		_buttons[0].grab_focus.call_deferred()


func get_core() -> DemoTitleScreenCore:
	if _core == null:
		var ver: String = override_version.strip_edges()
		if ver == "":
			ver = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
		_core = DemoTitleScreenCore.new(ver, title_text)
	return _core


func get_option_ids() -> Array[String]:
	var ids: Array[String] = []
	for row in _option_rows:
		ids.append(str(row.get("id", "")))
	return ids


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

	var center := get_node_or_null("MainCenter") as CenterContainer
	if center == null:
		center = CenterContainer.new()
		center.name = "MainCenter"
		center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(center)

	var vbox := center.get_node_or_null("TitleVBox") as VBoxContainer
	if vbox == null:
		vbox = VBoxContainer.new()
		vbox.name = "TitleVBox"
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 34)
		center.add_child(vbox)

	_title_label = vbox.get_node_or_null("TitleLabel") as Label
	if _title_label == null:
		_title_label = Label.new()
		_title_label.name = "TitleLabel"
		_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_label.add_theme_font_size_override("font_size", 58)
		_title_label.add_theme_color_override("font_color", Color(0.99, 0.94, 0.78, 1.0))
		_title_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.96))
		_title_label.add_theme_constant_override("outline_size", 8)
		vbox.add_child(_title_label)

	var btn_box := vbox.get_node_or_null("MenuButtons") as VBoxContainer
	if btn_box == null:
		btn_box = VBoxContainer.new()
		btn_box.name = "MenuButtons"
		btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_box.add_theme_constant_override("separation", 12)
		vbox.add_child(btn_box)

	_buttons.clear()
	for i in range(DemoTitleScreenCore.MENU_LABELS.size()):
		var btn_name: String = "MenuButton_%d" % i
		var btn: Button = btn_box.get_node_or_null(btn_name) as Button
		if btn == null:
			btn = Button.new()
			btn.name = btn_name
			btn.custom_minimum_size = Vector2(260.0, 44.0)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.add_theme_font_size_override("font_size", 20)
			btn_box.add_child(btn)
		btn.text = DemoTitleScreenCore.MENU_LABELS[i]
		var idx: int = i
		if not Engine.is_editor_hint():
			if not btn.pressed.is_connected(_on_menu_button_pressed):
				btn.pressed.connect(_on_menu_button_pressed.bind(idx))
			if not btn.focus_entered.is_connected(_on_menu_button_focused):
				btn.focus_entered.connect(_on_menu_button_focused.bind(idx))
		_buttons.append(btn)

	_corner_badge_label = get_node_or_null("CornerDemoBadge") as Label
	if _corner_badge_label == null:
		_corner_badge_label = Label.new()
		_corner_badge_label.name = "CornerDemoBadge"
		_corner_badge_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_corner_badge_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_corner_badge_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_corner_badge_label.offset_left = -260.0
		_corner_badge_label.offset_top = -36.0
		_corner_badge_label.offset_right = -18.0
		_corner_badge_label.offset_bottom = -12.0
		_corner_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_corner_badge_label.add_theme_font_size_override("font_size", 14)
		_corner_badge_label.add_theme_color_override("font_color", Color(0.75, 0.80, 0.90, 0.78))
		_corner_badge_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.90))
		_corner_badge_label.add_theme_constant_override("outline_size", 3)
		add_child(_corner_badge_label)

	_footer_hint_label = get_node_or_null("FooterHintLabel") as Label
	if _footer_hint_label == null:
		_footer_hint_label = Label.new()
		_footer_hint_label.name = "FooterHintLabel"
		_footer_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_footer_hint_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_footer_hint_label.offset_left = 18.0
		_footer_hint_label.offset_top = -36.0
		_footer_hint_label.offset_right = 460.0
		_footer_hint_label.offset_bottom = -12.0
		_footer_hint_label.add_theme_font_size_override("font_size", 13)
		_footer_hint_label.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 0.72))
		add_child(_footer_hint_label)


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


func _refresh_labels() -> void:
	if _title_label != null:
		_title_label.text = title_text if title_text.strip_edges() != "" else "CoralBone"
	if _corner_badge_label != null:
		var ver: String = override_version.strip_edges()
		if ver == "":
			ver = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
		var ver_fmt: String = ver if ver.begins_with("v") else ("v%s" % ver)
		var pfx: String = badge_prefix.strip_edges() if badge_prefix.strip_edges() != "" else "Demo técnica"
		_corner_badge_label.text = "%s · %s" % [pfx, ver_fmt]


func _setup_audio() -> void:
	_audio_adapter = GodotAudioAdapter.new()
	_audio_adapter.name = "GodotAudioAdapter"
	add_child(_audio_adapter)
	_audio_director = AudioDirectorCore.new(_audio_adapter.get_port())
	_apply_audio_volumes()
	if play_title_bgm and title_bgm_id != "":
		_audio_director.play_bgm(title_bgm_id)


func _apply_audio_volumes() -> void:
	if _audio_director == null:
		return
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_MASTER, PlayerSessionCore.get_master_volume_pct())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_SFX, PlayerSessionCore.get_sfx_volume_pct())
	_audio_director.set_bus_volume_pct(AudioCatalogCore.BUS_BGM, PlayerSessionCore.get_bgm_volume_pct())


func _setup_options_menu() -> void:
	var cam_core := FollowCameraCore.new()
	cam_core.apply_preset(PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset, true)
	_start_menu_core = StartMenuCore.new(null, ClavatStatsCore.new(), InventoryCore.new(), cam_core)
	PlayerSessionCore.apply_to_start_menu(_start_menu_core)

	_options_dimmer = ColorRect.new()
	_options_dimmer.name = "OptionsDimmer"
	_options_dimmer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_options_dimmer.color = Color(0.01, 0.02, 0.04, 0.68)
	_options_dimmer.visible = false
	add_child(_options_dimmer)

	_options_center = CenterContainer.new()
	_options_center.name = "OptionsCenter"
	_options_center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_options_center.visible = false
	add_child(_options_center)

	_config_adapter = GodotClassicConfigMenuAdapter.new()
	_config_adapter.name = "DemoOptionsAdapter"
	_config_adapter.option_adjusted.connect(_on_option_adjusted)
	_config_adapter.option_activated.connect(_on_option_activated)
	_config_adapter.menu_close_requested.connect(_close_options)
	_options_center.add_child(_config_adapter)

	_refresh_options_rows()


func _refresh_options_rows(feedback_msg: String = "") -> void:
	_option_rows = DemoTitleScreenCore.build_demo_option_rows(_start_menu_core)
	if _config_adapter == null:
		return
	_config_adapter.setup_options(_option_rows)
	_options_cursor = clampi(_options_cursor, 0, maxi(0, _option_rows.size() - 1))
	_config_adapter.set_cursor_index(_options_cursor)
	_config_adapter.set_feedback_message(feedback_msg)
	_config_adapter.set_active_device_is_gamepad(_input_device.is_gamepad())


func _setup_transition() -> void:
	_screen_transition = GodotScreenTransitionAdapter.new()
	_screen_transition.name = "ScreenTransition"
	add_child(_screen_transition)


func _on_device_changed(_is_gamepad: bool) -> void:
	_update_footer_hint()
	if _config_adapter != null and _options_center != null and _options_center.visible:
		_config_adapter.set_active_device_is_gamepad(_input_device.is_gamepad())


func _update_footer_hint() -> void:
	if _footer_hint_label == null:
		return
	var nav_p: String = _input_device.get_prompt("ui_nav")
	var ok_p: String = _input_device.get_prompt("ui_confirm")
	_footer_hint_label.text = "%s Navegar   |   %s Seleccionar" % [nav_p, ok_p]


func _on_menu_button_focused(index: int) -> void:
	if _core != null and not _core.is_options_open():
		if _core.get_selected_index() != index and _audio_director != null:
			_audio_director.play_sfx("sfx_ui_move")
		_core.set_selected_index(index)


func _on_menu_button_pressed(index: int) -> void:
	if _is_transitioning:
		return
	var core: DemoTitleScreenCore = get_core()
	if core.is_options_open():
		return
	core.set_selected_index(index)
	var action: String = core.activate_selected()
	match action:
		DemoTitleScreenCore.ACTION_START_GAME:
			_play_sfx("sfx_ui_confirm")
			_start_game()
		DemoTitleScreenCore.ACTION_OPTIONS:
			_play_sfx("sfx_ui_confirm")
			_open_options()
		DemoTitleScreenCore.ACTION_QUIT:
			_play_sfx("sfx_ui_cancel")
			if is_inside_tree():
				get_tree().quit()


func _open_options() -> void:
	get_core().open_options()
	_options_cursor = 0
	_refresh_options_rows()
	if _options_dimmer != null:
		_options_dimmer.visible = true
	if _options_center != null:
		_options_center.visible = true


func _close_options() -> void:
	get_core().close_options()
	if _options_dimmer != null:
		_options_dimmer.visible = false
	if _options_center != null:
		_options_center.visible = false
	_play_sfx("sfx_ui_cancel")
	if _buttons.size() > 1 and is_instance_valid(_buttons[1]):
		_buttons[1].grab_focus()


func _start_game() -> void:
	_is_transitioning = true
	PlayerSessionCore.set_skip_demo_title_once(true)
	if _audio_director != null:
		_audio_director.fade_out_bgm(0.35)
	if _screen_transition != null and is_inside_tree():
		_screen_transition.transition_to_scene(target_level_scene)
	elif is_inside_tree():
		get_tree().change_scene_to_file(target_level_scene)


func _on_option_adjusted(index: int, step_dir: int) -> void:
	if index < 0 or index >= _option_rows.size():
		return
	var opt_id: String = str(_option_rows[index].get("id", ""))
	var msg: String = ""
	match opt_id:
		"pixel_scale":
			var scales: Array[int] = [1, 2, 3, 4, 6, 8]
			var cur_s: int = PlayerSessionCore.get_active_pixel_scale()
			var idx_s: int = scales.find(cur_s)
			if idx_s == -1:
				idx_s = 0
			var next_s: int = scales[wrapi(idx_s + step_dir, 0, scales.size())]
			PlayerSessionCore.set_active_pixel_scale(next_s)
			msg = "Resolución Pixel: %dx" % next_s
		"camera_preset":
			var preset := _start_menu_core.cycle_camera_preset(step_dir)
			PlayerSessionCore.set_active_camera_preset(int(preset))
			msg = "Cámara: %s" % _start_menu_core.get_camera_preset_name()
		"free_360":
			var next_360: bool = not _start_menu_core.is_free_360_movement_enabled()
			_start_menu_core.set_free_360_movement(next_360)
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			msg = "Movimiento: %s" % ("Libre 360°" if next_360 else "8 Direcciones")
		"camera_relative":
			var next_rel: bool = not _start_menu_core.is_camera_relative_axes_enabled()
			_start_menu_core.set_camera_relative_axes(next_rel)
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			msg = "Ejes Cámara: %s" % ("Activados" if next_rel else "Globales")
		"smooth_turn":
			var next_turn: bool = not _start_menu_core.is_smooth_character_turn_enabled()
			_start_menu_core.set_smooth_character_turn(next_turn)
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			msg = "Giro: %s" % ("Suave" if next_turn else "Instantáneo")
		"stepped_15fps":
			var next_15: bool = not _start_menu_core.is_stepped_15fps_enabled()
			_start_menu_core.set_stepped_15fps(next_15)
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			msg = "Animación DS: %s" % ("15 FPS" if next_15 else "60 FPS")
		"ally_enabled":
			var next_ally: bool = not _start_menu_core.is_ally_enabled()
			_start_menu_core.set_ally_enabled(next_ally)
			PlayerSessionCore.sync_from_start_menu(_start_menu_core)
			msg = "Aliado IA: %s" % ("Activo" if next_ally else "Desactivado")
		"volume_master":
			var next_m: int = clampi(PlayerSessionCore.get_master_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_master_volume_pct(next_m)
			_apply_audio_volumes()
			msg = "Volumen General: %d%%" % next_m
		"volume_sfx":
			var next_sx: int = clampi(PlayerSessionCore.get_sfx_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_sfx_volume_pct(next_sx)
			_apply_audio_volumes()
			msg = "Volumen SFX: %d%%" % next_sx
		"volume_bgm":
			var next_bm: int = clampi(PlayerSessionCore.get_bgm_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_bgm_volume_pct(next_bm)
			_apply_audio_volumes()
			msg = "Volumen Música: %d%%" % next_bm
	_play_sfx("sfx_ui_move")
	_refresh_options_rows(msg)


func _on_option_activated(index: int) -> void:
	if index < 0 or index >= _option_rows.size():
		return
	var opt_id: String = str(_option_rows[index].get("id", ""))
	if opt_id == "close_options":
		_close_options()
		return
	_on_option_adjusted(index, 1)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _is_transitioning:
		return
	_input_device.process_input_event(event)
	if not get_core().is_options_open():
		if _handle_root_input(event):
			var vp_root := get_viewport()
			if vp_root != null:
				vp_root.set_input_as_handled()
		return

	if _handle_options_input(event):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _handle_root_input(event: InputEvent) -> bool:
	var nav_y: int = 0
	var confirm: bool = false
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return false
		if k.keycode in [KEY_W, KEY_UP]:
			nav_y = -1
		elif k.keycode in [KEY_S, KEY_DOWN]:
			nav_y = 1
		elif k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			confirm = true
	elif event is InputEventJoypadButton:
		var j := event as InputEventJoypadButton
		if not j.pressed or j.is_echo():
			return false
		match j.button_index:
			JOY_BUTTON_DPAD_UP:
				nav_y = -1
			JOY_BUTTON_DPAD_DOWN:
				nav_y = 1
			JOY_BUTTON_A:
				confirm = true

	if nav_y != 0:
		var next_idx: int = get_core().move_selection(nav_y)
		if next_idx >= 0 and next_idx < _buttons.size() and is_instance_valid(_buttons[next_idx]):
			_buttons[next_idx].grab_focus()
		_play_sfx("sfx_ui_move")
		return true
	if confirm:
		_on_menu_button_pressed(get_core().get_selected_index())
		return true
	return false


func _handle_options_input(event: InputEvent) -> bool:
	var nav_y: int = 0
	var nav_x: int = 0
	var confirm: bool = false
	var cancel: bool = false

	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return false
		if k.keycode in [KEY_W, KEY_UP]:
			nav_y = -1
		elif k.keycode in [KEY_S, KEY_DOWN]:
			nav_y = 1
		elif k.keycode in [KEY_A, KEY_LEFT]:
			nav_x = -1
		elif k.keycode in [KEY_D, KEY_RIGHT]:
			nav_x = 1
		elif k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			confirm = true
		elif k.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
			cancel = true
	elif event is InputEventJoypadButton:
		var j := event as InputEventJoypadButton
		if not j.pressed or j.is_echo():
			return false
		match j.button_index:
			JOY_BUTTON_DPAD_UP:
				nav_y = -1
			JOY_BUTTON_DPAD_DOWN:
				nav_y = 1
			JOY_BUTTON_DPAD_LEFT:
				nav_x = -1
			JOY_BUTTON_DPAD_RIGHT:
				nav_x = 1
			JOY_BUTTON_A:
				confirm = true
			JOY_BUTTON_B:
				cancel = true

	if cancel:
		_close_options()
		return true
	if nav_y != 0 and not _option_rows.is_empty():
		_options_cursor = wrapi(_options_cursor + nav_y, 0, _option_rows.size())
		if _config_adapter != null:
			_config_adapter.set_cursor_index(_options_cursor)
		_play_sfx("sfx_ui_move")
		return true
	if nav_x != 0:
		_on_option_adjusted(_options_cursor, nav_x)
		return true
	if confirm:
		_on_option_activated(_options_cursor)
		return true
	return false


func _play_sfx(sfx_id: String) -> void:
	if _audio_director != null:
		_audio_director.play_sfx(sfx_id)
