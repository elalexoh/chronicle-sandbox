class_name GodotQuestJournalHud
extends CanvasLayer
## HUD de seguimiento de misión activa (Tracker) y Panel de Diario de Misiones.
## Se adjunta fuera de SubViewports de pixelado mediante HudViewportHostHelper.

signal journal_toggled(is_open: bool)

const TAB_ACTIVE: int = 0
const TAB_COMPLETED: int = 1
const TAB_ALL: int = 2

var _core: QuestJournalCore = null
var _root: Control = null

var _tracker_panel: PanelContainer = null
var _tracker_title_label: Label = null
var _tracker_body_label: Label = null

var _journal_panel: PanelContainer = null
var _tab_buttons: Array[Button] = []
var _quest_list_box: VBoxContainer = null
var _detail_title_label: Label = null
var _detail_body_label: Label = null

var _journal_open: bool = false
var _filter_tab: int = TAB_ACTIVE
var _selected_quest_id: String = ""
var _displayed_quest_ids: Array[String] = []


func _ready() -> void:
	layer = 14
	_ensure_ui()
	refresh_ui()


func _exit_tree() -> void:
	_disconnect_core_signals()


func setup(core: QuestJournalCore) -> void:
	_disconnect_core_signals()
	_core = core
	_connect_core_signals()
	_ensure_ui()
	refresh_ui()


func attach_to_owner(owner_node: Node) -> Node:
	_ensure_ui()
	return HudViewportHostHelper.attach_hud_layer(owner_node, self)


func detach() -> void:
	_disconnect_core_signals()
	HudViewportHostHelper.detach_hud_layer(self)


func open_journal() -> void:
	_ensure_ui()
	if not _journal_open:
		_journal_open = true
		_journal_panel.visible = true
		refresh_ui()
		journal_toggled.emit(true)


func close_journal() -> void:
	_ensure_ui()
	if _journal_open:
		_journal_open = false
		_journal_panel.visible = false
		journal_toggled.emit(false)


func toggle_journal() -> void:
	if _journal_open:
		close_journal()
	else:
		open_journal()


func is_journal_open() -> bool:
	return _journal_open


func set_filter_tab(tab_index: int) -> void:
	_filter_tab = clampi(tab_index, TAB_ACTIVE, TAB_ALL)
	refresh_ui()


func get_filter_tab() -> int:
	return _filter_tab


func select_quest(quest_id: String) -> void:
	_selected_quest_id = quest_id
	refresh_ui()


func get_selected_quest_id() -> String:
	return _selected_quest_id


func get_displayed_quest_ids() -> Array[String]:
	return _displayed_quest_ids.duplicate()


func is_tracker_visible() -> bool:
	return _tracker_panel != null and _tracker_panel.visible


func get_tracker_title_text() -> String:
	return _tracker_title_label.text if _tracker_title_label != null else ""


func get_tracker_body_text() -> String:
	return _tracker_body_label.text if _tracker_body_label != null else ""


func get_detail_body_text() -> String:
	return _detail_body_label.text if _detail_body_label != null else ""


func handle_input(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		var joy_event: InputEventJoypadButton = event as InputEventJoypadButton
		if _journal_open and UiControlProfileCore.resolve_joypad_button_action(joy_event.button_index) == UiControlProfileCore.UiAction.CANCEL:
			close_journal()
			return true
		return false

	if event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event as InputEventKey
		match key_event.keycode:
			KEY_J:
				toggle_journal()
				return true
			KEY_ESCAPE:
				if _journal_open:
					close_journal()
					return true
			KEY_TAB:
				if _journal_open:
					set_filter_tab((_filter_tab + 1) % 3)
					return true
	return false


func refresh_ui() -> void:
	_ensure_ui()
	_refresh_tracker()
	_refresh_journal_panel()


func _ensure_ui() -> void:
	if _root != null:
		return

	_root = Control.new()
	_root.name = "QuestJournalHudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. Tracker compacto en esquina superior derecha
	_tracker_panel = PanelContainer.new()
	_tracker_panel.name = "ActiveQuestTracker"
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.anchor_left = 1.0
	_tracker_panel.anchor_top = 0.0
	_tracker_panel.anchor_right = 1.0
	_tracker_panel.anchor_bottom = 0.0
	_tracker_panel.offset_left = -310.0
	_tracker_panel.offset_top = 14.0
	_tracker_panel.offset_right = -14.0
	_tracker_panel.offset_bottom = 128.0
	_tracker_panel.visible = false
	_root.add_child(_tracker_panel)

	var tracker_vbox := VBoxContainer.new()
	tracker_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.add_child(tracker_vbox)

	_tracker_title_label = Label.new()
	_tracker_title_label.name = "TrackerTitle"
	_tracker_title_label.modulate = Color(1.0, 0.88, 0.42, 1.0)
	tracker_vbox.add_child(_tracker_title_label)

	_tracker_body_label = Label.new()
	_tracker_body_label.name = "TrackerBody"
	_tracker_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker_vbox.add_child(_tracker_body_label)

	# 2. Panel de Diario centrado (oculto por defecto)
	_journal_panel = PanelContainer.new()
	_journal_panel.name = "QuestJournalPanel"
	_journal_panel.anchor_left = 0.5
	_journal_panel.anchor_top = 0.5
	_journal_panel.anchor_right = 0.5
	_journal_panel.anchor_bottom = 0.5
	_journal_panel.offset_left = -300.0
	_journal_panel.offset_top = -190.0
	_journal_panel.offset_right = 300.0
	_journal_panel.offset_bottom = 190.0
	_journal_panel.visible = _journal_open
	_root.add_child(_journal_panel)

	var main_vbox := VBoxContainer.new()
	_journal_panel.add_child(main_vbox)

	var header_hbox := HBoxContainer.new()
	main_vbox.add_child(header_hbox)

	var header_title := Label.new()
	header_title.text = "DIARIO DE MISIONES"
	header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(header_title)

	var tab_names: Array[String] = ["Activas", "Completadas", "Todas"]
	for i in range(tab_names.size()):
		var btn := Button.new()
		btn.text = tab_names[i]
		var tab_idx: int = i
		btn.pressed.connect(func() -> void: set_filter_tab(tab_idx))
		header_hbox.add_child(btn)
		_tab_buttons.append(btn)

	var content_hbox := HBoxContainer.new()
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content_hbox)

	_quest_list_box = VBoxContainer.new()
	_quest_list_box.name = "QuestList"
	_quest_list_box.custom_minimum_size = Vector2(220.0, 0.0)
	content_hbox.add_child(_quest_list_box)

	var detail_vbox := VBoxContainer.new()
	detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_hbox.add_child(detail_vbox)

	_detail_title_label = Label.new()
	_detail_title_label.name = "DetailTitle"
	_detail_title_label.modulate = Color(1.0, 0.90, 0.50, 1.0)
	detail_vbox.add_child(_detail_title_label)

	_detail_body_label = Label.new()
	_detail_body_label.name = "DetailBody"
	_detail_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_vbox.add_child(_detail_body_label)


func _refresh_tracker() -> void:
	if _tracker_panel == null:
		return
	if _core == null:
		_tracker_panel.visible = false
		return
	var tracked: Dictionary = _core.get_tracked_quest()
	if tracked.is_empty():
		_tracker_panel.visible = false
		_tracker_title_label.text = ""
		_tracker_body_label.text = ""
		return

	_tracker_panel.visible = true
	var badge: String = "[PRINCIPAL]" if bool(tracked.get("is_main", false)) else "[SECUNDARIA]"
	_tracker_title_label.text = "%s %s" % [badge, str(tracked.get("title", ""))]

	var lines: PackedStringArray = PackedStringArray()
	if str(tracked.get("state", "")) == QuestJournalCore.STATE_READY_TO_TURN_IN:
		var npc_id: String = str(tracked.get("turn_in_npc_id", ""))
		lines.append("Lista para entregar" + (" (%s)" % npc_id if not npc_id.is_empty() else ""))
	else:
		var objectives: Array = tracked.get("objectives", [])
		for obj in objectives:
			var obj_dict: Dictionary = obj as Dictionary
			lines.append("- %s [%d/%d]" % [
				str(obj_dict.get("description", "")),
				int(obj_dict.get("current", 0)),
				int(obj_dict.get("target", 1)),
			])
	_tracker_body_label.text = "\n".join(lines)


func _refresh_journal_panel() -> void:
	if _journal_panel == null or _core == null:
		return

	for i in range(_tab_buttons.size()):
		_tab_buttons[i].disabled = (i == _filter_tab)

	for child in _quest_list_box.get_children():
		_quest_list_box.remove_child(child)
		child.free()

	var quests: Array[Dictionary] = []
	match _filter_tab:
		TAB_ACTIVE:
			quests = _core.get_active_and_ready_quests()
		TAB_COMPLETED:
			quests = _core.get_quests_by_state(QuestJournalCore.STATE_COMPLETED)
		_:
			quests = _core.get_all_quests()

	_displayed_quest_ids.clear()
	for q in quests:
		var qid: String = str(q.get("id", ""))
		_displayed_quest_ids.append(qid)
		var btn := Button.new()
		var prefix: String = "[P] " if bool(q.get("is_main", false)) else "[S] "
		btn.text = prefix + str(q.get("title", qid))
		btn.pressed.connect(func() -> void: select_quest(qid))
		_quest_list_box.add_child(btn)

	if _displayed_quest_ids.is_empty():
		_selected_quest_id = ""
		_detail_title_label.text = "Sin misiones"
		_detail_body_label.text = "No hay misiones en esta categoría."
		return

	if not _displayed_quest_ids.has(_selected_quest_id):
		_selected_quest_id = _displayed_quest_ids[0]

	var selected: Dictionary = _core.get_quest(_selected_quest_id)
	_detail_title_label.text = "%s (%s)" % [
		str(selected.get("title", "")),
		str(selected.get("state", "")),
	]

	var detail_lines: PackedStringArray = PackedStringArray()
	var desc: String = str(selected.get("description", ""))
	if not desc.is_empty():
		detail_lines.append(desc)
	detail_lines.append("Objetivos:")
	var objectives: Array = selected.get("objectives", [])
	for obj in objectives:
		var o: Dictionary = obj as Dictionary
		detail_lines.append("  • %s: %d/%d" % [
			str(o.get("description", "")),
			int(o.get("current", 0)),
			int(o.get("target", 1)),
		])
	var rewards: Dictionary = selected.get("rewards", {})
	detail_lines.append("Recompensa: %d XP | %d Guiles" % [
		int(rewards.get("xp", 0)),
		int(rewards.get("guiles", 0)),
	])
	_detail_body_label.text = "\n".join(detail_lines)


func _connect_core_signals() -> void:
	if _core == null:
		return
	if not _core.quest_accepted.is_connected(_on_quest_state_changed):
		_core.quest_accepted.connect(_on_quest_state_changed)
	if not _core.quest_objective_updated.is_connected(_on_objective_updated):
		_core.quest_objective_updated.connect(_on_objective_updated)
	if not _core.quest_ready_to_turn_in.is_connected(_on_quest_state_changed):
		_core.quest_ready_to_turn_in.connect(_on_quest_state_changed)
	if not _core.quest_completed.is_connected(_on_quest_completed):
		_core.quest_completed.connect(_on_quest_completed)
	if not _core.tracked_quest_changed.is_connected(_on_quest_state_changed):
		_core.tracked_quest_changed.connect(_on_quest_state_changed)


func _disconnect_core_signals() -> void:
	if _core == null:
		return
	if _core.quest_accepted.is_connected(_on_quest_state_changed):
		_core.quest_accepted.disconnect(_on_quest_state_changed)
	if _core.quest_objective_updated.is_connected(_on_objective_updated):
		_core.quest_objective_updated.disconnect(_on_objective_updated)
	if _core.quest_ready_to_turn_in.is_connected(_on_quest_state_changed):
		_core.quest_ready_to_turn_in.disconnect(_on_quest_state_changed)
	if _core.quest_completed.is_connected(_on_quest_completed):
		_core.quest_completed.disconnect(_on_quest_completed)
	if _core.tracked_quest_changed.is_connected(_on_quest_state_changed):
		_core.tracked_quest_changed.disconnect(_on_quest_state_changed)


func _on_quest_state_changed(_quest_id: String) -> void:
	refresh_ui()


func _on_objective_updated(_quest_id: String, _objective_id: String, _current: int, _target: int) -> void:
	refresh_ui()


func _on_quest_completed(_quest_id: String, _rewards: Dictionary) -> void:
	refresh_ui()
