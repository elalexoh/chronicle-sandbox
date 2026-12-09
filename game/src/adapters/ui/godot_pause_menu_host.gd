class_name GodotPauseMenuHost
extends Node
## Host universal del Menú de Pausa (FF Jerárquico + Configuración Clásica JRPG 680x420).
## Unifica tamaño, centrado, sincronización con PlayerSessionCore y aplicación real de pixelado.

signal preferences_changed()
signal return_requested()
signal pause_state_changed(is_open: bool)

const PANEL_WIDTH: float = 680.0
const PANEL_HEIGHT: float = 420.0

var _hud_layer: CanvasLayer
var _start_menu_core: StartMenuCore
var _inventory_core: InventoryCore
var _camera_core: FollowCameraCore

var _backdrop: ColorRect
var _panel: PanelContainer
var _config_adapter: GodotClassicConfigMenuAdapter
var _ff_pause_menu: GodotFfPauseMenuAdapter

var _option_ids: Array[String] = []
var _cfg: Dictionary = {}
var _subviewport_container: SubViewportContainer
var _viewport_owner: Node


func setup(
	hud_layer: CanvasLayer,
	start_menu_core: StartMenuCore,
	inventory_core: InventoryCore = null,
	camera_core: FollowCameraCore = null,
	cfg: Dictionary = {}
) -> void:
	_start_menu_core = start_menu_core
	_inventory_core = inventory_core
	_camera_core = camera_core
	_cfg = cfg.duplicate()
	_subviewport_container = _cfg.get("subviewport_container", null) as SubViewportContainer
	_viewport_owner = _cfg.get("viewport_owner", self) as Node

	if hud_layer != null:
		_hud_layer = hud_layer
	else:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "DebugHud"
		add_child(_hud_layer)

	_build_ui()
	apply_pixel_scale(PlayerSessionCore.get_active_pixel_scale())
	refresh()


func _build_ui() -> void:
	_backdrop = _hud_layer.get_node_or_null("StartMenuBackdrop") as ColorRect
	if _backdrop == null:
		_backdrop = ColorRect.new()
		_backdrop.name = "StartMenuBackdrop"
		_backdrop.color = Color(0.0, 0.0, 0.0, 0.65)
		_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		_backdrop.visible = false
		_hud_layer.add_child(_backdrop)

	_panel = _hud_layer.get_node_or_null("StartMenuPanel") as PanelContainer
	if _panel == null:
		_panel = PanelContainer.new()
		_panel.name = "StartMenuPanel"
		_panel.anchor_left = 0.5
		_panel.anchor_top = 0.5
		_panel.anchor_right = 0.5
		_panel.anchor_bottom = 0.5
		_panel.offset_left = -PANEL_WIDTH * 0.5
		_panel.offset_top = -PANEL_HEIGHT * 0.5
		_panel.offset_right = PANEL_WIDTH * 0.5
		_panel.offset_bottom = PANEL_HEIGHT * 0.5
		_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		_panel.custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
		_panel.visible = false
		_hud_layer.add_child(_panel)

	_config_adapter = _panel.get_node_or_null("ClassicConfigMenuAdapter") as GodotClassicConfigMenuAdapter
	if _config_adapter == null:
		_config_adapter = GodotClassicConfigMenuAdapter.new()
		_config_adapter.name = "ClassicConfigMenuAdapter"
		_config_adapter.anchor_left = 0.5
		_config_adapter.anchor_top = 0.5
		_config_adapter.anchor_right = 0.5
		_config_adapter.anchor_bottom = 0.5
		_config_adapter.offset_left = -PANEL_WIDTH * 0.5
		_config_adapter.offset_top = -PANEL_HEIGHT * 0.5
		_config_adapter.offset_right = PANEL_WIDTH * 0.5
		_config_adapter.offset_bottom = PANEL_HEIGHT * 0.5
		_config_adapter.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_config_adapter.grow_vertical = Control.GROW_DIRECTION_BOTH
		_config_adapter.custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
		_panel.add_child(_config_adapter)

	if not _config_adapter.option_adjusted.is_connected(_on_config_row_adjusted):
		_config_adapter.option_adjusted.connect(_on_config_row_adjusted)
	if not _config_adapter.option_activated.is_connected(_on_config_row_activated):
		_config_adapter.option_activated.connect(_on_config_row_activated)
	if not _config_adapter.menu_close_requested.is_connected(_on_config_close_requested):
		_config_adapter.menu_close_requested.connect(_on_config_close_requested)

	_ff_pause_menu = _hud_layer.get_node_or_null("FfPauseMenuAdapter") as GodotFfPauseMenuAdapter
	if _ff_pause_menu == null:
		_ff_pause_menu = GodotFfPauseMenuAdapter.new()
		_hud_layer.add_child(_ff_pause_menu)

	_ff_pause_menu.setup(_start_menu_core, _config_adapter, PlayerSessionCore.get_party_roster(), _inventory_core)
	if not _ff_pause_menu.state_changed.is_connected(_on_ff_state_changed):
		_ff_pause_menu.state_changed.connect(_on_ff_state_changed)
	if _start_menu_core != null:
		_start_menu_core.set_custom_options_count(11)
		if not _start_menu_core.custom_option_adjusted.is_connected(_on_core_custom_adjusted):
			_start_menu_core.custom_option_adjusted.connect(_on_core_custom_adjusted)
		if not _start_menu_core.custom_option_activated.is_connected(_on_core_custom_activated):
			_start_menu_core.custom_option_activated.connect(_on_core_custom_activated)


func is_open() -> bool:
	return _start_menu_core != null and _start_menu_core.is_open()


func set_open(open_state: bool) -> void:
	if _start_menu_core == null:
		return
	_start_menu_core.set_open(open_state)
	refresh()
	pause_state_changed.emit(open_state)


func handle_input(event: InputEvent) -> bool:
	if not is_open() or _ff_pause_menu == null:
		return false
	return _ff_pause_menu.handle_input(event)


func refresh() -> void:
	if _start_menu_core == null:
		return
	var open_now: bool = _start_menu_core.is_open()
	var in_options: bool = open_now and _start_menu_core.get_current_screen() == StartMenuCore.Screen.OPTIONS
	if _backdrop != null:
		_backdrop.visible = open_now
	if _panel != null:
		_panel.visible = in_options
	if _ff_pause_menu != null:
		_ff_pause_menu.refresh()
	if open_now and _config_adapter != null:
		_rebuild_config_options()
		_config_adapter.set_cursor_index(_start_menu_core.get_cursor_index())


func _rebuild_config_options() -> void:
	var rows: Array[Dictionary] = []
	_option_ids.clear()

	if bool(_cfg.get("show_pixel_scale", true)):
		_option_ids.append("pixel_scale")
		rows.append({"title": "Escala de Pixelado", "value": "%dx" % PlayerSessionCore.get_active_pixel_scale(), "is_action": false, "disabled": false})

	var has_colorimetry: bool = bool(_cfg.get("has_colorimetry", false))
	_option_ids.append("colorimetry")
	rows.append({"title": "Colorimetría (Hora del Sol)", "value": str(_cfg.get("colorimetry_value", "N/A")), "is_action": false, "disabled": not has_colorimetry})

	var has_wind: bool = bool(_cfg.get("has_wind", false))
	_option_ids.append("wind")
	rows.append({"title": "Intensidad del Viento", "value": str(_cfg.get("wind_value", "N/A")), "is_action": false, "disabled": not has_wind})

	var has_glyph: bool = bool(_cfg.get("has_glyph_mode", false))
	_option_ids.append("glyph_mode")
	rows.append({"title": "Visibilidad del Glifo", "value": str(_cfg.get("glyph_value", "N/A")), "is_action": false, "disabled": not has_glyph})

	if bool(_cfg.get("show_camera_preset", true)):
		_option_ids.append("camera_preset")
		rows.append({"title": "Tipo de Cámara", "value": _start_menu_core.get_camera_preset_name(), "is_action": false, "disabled": _camera_core == null})
	if bool(_cfg.get("show_free_360", true)):
		_option_ids.append("free_360")
		rows.append({"title": "Movimiento del Stick", "value": "Libre 360°" if _start_menu_core.is_free_360_movement_enabled() else "8 Direcciones", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_camera_relative", true)):
		_option_ids.append("camera_relative")
		rows.append({"title": "Ejes Rel. Cámara", "value": "Activados" if _start_menu_core.is_camera_relative_axes_enabled() else "Globales", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_smooth_turn", true)):
		_option_ids.append("smooth_turn")
		rows.append({"title": "Giro del Personaje", "value": "Suave" if _start_menu_core.is_smooth_character_turn_enabled() else "Instantáneo", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_stepped_15fps", true)):
		_option_ids.append("stepped_15fps")
		rows.append({"title": "Animación Clásica DS", "value": "15 FPS" if _start_menu_core.is_stepped_15fps_enabled() else "60 FPS", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_debug_hitbox", false)):
		_option_ids.append("debug_hitbox")
		rows.append({"title": "Área de Espada (Hitbox)", "value": "Visible" if _start_menu_core.is_showing_debug_hitbox() else "Oculta", "is_action": false, "disabled": false})
	elif bool(_cfg.get("show_debug_telemetry", false)):
		_option_ids.append("debug_telemetry")
		rows.append({"title": "Datos Técnicos (FPS)", "value": "Visibles" if _start_menu_core.is_showing_debug_telemetry() else "Ocultos", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_ally_toggle", true)):
		_option_ids.append("ally_enabled")
		rows.append({"title": "Aliado IA (Player 2)", "value": "Activo" if _start_menu_core.is_ally_enabled() else "Desactivado", "is_action": false, "disabled": false})
	if bool(_cfg.get("show_audio_options", true)):
		_option_ids.append("volume_master")
		rows.append({"title": "Volumen General", "value": "%d%%" % PlayerSessionCore.get_master_volume_pct(), "is_action": false, "disabled": false})
		_option_ids.append("volume_sfx")
		rows.append({"title": "Volumen SFX", "value": "%d%%" % PlayerSessionCore.get_sfx_volume_pct(), "is_action": false, "disabled": false})
		_option_ids.append("volume_bgm")
		rows.append({"title": "Volumen Música", "value": "%d%%" % PlayerSessionCore.get_bgm_volume_pct(), "is_action": false, "disabled": false})
	if bool(_cfg.get("show_return_option", true)):
		_option_ids.append("return_hub")
		rows.append({"title": str(_cfg.get("return_label", "Volver al Hub")), "value": "[ Regresar ]", "is_action": true, "disabled": false})

	_start_menu_core.set_custom_options_count(_option_ids.size())
	_config_adapter.setup_options(rows)
	_config_adapter.set_feedback_message(_start_menu_core.get_last_action_message())


func _on_core_custom_adjusted(index: int, step_dir: int) -> void:
	_on_config_row_adjusted(index, step_dir)


func _on_core_custom_activated(index: int) -> void:
	_on_config_row_activated(index)


func _on_config_row_adjusted(index: int, step_dir: int) -> void:
	if index < 0 or index >= _option_ids.size() or _start_menu_core == null:
		return
	var opt_id: String = _option_ids[index]
	match opt_id:
		"camera_preset":
			var preset := _start_menu_core.cycle_camera_preset(step_dir)
			PlayerSessionCore.set_active_camera_preset(int(preset))
			_start_menu_core.set_last_action_message("Cámara: %s" % _start_menu_core.get_camera_preset_name())
		"pixel_scale":
			var cur_scale: int = PlayerSessionCore.get_active_pixel_scale()
			var next_scale: int = StartMenuCore.cycle_pixel_scale(cur_scale, step_dir)
			apply_pixel_scale(next_scale)
			_start_menu_core.set_last_action_message("Pixelado: %dx" % next_scale)
		"colorimetry", "wind", "glyph_mode":
			var env_cb: Variant = _cfg.get("on_environment_adjusted", null)
			if env_cb is Callable and (env_cb as Callable).is_valid():
				(env_cb as Callable).call(opt_id, step_dir, _cfg)
		"volume_master":
			var next_master: int = clampi(PlayerSessionCore.get_master_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_master_volume_pct(next_master)
			_start_menu_core.set_last_action_message("Volumen General: %d%%" % next_master)
		"volume_sfx":
			var next_sfx: int = clampi(PlayerSessionCore.get_sfx_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_sfx_volume_pct(next_sfx)
			_start_menu_core.set_last_action_message("Volumen SFX: %d%%" % next_sfx)
		"volume_bgm":
			var next_bgm: int = clampi(PlayerSessionCore.get_bgm_volume_pct() + step_dir * 10, 0, 100)
			PlayerSessionCore.set_bgm_volume_pct(next_bgm)
			_start_menu_core.set_last_action_message("Volumen Música: %d%%" % next_bgm)
		_:
			_toggle_boolean_option(opt_id)

	PlayerSessionCore.sync_from_start_menu(_start_menu_core)
	refresh()
	preferences_changed.emit()


func _on_config_row_activated(index: int) -> void:
	if index < 0 or index >= _option_ids.size() or _start_menu_core == null:
		return
	var opt_id: String = _option_ids[index]
	if opt_id == "return_hub":
		set_open(false)
		return_requested.emit()
		return
	_on_config_row_adjusted(index, 1)


func _toggle_boolean_option(opt_id: String) -> void:
	match opt_id:
		"free_360":
			_start_menu_core.set_free_360_movement(not _start_menu_core.is_free_360_movement_enabled())
		"camera_relative":
			_start_menu_core.set_camera_relative_axes(not _start_menu_core.is_camera_relative_axes_enabled())
		"smooth_turn":
			_start_menu_core.set_smooth_character_turn(not _start_menu_core.is_smooth_character_turn_enabled())
		"stepped_15fps":
			_start_menu_core.set_stepped_15fps(not _start_menu_core.is_stepped_15fps_enabled())
		"debug_hitbox":
			_start_menu_core.set_show_debug_hitbox(not _start_menu_core.is_showing_debug_hitbox())
		"debug_telemetry":
			_start_menu_core.set_show_debug_telemetry(not _start_menu_core.is_showing_debug_telemetry())
		"ally_enabled":
			_start_menu_core.set_ally_enabled(not _start_menu_core.is_ally_enabled())
			_start_menu_core.set_last_action_message("Aliado IA (Player 2): %s" % ("Activo" if _start_menu_core.is_ally_enabled() else "Desactivado"))


func apply_pixel_scale(scale_val: int) -> void:
	var clamped_scale: int = clampi(scale_val, 1, 4)
	PlayerSessionCore.set_active_pixel_scale(clamped_scale)
	if _subviewport_container != null:
		_subviewport_container.stretch_shrink = clamped_scale
	elif _viewport_owner != null and _viewport_owner.is_inside_tree():
		var vp := _viewport_owner.get_viewport()
		if vp != null:
			vp.scaling_3d_scale = clampf(1.0 / float(clamped_scale), 0.25, 1.0)


func _on_config_close_requested() -> void:
	if _start_menu_core != null:
		_start_menu_core.back_to_root()
		refresh()


func _on_ff_state_changed() -> void:
	if _start_menu_core != null:
		PlayerSessionCore.sync_from_start_menu(_start_menu_core)
	refresh()
	preferences_changed.emit()
	pause_state_changed.emit(is_open())


func get_config_menu_adapter() -> GodotClassicConfigMenuAdapter:
	return _config_adapter


func get_ff_pause_menu() -> GodotFfPauseMenuAdapter:
	return _ff_pause_menu


func get_start_menu_panel() -> PanelContainer:
	return _panel


func get_start_menu_backdrop() -> ColorRect:
	return _backdrop
