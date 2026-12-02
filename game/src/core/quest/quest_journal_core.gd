class_name QuestJournalCore
extends RefCounted
## Motor puro de Misiones y Diario (FFCC PoC).
## Gestiona 1 misión principal lineal + misiones secundarias, objetivos (KILL, COLLECT, TALK, REACH),
## recompensas (XP, Guiles, Ítems) y hooks desacoplados para DialogueCore, ProgressionCore e InventoryCore.
## Cero dependencia de SceneTree o nodos de Godot.

signal quest_accepted(quest_id: String)
signal quest_objective_updated(quest_id: String, objective_id: String, current: int, target: int)
signal quest_ready_to_turn_in(quest_id: String)
signal quest_completed(quest_id: String, rewards_result: Dictionary)
signal tracked_quest_changed(quest_id: String)

const STATE_AVAILABLE: String = "AVAILABLE"
const STATE_ACTIVE: String = "ACTIVE"
const STATE_READY_TO_TURN_IN: String = "READY_TO_TURN_IN"
const STATE_COMPLETED: String = "COMPLETED"

const OBJ_KILL: String = "KILL"
const OBJ_COLLECT: String = "COLLECT"
const OBJ_TALK: String = "TALK"
const OBJ_REACH: String = "REACH"

const VALID_OBJECTIVE_TYPES: Array[String] = [
	OBJ_KILL,
	OBJ_COLLECT,
	OBJ_TALK,
	OBJ_REACH,
]

var _quests: Dictionary = {}
var _quest_order: Array[String] = []
var _tracked_quest_id: String = ""

var _progression: RefCounted = null
var _inventory: RefCounted = null
var _dialogue: DialogueCore = null


func bind_progression(progression: RefCounted) -> void:
	_progression = progression


func bind_inventory(inventory: RefCounted) -> void:
	_inventory = inventory


func bind_dialogue(dialogue: DialogueCore) -> void:
	if _dialogue != null and _dialogue.action_triggered.is_connected(handle_dialogue_action):
		_dialogue.action_triggered.disconnect(handle_dialogue_action)
	_dialogue = dialogue
	if _dialogue != null and not _dialogue.action_triggered.is_connected(handle_dialogue_action):
		_dialogue.action_triggered.connect(handle_dialogue_action)


func register_quest(quest_def: Dictionary) -> bool:
	var quest_id: String = str(quest_def.get("id", ""))
	if quest_id.is_empty() or _quests.has(quest_id):
		return false

	var raw_objectives: Array = quest_def.get("objectives", [])
	var parsed_objectives: Array[Dictionary] = []
	for idx in range(raw_objectives.size()):
		var raw_obj: Variant = raw_objectives[idx]
		if not (raw_obj is Dictionary):
			continue
		var obj_dict: Dictionary = raw_obj as Dictionary
		var obj_type: String = str(obj_dict.get("type", "")).to_upper()
		if not VALID_OBJECTIVE_TYPES.has(obj_type):
			continue
		var target_id: String = str(obj_dict.get("target_id", ""))
		if target_id.is_empty():
			continue
		var obj_id: String = str(obj_dict.get("id", "obj_%d" % idx))
		var target_count: int = maxi(1, int(obj_dict.get("target", 1)))
		var current_count: int = clampi(int(obj_dict.get("current", 0)), 0, target_count)
		parsed_objectives.append({
			"id": obj_id,
			"type": obj_type,
			"target_id": target_id,
			"description": str(obj_dict.get("description", target_id)),
			"current": current_count,
			"target": target_count,
		})

	var raw_prereqs: Array = quest_def.get("prereq_quest_ids", [])
	var prereqs: Array[String] = []
	for p in raw_prereqs:
		var pid: String = str(p)
		if not pid.is_empty():
			prereqs.append(pid)

	var raw_rewards: Variant = quest_def.get("rewards", {})
	var rewards_dict: Dictionary = raw_rewards as Dictionary if raw_rewards is Dictionary else {}
	var raw_items: Array = rewards_dict.get("items", [])
	var parsed_items: Array[Dictionary] = []
	for item_entry in raw_items:
		if item_entry is Dictionary:
			var item_dict: Dictionary = item_entry as Dictionary
			var item_id: String = str(item_dict.get("item_id", ""))
			if not item_id.is_empty():
				parsed_items.append({
					"category": str(item_dict.get("category", LootDropConfig.CATEGORY_CONSUMABLE)),
					"item_id": item_id,
					"amount": maxi(1, int(item_dict.get("amount", 1))),
				})

	var normalized: Dictionary = {
		"id": quest_id,
		"title": str(quest_def.get("title", quest_id)),
		"description": str(quest_def.get("description", "")),
		"is_main": bool(quest_def.get("is_main", false)),
		"giver_npc_id": str(quest_def.get("giver_npc_id", "")),
		"turn_in_npc_id": str(quest_def.get("turn_in_npc_id", quest_def.get("giver_npc_id", ""))),
		"prereq_quest_ids": prereqs,
		"state": STATE_AVAILABLE,
		"objectives": parsed_objectives,
		"rewards": {
			"xp": maxi(0, int(rewards_dict.get("xp", 0))),
			"guiles": maxi(0, int(rewards_dict.get("guiles", 0))),
			"items": parsed_items,
		},
	}

	_quests[quest_id] = normalized
	_quest_order.append(quest_id)
	return true


func has_quest(quest_id: String) -> bool:
	return _quests.has(quest_id)


func get_quest(quest_id: String) -> Dictionary:
	if not _quests.has(quest_id):
		return {}
	return (_quests[quest_id] as Dictionary).duplicate(true)


func get_quest_state(quest_id: String) -> String:
	if not _quests.has(quest_id):
		return ""
	return str((_quests[quest_id] as Dictionary).get("state", ""))


func get_all_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for qid in _quest_order:
		result.append((_quests[qid] as Dictionary).duplicate(true))
	return result


func get_quests_by_state(state: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		if str(q.get("state", "")) == state:
			result.append(q.duplicate(true))
	return result


func get_active_and_ready_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		var st: String = str(q.get("state", ""))
		if st == STATE_ACTIVE or st == STATE_READY_TO_TURN_IN:
			result.append(q.duplicate(true))
	return result


func get_main_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		if bool(q.get("is_main", false)):
			result.append(q.duplicate(true))
	return result


func get_side_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		if not bool(q.get("is_main", false)):
			result.append(q.duplicate(true))
	return result


func are_prerequisites_met(quest_id: String) -> bool:
	if not _quests.has(quest_id):
		return false
	var q: Dictionary = _quests[quest_id] as Dictionary
	var prereqs: Array = q.get("prereq_quest_ids", [])
	for p in prereqs:
		var pid: String = str(p)
		if get_quest_state(pid) != STATE_COMPLETED:
			return false
	return true


func can_accept_quest(quest_id: String) -> bool:
	if not _quests.has(quest_id):
		return false
	var q: Dictionary = _quests[quest_id] as Dictionary
	if str(q.get("state", "")) != STATE_AVAILABLE:
		return false
	if not are_prerequisites_met(quest_id):
		return false
	if bool(q.get("is_main", false)) and _has_other_active_main_quest(quest_id):
		return false
	return true


func accept_quest(quest_id: String) -> bool:
	if not can_accept_quest(quest_id):
		return false
	var q: Dictionary = _quests[quest_id] as Dictionary
	q["state"] = STATE_ACTIVE
	quest_accepted.emit(quest_id)

	if _tracked_quest_id.is_empty() or bool(q.get("is_main", false)):
		set_tracked_quest(quest_id)

	if _are_all_objectives_complete(q):
		q["state"] = STATE_READY_TO_TURN_IN
		quest_ready_to_turn_in.emit(quest_id)
	return true


func record_enemy_killed(enemy_id: String, amount: int = 1) -> int:
	return _advance_objectives_by_type(OBJ_KILL, enemy_id, amount)


func record_item_collected(item_id: String, amount: int = 1) -> int:
	return _advance_objectives_by_type(OBJ_COLLECT, item_id, amount)


func record_npc_talked(npc_id: String) -> int:
	return _advance_objectives_by_type(OBJ_TALK, npc_id, 1)


func record_zone_reached(zone_id: String) -> int:
	return _advance_objectives_by_type(OBJ_REACH, zone_id, 1)


func complete_quest(quest_id: String) -> bool:
	if not _quests.has(quest_id):
		return false
	var q: Dictionary = _quests[quest_id] as Dictionary
	if str(q.get("state", "")) != STATE_READY_TO_TURN_IN:
		return false

	q["state"] = STATE_COMPLETED
	var rewards_result: Dictionary = _grant_rewards(q.get("rewards", {}) as Dictionary)

	if _tracked_quest_id == quest_id:
		_select_fallback_tracked_quest()

	quest_completed.emit(quest_id, rewards_result)
	return true


func set_tracked_quest(quest_id: String) -> bool:
	if quest_id.is_empty():
		if _tracked_quest_id != "":
			_tracked_quest_id = ""
			tracked_quest_changed.emit("")
		return true
	if not _quests.has(quest_id):
		return false
	var st: String = get_quest_state(quest_id)
	if st != STATE_ACTIVE and st != STATE_READY_TO_TURN_IN:
		return false
	if _tracked_quest_id != quest_id:
		_tracked_quest_id = quest_id
		tracked_quest_changed.emit(_tracked_quest_id)
	return true


func get_tracked_quest_id() -> String:
	return _tracked_quest_id


func get_tracked_quest() -> Dictionary:
	if _tracked_quest_id.is_empty():
		return {}
	return get_quest(_tracked_quest_id)


func handle_dialogue_action(action_id: String, payload: Dictionary) -> bool:
	var qid: String = str(payload.get("quest_id", ""))
	match action_id:
		"accept_quest":
			return accept_quest(qid)
		"complete_quest":
			return complete_quest(qid)
		"talk_npc":
			var npc_id: String = str(payload.get("npc_id", ""))
			if npc_id.is_empty():
				return false
			return record_npc_talked(npc_id) > 0
		_:
			return false


func build_dialogue_context_flags() -> Dictionary:
	var flags: Dictionary = {}
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		var st: String = str(q.get("state", STATE_AVAILABLE))
		var prefix: String = "quest_%s_" % qid
		flags[prefix + "state"] = st
		flags[prefix + "available"] = (st == STATE_AVAILABLE and are_prerequisites_met(qid))
		flags[prefix + "active"] = (st == STATE_ACTIVE)
		flags[prefix + "ready"] = (st == STATE_READY_TO_TURN_IN)
		flags[prefix + "completed"] = (st == STATE_COMPLETED)
	return flags


func _advance_objectives_by_type(obj_type: String, target_id: String, amount: int) -> int:
	if target_id.is_empty() or amount <= 0:
		return 0
	var updated_count: int = 0
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		if str(q.get("state", "")) != STATE_ACTIVE:
			continue
		var objectives: Array = q.get("objectives", [])
		var quest_updated: bool = false
		for obj in objectives:
			var obj_dict: Dictionary = obj as Dictionary
			if str(obj_dict.get("type", "")) != obj_type:
				continue
			if str(obj_dict.get("target_id", "")) != target_id:
				continue
			var cur: int = int(obj_dict.get("current", 0))
			var tgt: int = int(obj_dict.get("target", 1))
			if cur >= tgt:
				continue
			var next_val: int = mini(tgt, cur + amount)
			obj_dict["current"] = next_val
			updated_count += 1
			quest_updated = true
			quest_objective_updated.emit(qid, str(obj_dict.get("id", "")), next_val, tgt)

		if quest_updated and _are_all_objectives_complete(q):
			q["state"] = STATE_READY_TO_TURN_IN
			quest_ready_to_turn_in.emit(qid)
	return updated_count


func _are_all_objectives_complete(quest_dict: Dictionary) -> bool:
	var objectives: Array = quest_dict.get("objectives", [])
	for obj in objectives:
		var obj_dict: Dictionary = obj as Dictionary
		if int(obj_dict.get("current", 0)) < int(obj_dict.get("target", 1)):
			return false
	return true


func _has_other_active_main_quest(exclude_quest_id: String) -> bool:
	for qid in _quest_order:
		if qid == exclude_quest_id:
			continue
		var q: Dictionary = _quests[qid] as Dictionary
		if not bool(q.get("is_main", false)):
			continue
		var st: String = str(q.get("state", ""))
		if st == STATE_ACTIVE or st == STATE_READY_TO_TURN_IN:
			return true
	return false


func _select_fallback_tracked_quest() -> void:
	var fallback_id: String = ""
	for qid in _quest_order:
		var q: Dictionary = _quests[qid] as Dictionary
		var st: String = str(q.get("state", ""))
		if st != STATE_ACTIVE and st != STATE_READY_TO_TURN_IN:
			continue
		if bool(q.get("is_main", false)):
			fallback_id = qid
			break
		if fallback_id.is_empty():
			fallback_id = qid
	_tracked_quest_id = fallback_id
	tracked_quest_changed.emit(_tracked_quest_id)


func _grant_rewards(rewards: Dictionary) -> Dictionary:
	var xp: int = maxi(0, int(rewards.get("xp", 0)))
	var guiles: int = maxi(0, int(rewards.get("guiles", 0)))
	var items: Array = rewards.get("items", [])

	var xp_granted: int = 0
	var guiles_granted: int = 0
	var items_granted: Array[Dictionary] = []

	if xp > 0 and _progression != null:
		if _progression.has_method("grant_party_xp"):
			_progression.call("grant_party_xp", xp)
			xp_granted = xp
		elif _progression.has_method("add_xp"):
			_progression.call("add_xp", xp)
			xp_granted = xp

	if _inventory != null and _inventory.has_method("add_item"):
		if guiles > 0:
			if bool(_inventory.call("add_item", LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, guiles)):
				guiles_granted = guiles
		for item_entry in items:
			if not (item_entry is Dictionary):
				continue
			var item_dict: Dictionary = item_entry as Dictionary
			var cat: String = str(item_dict.get("category", LootDropConfig.CATEGORY_CONSUMABLE))
			var iid: String = str(item_dict.get("item_id", ""))
			var amt: int = maxi(1, int(item_dict.get("amount", 1)))
			if not iid.is_empty() and bool(_inventory.call("add_item", cat, iid, amt)):
				items_granted.append({"category": cat, "item_id": iid, "amount": amt})

	return {
		"xp": xp_granted,
		"guiles": guiles_granted,
		"items": items_granted,
	}
