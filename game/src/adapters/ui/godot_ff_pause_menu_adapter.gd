class_name GodotFfPauseMenuAdapter
extends Control
## Adaptador UI universal del Menú de Pausa Jerárquico estilo Final Fantasy ("menús que abren menús").
## Muestra el Menú Raíz (lista vertical + resumen de Durazno y El Cruzado) y abre submenús
## independientes (Equipo, Bolsa, Habilidades, Estado, Opciones -> GodotClassicConfigMenuAdapter).

signal state_changed()

var _start_menu_core: StartMenuCore
var _config_menu_adapter: GodotClassicConfigMenuAdapter
var _party_roster: PartyRosterCore
var _inventory_core: InventoryCore

var _backdrop: ColorRect
var _panel: PanelContainer
var _title_label: Label
var _body_hbox: HBoxContainer
var _left_vbox: VBoxContainer
var _right_vbox: VBoxContainer
var _footer_label: Label
var _stick_nav_y: bool = false
var _stick_nav_x: bool = false


func _init() -> void:
	name = "FfPauseMenuAdapter"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func setup(
	start_menu: StartMenuCore,
	config_adapter: GodotClassicConfigMenuAdapter = null,
	roster: PartyRosterCore = null,
	inventory: InventoryCore = null
) -> void:
	_start_menu_core = start_menu
	_config_menu_adapter = config_adapter
	_party_roster = roster if roster != null else PlayerSessionCore.get_party_roster()
	_inventory_core = inventory
	if _start_menu_core != null:
		_start_menu_core.set_hierarchical_mode(true)
		_start_menu_core.set_party_roster(_party_roster)
	refresh()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.0, 0.0, 0.0, 0.55)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(720, 440)
	center.add_child(_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(root_vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.text = "MENÚ PRINCIPAL"
	root_vbox.add_child(_title_label)

	root_vbox.add_child(HSeparator.new())

	_body_hbox = HBoxContainer.new()
	_body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_hbox.add_theme_constant_override("separation", 16)
	root_vbox.add_child(_body_hbox)

	_left_vbox = VBoxContainer.new()
	_left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_vbox.add_theme_constant_override("separation", 6)
	_body_hbox.add_child(_left_vbox)

	_right_vbox = VBoxContainer.new()
	_right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_vbox.add_theme_constant_override("separation", 8)
	_body_hbox.add_child(_right_vbox)

	root_vbox.add_child(HSeparator.new())

	_footer_label = Label.new()
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vbox.add_child(_footer_label)


func refresh() -> void:
	if _start_menu_core == null:
		visible = false
		return

	var is_open: bool = _start_menu_core.is_open()
	var screen: StartMenuCore.Screen = _start_menu_core.get_current_screen()

	if not is_open:
		visible = false
		if _config_menu_adapter != null:
			_config_menu_adapter.visible = false
		return

	if screen == StartMenuCore.Screen.OPTIONS and _config_menu_adapter != null:
		visible = false
		_config_menu_adapter.visible = true
		return

	if _config_menu_adapter != null:
		_config_menu_adapter.visible = false
	visible = true

	_clear_container(_left_vbox)
	_clear_container(_right_vbox)

	match screen:
		StartMenuCore.Screen.ROOT:
			_render_root_screen()
		StartMenuCore.Screen.EQUIPMENT:
			_render_equipment_screen()
		StartMenuCore.Screen.INVENTORY:
			_render_inventory_screen()
		StartMenuCore.Screen.SKILLS:
			_render_skills_screen()
		StartMenuCore.Screen.STATUS:
			_render_status_screen()
		_:
			_render_root_screen()

	_footer_label.text = "%s\n[Arriba/Abajo: Elegir  |  A/Enter: Abrir/Confirmar  |  B/Esc: Volver/Cerrar]" % _start_menu_core.get_last_action_message()


func _render_root_screen() -> void:
	_title_label.text = "MENÚ PRINCIPAL (PAUSA)"
	_right_vbox.visible = true
	var cursor: int = _start_menu_core.get_root_cursor_index()
	for i in range(StartMenuCore.ROOT_MENU_ITEMS.size()):
		var item_name: String = StartMenuCore.ROOT_MENU_ITEMS[i]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ("%s %s" % ["▶" if i == cursor else " ", item_name])
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.activate_root_item(idx)
			refresh()
			state_changed.emit()
		)
		_left_vbox.add_child(btn)

	var party_header := Label.new()
	party_header.text = "GRUPO ACTUAL"
	_right_vbox.add_child(party_header)

	if _party_roster != null:
		for member_id in _party_roster.get_member_ids():
			var stats: ClavatStatsCore = _party_roster.get_member_stats(member_id)
			if stats == null:
				continue
			var card := PanelContainer.new()
			var card_lbl := Label.new()
			card_lbl.text = "%s  (Nv.%d)\nHP: %d / %d   |   XP: %d / %d\nSP Árbol: %d   |   ATK:%d  DEF:%d  MAG:%d" % [
				stats.get_role_name(),
				stats.get_level(),
				stats.get_current_hp(),
				stats.get_max_hp(),
				stats.get_xp(),
				stats.get_xp_for_next_level(),
				stats.get_available_skill_points(),
				stats.get_total_atk(),
				stats.get_total_def(),
				stats.get_total_mag()
			]
			card.add_child(card_lbl)
			_right_vbox.add_child(card)


func _render_equipment_screen() -> void:
	_title_label.text = "EQUIPO"
	_right_vbox.visible = false
	var cursor: int = _start_menu_core.get_cursor_index(StartMenuCore.TAB_EQUIPMENT)
	var ids: Array[String] = ClavatEquipmentCatalog.get_all_equipment_ids()
	var stats: ClavatStatsCore = _party_roster.get_active_stats() if _party_roster != null else null
	for i in range(ids.size()):
		var eid: String = ids[i]
		var info: Dictionary = ClavatEquipmentCatalog.get_item_data(eid)
		var equipped: bool = stats != null and stats.is_item_equipped(eid)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s %s%s — %s" % [
			"▶" if i == cursor else " ",
			str(info.get("display_name", eid)),
			" [Equipado]" if equipped else "",
			str(info.get("description", ""))
		]
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx, StartMenuCore.TAB_EQUIPMENT)
			_start_menu_core.activate_current_selection()
			refresh()
			state_changed.emit()
		)
		_left_vbox.add_child(btn)
	_add_back_button(_left_vbox)


func _render_inventory_screen() -> void:
	_title_label.text = "BOLSA / INVENTARIO"
	_right_vbox.visible = false
	var cursor: int = _start_menu_core.get_cursor_index(StartMenuCore.TAB_INVENTORY)
	var p_count: int = _inventory_core.get_item_count(LootDropConfig.ITEM_POTION) if _inventory_core != null else 0
	var hp_count: int = _inventory_core.get_item_count(LootDropConfig.ITEM_HI_POTION) if _inventory_core != null else 0
	var gil_count: int = _inventory_core.get_gil() if _inventory_core != null else 0

	var summary := Label.new()
	summary.text = "Guiles: %d Gil" % gil_count
	_left_vbox.add_child(summary)

	var entries: Array[Dictionary] = []
	var catalog_items: Array[Dictionary] = [
		{"id": LootDropConfig.ITEM_POTION, "name": "Potion (+45 HP)", "usable": true},
		{"id": LootDropConfig.ITEM_HI_POTION, "name": "Hi-Potion (+100 HP)", "usable": true},
		{"id": LootDropConfig.ITEM_BRONZE_SHARD, "name": "Fragmento de Bronce", "usable": false},
		{"id": LootDropConfig.ITEM_CRYSTAL_ORE, "name": "Mineral de Cristal", "usable": false},
	]
	for item_def in catalog_items:
		var item_id: String = str(item_def["id"])
		var count: int = _inventory_core.get_item_count(item_id) if _inventory_core != null else 0
		if count > 0 or bool(item_def["usable"]):
			entries.append({"name": str(item_def["name"]), "count": count, "usable": bool(item_def["usable"])})

	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Bolsa vacía"
		_left_vbox.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_NONE
			btn.disabled = not bool(entries[i]["usable"])
			btn.text = "%s %s  x%d" % ["▶" if i == cursor else " ", str(entries[i]["name"]), int(entries[i]["count"])]
			var idx: int = i
			btn.pressed.connect(func() -> void:
				_start_menu_core.set_cursor_index(idx, StartMenuCore.TAB_INVENTORY)
				_start_menu_core.activate_current_selection()
				refresh()
				state_changed.emit()
			)
			_left_vbox.add_child(btn)
	_add_back_button(_left_vbox)


func _render_skills_screen() -> void:
	_title_label.text = "ÁRBOL DE HABILIDADES"
	_right_vbox.visible = false
	var cursor: int = _start_menu_core.get_cursor_index(StartMenuCore.TAB_SKILLS)
	var stats: ClavatStatsCore = _party_roster.get_member_stats(_start_menu_core.get_selected_character_id()) if _party_roster != null else null
	if stats == null:
		_add_back_button(_left_vbox)
		return

	var char_btn := Button.new()
	char_btn.focus_mode = Control.FOCUS_NONE
	char_btn.text = "◀  %s (Nv.%d | XP: %d/%d | SP: %d)  ▶" % [
		stats.get_role_name(),
		stats.get_level(),
		stats.get_xp(),
		stats.get_xp_for_next_level(),
		stats.get_available_skill_points()
	]
	char_btn.pressed.connect(func() -> void:
		_start_menu_core.cycle_selected_character()
		refresh()
	)
	_left_vbox.add_child(char_btn)

	var items: Array[Dictionary] = _start_menu_core.get_skill_tree_view_items()
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var unlocked: bool = bool(item.get("unlocked", false))
		var can_unlock: bool = bool(item.get("can_unlock", false))
		var tag: String = "[Desbloqueado]" if unlocked else ("[Disponible - %d SP]" % int(item.get("cost_sp", 1)) if can_unlock else "[Bloqueado]")
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s [%s T%d] %s — %s %s" % [
			"▶" if i == cursor else " ",
			str(item.get("branch", "")),
			int(item.get("tier", 1)),
			str(item.get("title", "")),
			str(item.get("description", "")),
			tag
		]
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_start_menu_core.set_cursor_index(idx, StartMenuCore.TAB_SKILLS)
			_start_menu_core.activate_current_selection()
			refresh()
			state_changed.emit()
		)
		_left_vbox.add_child(btn)
	_add_back_button(_left_vbox)


func _render_status_screen() -> void:
	_title_label.text = "ESTADO DEL PERSONAJE"
	_right_vbox.visible = false
	var stats: ClavatStatsCore = _party_roster.get_member_stats(_start_menu_core.get_selected_character_id()) if _party_roster != null else null
	if stats == null:
		_add_back_button(_left_vbox)
		return

	var char_btn := Button.new()
	char_btn.focus_mode = Control.FOCUS_NONE
	char_btn.text = "◀  %s (Pulsa ◀/▶ o clic para cambiar)  ▶" % stats.get_role_name()
	char_btn.pressed.connect(func() -> void:
		_start_menu_core.cycle_selected_character()
		refresh()
	)
	_left_vbox.add_child(char_btn)

	var lbl := Label.new()
	lbl.text = "%s — Nivel %d (XP: %d / %d) | SP Árbol: %d\nHP: %d / %d | ATK: %d | DEF: %d | MAG: %d" % [
		stats.get_role_name(),
		stats.get_level(),
		stats.get_xp(),
		stats.get_xp_for_next_level(),
		stats.get_available_skill_points(),
		stats.get_current_hp(),
		stats.get_max_hp(),
		stats.get_total_atk(),
		stats.get_total_def(),
		stats.get_total_mag()
	]
	_left_vbox.add_child(lbl)
	_add_back_button(_left_vbox)


func _add_back_button(container: VBoxContainer) -> void:
	var back_btn := Button.new()
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.text = "← Volver al Menú Principal [B / Esc]"
	back_btn.pressed.connect(func() -> void:
		_start_menu_core.back_to_root()
		refresh()
	)
	container.add_child(back_btn)


func _clear_container(container: Container) -> void:
	if container == null:
		return
	for child in container.get_children():
		child.queue_free()


func handle_input(event: InputEvent) -> bool:
	if _start_menu_core == null or not _start_menu_core.is_open():
		return false

	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_navigate_vertical(-1)
			JOY_BUTTON_DPAD_DOWN:
				_navigate_vertical(1)
			JOY_BUTTON_DPAD_LEFT:
				_navigate_horizontal(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_navigate_horizontal(1)
			JOY_BUTTON_A:
				_confirm_current()
			JOY_BUTTON_B:
				_cancel_or_back()
			JOY_BUTTON_START:
				_start_menu_core.set_open(false)
				refresh()
				state_changed.emit()
		return true

	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_Y:
			if event.axis_value >= 0.55 and not _stick_nav_y:
				_stick_nav_y = true
				_navigate_vertical(1)
			elif event.axis_value <= -0.55 and not _stick_nav_y:
				_stick_nav_y = true
				_navigate_vertical(-1)
			elif absf(event.axis_value) <= 0.25:
				_stick_nav_y = false
		elif event.axis == JOY_AXIS_LEFT_X:
			if event.axis_value >= 0.55 and not _stick_nav_x:
				_stick_nav_x = true
				_navigate_horizontal(1)
			elif event.axis_value <= -0.55 and not _stick_nav_x:
				_stick_nav_x = true
				_navigate_horizontal(-1)
			elif absf(event.axis_value) <= 0.25:
				_stick_nav_x = false
		return true

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_navigate_vertical(-1)
			KEY_DOWN, KEY_S:
				_navigate_vertical(1)
			KEY_LEFT, KEY_A:
				_navigate_horizontal(-1)
			KEY_RIGHT, KEY_D:
				_navigate_horizontal(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_J, KEY_SPACE:
				_confirm_current()
			KEY_ESCAPE, KEY_B:
				_cancel_or_back()
			KEY_P:
				_start_menu_core.set_open(false)
				refresh()
				state_changed.emit()
		return true

	return false


func _navigate_vertical(dir: int) -> void:
	if _start_menu_core.get_current_screen() == StartMenuCore.Screen.ROOT:
		_start_menu_core.set_root_cursor_index(_start_menu_core.get_root_cursor_index() + dir)
	else:
		_start_menu_core.set_cursor_index(_start_menu_core.get_cursor_index() + dir)
	refresh()
	state_changed.emit()


func _navigate_horizontal(dir: int) -> void:
	var screen: StartMenuCore.Screen = _start_menu_core.get_current_screen()
	if screen == StartMenuCore.Screen.OPTIONS and _config_menu_adapter != null:
		_config_menu_adapter.adjust_current_option(dir)
	elif screen == StartMenuCore.Screen.SKILLS or screen == StartMenuCore.Screen.STATUS:
		_start_menu_core.cycle_selected_character()
	refresh()
	state_changed.emit()


func _confirm_current() -> void:
	var screen: StartMenuCore.Screen = _start_menu_core.get_current_screen()
	if screen == StartMenuCore.Screen.ROOT:
		_start_menu_core.activate_root_item(_start_menu_core.get_root_cursor_index())
	elif screen == StartMenuCore.Screen.OPTIONS and _config_menu_adapter != null:
		_config_menu_adapter.activate_current_option()
	else:
		_start_menu_core.activate_current_selection()
	refresh()
	state_changed.emit()


func _cancel_or_back() -> void:
	if _start_menu_core.get_current_screen() == StartMenuCore.Screen.ROOT:
		_start_menu_core.set_open(false)
	else:
		_start_menu_core.back_to_root()
	refresh()
	state_changed.emit()
