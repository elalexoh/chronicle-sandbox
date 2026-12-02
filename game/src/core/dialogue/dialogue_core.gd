class_name DialogueCore
extends RefCounted
## Motor puro de diálogo ramificado con elecciones, condiciones por contexto y hooks de acción
## (open_shop, open_forge, accept_quest, complete_quest). Cero dependencia de SceneTree.

signal dialogue_started(npc_id: String)
signal node_changed(node_data: Dictionary, visible_choices: Array[Dictionary])
signal choice_cursor_changed(cursor_index: int)
signal action_triggered(action_id: String, payload: Dictionary)
signal dialogue_ended(npc_id: String)

var _active: bool = false
var _npc_id: String = ""
var _nodes_by_id: Dictionary = {}
var _current_node_id: String = ""
var _choice_cursor: int = 0
var _context_flags: Dictionary = {}


func is_active() -> bool:
	return _active


func get_npc_id() -> String:
	return _npc_id


func get_current_node() -> Dictionary:
	if not _active or not _nodes_by_id.has(_current_node_id):
		return {}
	return (_nodes_by_id[_current_node_id] as Dictionary).duplicate(true)


func get_choice_cursor() -> int:
	return _choice_cursor


func set_context_flags(flags: Dictionary) -> void:
	_context_flags = flags.duplicate(true)


func set_context_flag(key: String, value: Variant) -> void:
	_context_flags[key] = value


func get_context_flags() -> Dictionary:
	return _context_flags.duplicate(true)


func start(npc_id: String, nodes: Array[Dictionary], start_node_id: String = "", context_flags: Dictionary = {}) -> bool:
	if nodes.is_empty():
		return false

	_nodes_by_id.clear()
	for node in nodes:
		var nid: String = str(node.get("id", ""))
		if not nid.is_empty():
			_nodes_by_id[nid] = node.duplicate(true)

	var first_id: String = start_node_id if not start_node_id.is_empty() else str(nodes[0].get("id", ""))
	if not _nodes_by_id.has(first_id):
		return false

	if not context_flags.is_empty():
		_context_flags = context_flags.duplicate(true)

	_active = true
	_npc_id = npc_id
	dialogue_started.emit(_npc_id)
	_enter_node(first_id)
	return true


func get_visible_choices() -> Array[Dictionary]:
	if not _active or not _nodes_by_id.has(_current_node_id):
		return []
	var node: Dictionary = _nodes_by_id[_current_node_id]
	var raw_choices: Array = node.get("choices", [])
	var out: Array[Dictionary] = []
	for c in raw_choices:
		if not (c is Dictionary):
			continue
		var choice_dict: Dictionary = c as Dictionary
		if _evaluate_condition(choice_dict.get("condition", null)):
			out.append(choice_dict.duplicate(true))
	return out


func move_cursor(step_dir: int) -> void:
	if not _active:
		return
	var choices: Array[Dictionary] = get_visible_choices()
	if choices.is_empty():
		_choice_cursor = 0
		return
	_choice_cursor = posmod(_choice_cursor + step_dir, choices.size())
	choice_cursor_changed.emit(_choice_cursor)


func confirm() -> void:
	if not _active:
		return
	var choices: Array[Dictionary] = get_visible_choices()
	if choices.is_empty():
		advance()
	else:
		select_choice(_choice_cursor)


func advance() -> void:
	if not _active or not _nodes_by_id.has(_current_node_id):
		return
	var node: Dictionary = _nodes_by_id[_current_node_id]
	var next_id: String = str(node.get("next_id", ""))
	if next_id.is_empty() or not _nodes_by_id.has(next_id):
		end_dialogue()
	else:
		_enter_node(next_id)


func select_choice(index: int) -> bool:
	if not _active:
		return false
	var choices: Array[Dictionary] = get_visible_choices()
	if index < 0 or index >= choices.size():
		return false
	var chosen: Dictionary = choices[index]
	var action_id: String = str(chosen.get("action_id", ""))
	if not action_id.is_empty():
		var payload: Dictionary = chosen.get("action_payload", {})
		action_triggered.emit(action_id, payload.duplicate(true))

	var next_id: String = str(chosen.get("next_id", ""))
	if next_id.is_empty() or not _nodes_by_id.has(next_id):
		end_dialogue()
	else:
		_enter_node(next_id)
	return true


func end_dialogue() -> void:
	if not _active:
		return
	var prev_npc: String = _npc_id
	_active = false
	_current_node_id = ""
	_choice_cursor = 0
	dialogue_ended.emit(prev_npc)


func _enter_node(node_id: String) -> void:
	_current_node_id = node_id
	_choice_cursor = 0
	var node: Dictionary = get_current_node()
	var on_enter_action: String = str(node.get("on_enter_action_id", ""))
	if not on_enter_action.is_empty():
		var payload: Dictionary = node.get("on_enter_action_payload", {})
		action_triggered.emit(on_enter_action, payload.duplicate(true))
	node_changed.emit(node, get_visible_choices())


func _evaluate_condition(condition: Variant) -> bool:
	if condition == null:
		return true
	if condition is Dictionary:
		var cond: Dictionary = condition as Dictionary
		if cond.is_empty():
			return true
		var flag_key: String = str(cond.get("flag", ""))
		if flag_key.is_empty():
			return true
		var expected: Variant = cond.get("equals", true)
		return _context_flags.get(flag_key, null) == expected
	return true
