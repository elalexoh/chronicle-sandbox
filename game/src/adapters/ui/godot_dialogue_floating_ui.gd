class_name GodotDialogueFloatingUI
extends Control
## Coordinador UI desacoplado para DialogueCore.
## Renderiza el texto y las elecciones directamente en el Label3D 3D sobre la cabeza del NPC
## (estética original de Cubito en HUB, sin paneles 2D invasivos) y muestra toasts de hooks.

signal dialogue_session_started()
signal dialogue_session_ended()
signal action_hook_triggered(action_id: String, payload: Dictionary)

var _dialogue_core: DialogueCore
var _active_npc: GodotNpcInteractable
var _camera: Camera3D

var _toast_label: Label
var _toast_timer: float = 0.0
var _stick_nav_y: bool = false


func _init() -> void:
	name = "DialogueFloatingUI"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func setup(dialogue_core: DialogueCore, camera_node: Camera3D = null) -> void:
	_dialogue_core = dialogue_core
	_camera = camera_node
	if _dialogue_core != null:
		if not _dialogue_core.node_changed.is_connected(_on_node_changed):
			_dialogue_core.node_changed.connect(_on_node_changed)
		if not _dialogue_core.choice_cursor_changed.is_connected(_on_cursor_changed):
			_dialogue_core.choice_cursor_changed.connect(_on_cursor_changed)
		if not _dialogue_core.action_triggered.is_connected(_on_action_triggered):
			_dialogue_core.action_triggered.connect(_on_action_triggered)
		if not _dialogue_core.dialogue_ended.is_connected(_on_dialogue_ended):
			_dialogue_core.dialogue_ended.connect(_on_dialogue_ended)


func set_camera(camera_node: Camera3D) -> void:
	_camera = camera_node


func start_npc_dialogue(npc: GodotNpcInteractable, context_flags: Dictionary = {}) -> bool:
	if _dialogue_core == null or npc == null:
		return false
	_active_npc = npc
	var nodes: Array[Dictionary] = npc.get_dialogue_nodes()
	var start_id: String = npc.get_start_node_id()
	var started: bool = _dialogue_core.start(npc.npc_id, nodes, start_id, context_flags)
	if started:
		dialogue_session_started.emit()
	return started


func get_dialogue_core() -> DialogueCore:
	return _dialogue_core


func _build_ui() -> void:
	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_top = 1.0
	_toast_label.anchor_bottom = 1.0
	_toast_label.offset_left = -260.0
	_toast_label.offset_right = 260.0
	_toast_label.offset_top = -70.0
	_toast_label.offset_bottom = -36.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate = Color(1.0, 0.92, 0.45, 1.0)
	add_child(_toast_label)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false


func _on_node_changed(node_data: Dictionary, visible_choices: Array[Dictionary]) -> void:
	if _active_npc != null and is_instance_valid(_active_npc) and _dialogue_core != null:
		_active_npc.set_active_dialogue_view(
			str(node_data.get("text", "")),
			visible_choices,
			_dialogue_core.get_choice_cursor()
		)


func _on_cursor_changed(idx: int) -> void:
	if _active_npc != null and is_instance_valid(_active_npc) and _dialogue_core != null:
		var node: Dictionary = _dialogue_core.get_current_node()
		_active_npc.set_active_dialogue_view(
			str(node.get("text", "")),
			_dialogue_core.get_visible_choices(),
			idx
		)


func _on_action_triggered(action_id: String, payload: Dictionary) -> void:
	if _toast_label != null:
		_toast_label.text = "[Acción Diálogo] %s %s" % [action_id, str(payload) if not payload.is_empty() else ""]
		_toast_label.visible = true
		_toast_timer = 2.6
	action_hook_triggered.emit(action_id, payload)


func _on_dialogue_ended(_npc_id: String) -> void:
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	dialogue_session_ended.emit()


func handle_input(event: InputEvent) -> bool:
	if _dialogue_core == null or not _dialogue_core.is_active():
		return false

	if event is InputEventJoypadButton and event.pressed:
		match UiControlProfileCore.resolve_joypad_button_action(event.button_index):
			UiControlProfileCore.UiAction.NAV_UP:
				_dialogue_core.move_cursor(-1)
			UiControlProfileCore.UiAction.NAV_DOWN:
				_dialogue_core.move_cursor(1)
			UiControlProfileCore.UiAction.CONFIRM:
				_dialogue_core.confirm()
			UiControlProfileCore.UiAction.CANCEL:
				_dialogue_core.end_dialogue()
		return true

	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		if event.axis_value >= 0.55 and not _stick_nav_y:
			_stick_nav_y = true
			_dialogue_core.move_cursor(1)
		elif event.axis_value <= -0.55 and not _stick_nav_y:
			_stick_nav_y = true
			_dialogue_core.move_cursor(-1)
		elif absf(event.axis_value) <= 0.25:
			_stick_nav_y = false
		return true

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_dialogue_core.move_cursor(-1)
			KEY_DOWN, KEY_S:
				_dialogue_core.move_cursor(1)
			KEY_E, KEY_J, KEY_ENTER, KEY_KP_ENTER:
				_dialogue_core.confirm()
			KEY_ESCAPE:
				_dialogue_core.end_dialogue()
		return true

	return false
