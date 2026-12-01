class_name SkillTreeCore
extends RefCounted
## Árbol de habilidades independiente por personaje con 3 ramas (Combate, Supervivencia, Magia).
## Gestiona nodos pasivos/estadísticos, prerequisitos y etiquetas extensibles para futuras mecánicas.

const BRANCH_COMBAT: String = "COMBAT"
const BRANCH_SURVIVAL: String = "SURVIVAL"
const BRANCH_MAGIC: String = "MAGIC"

const BRANCHES: Array[String] = [BRANCH_COMBAT, BRANCH_SURVIVAL, BRANCH_MAGIC]

var _role_id: String = ProgressionCore.ROLE_DURAZNO
var _nodes: Array[Dictionary] = []
var _nodes_by_id: Dictionary = {}
var _unlocked_ids: Dictionary = {}


func _init(role_id: String = ProgressionCore.ROLE_DURAZNO) -> void:
	_role_id = role_id if ProgressionCore.ROLE_PROFILES.has(role_id) else ProgressionCore.ROLE_DURAZNO
	_build_default_tree_for_role(_role_id)


func get_role_id() -> String:
	return _role_id


func get_all_nodes() -> Array[Dictionary]:
	return _nodes.duplicate(true)


func get_nodes_by_branch(branch: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for node in _nodes:
		if str(node.get("branch", "")) == branch:
			result.append(node.duplicate(true))
	return result


func get_node_data(node_id: String) -> Dictionary:
	if not _nodes_by_id.has(node_id):
		return {}
	return (_nodes_by_id[node_id] as Dictionary).duplicate(true)


func is_node_unlocked(node_id: String) -> bool:
	return bool(_unlocked_ids.get(node_id, false))


func get_unlocked_node_ids() -> Array[String]:
	var ids: Array[String] = []
	for node in _nodes:
		var nid: String = str(node.get("id", ""))
		if is_node_unlocked(nid):
			ids.append(nid)
	return ids


func can_unlock(node_id: String, available_sp: int) -> Dictionary:
	if not _nodes_by_id.has(node_id):
		return {"ok": false, "reason": "Nodo inexistente"}
	if is_node_unlocked(node_id):
		return {"ok": false, "reason": "Nodo ya desbloqueado"}

	var node: Dictionary = _nodes_by_id[node_id]
	var prereqs: Array = node.get("prerequisite_ids", [])
	for prereq in prereqs:
		if not is_node_unlocked(str(prereq)):
			return {"ok": false, "reason": "Falta prerequisito: %s" % str(prereq)}

	var cost: int = int(node.get("cost_sp", 1))
	if available_sp < cost:
		return {"ok": false, "reason": "SP insuficientes"}

	return {"ok": true, "reason": "Disponible"}


func unlock_node(node_id: String, progression: ProgressionCore) -> Dictionary:
	if progression == null:
		return {"ok": false, "reason": "ProgressionCore nulo"}
	var check: Dictionary = can_unlock(node_id, progression.get_available_sp())
	if not bool(check.get("ok", false)):
		return check

	var node: Dictionary = _nodes_by_id[node_id]
	var cost: int = int(node.get("cost_sp", 1))
	if not progression.spend_sp(cost):
		return {"ok": false, "reason": "No se pudo consumir SP"}

	_unlocked_ids[node_id] = true
	return {"ok": true, "reason": "Desbloqueado"}


func get_total_stat_bonuses() -> Dictionary:
	var hp_bonus: int = 0
	var atk_bonus: int = 0
	var def_bonus: int = 0
	var mag_bonus: int = 0

	for node in _nodes:
		var nid: String = str(node.get("id", ""))
		if not is_node_unlocked(nid):
			continue
		var mods: Dictionary = node.get("stat_modifiers", {})
		hp_bonus += int(mods.get("hp_bonus", 0))
		atk_bonus += int(mods.get("atk_bonus", 0))
		def_bonus += int(mods.get("def_bonus", 0))
		mag_bonus += int(mods.get("mag_bonus", 0))

	return {
		"hp_bonus": hp_bonus,
		"atk_bonus": atk_bonus,
		"def_bonus": def_bonus,
		"mag_bonus": mag_bonus,
	}


func get_unlocked_mechanic_flags() -> Array[String]:
	var flags: Array[String] = []
	for node in _nodes:
		var nid: String = str(node.get("id", ""))
		if not is_node_unlocked(nid):
			continue
		var node_flags: Array = node.get("mechanic_flags", [])
		for f in node_flags:
			var flag_str: String = str(f)
			if not flag_str.is_empty() and not flags.has(flag_str):
				flags.append(flag_str)
	return flags


func has_mechanic_flag(flag: String) -> bool:
	return get_unlocked_mechanic_flags().has(flag)


func _build_default_tree_for_role(role_id: String) -> void:
	_nodes.clear()
	_nodes_by_id.clear()
	_unlocked_ids.clear()

	if role_id == ProgressionCore.ROLE_CRUZADO:
		_add_node("cru_c1", BRANCH_COMBAT, 1, "Filo Firme", "+3 ATK físico.", 1, [], {"atk_bonus": 3}, [])
		_add_node("cru_c2", BRANCH_COMBAT, 2, "Impacto Pesado", "+5 ATK físico.", 1, ["cru_c1"], {"atk_bonus": 5}, [])
		_add_node("cru_c3", BRANCH_COMBAT, 3, "Voto del Cruzado", "+8 ATK y +10 HP.", 1, ["cru_c2"], {"atk_bonus": 8, "hp_bonus": 10}, ["cruzado_heavy_cleave"])

		_add_node("cru_s1", BRANCH_SURVIVAL, 1, "Coraza de Hierro", "+25 HP y +2 DEF.", 1, [], {"hp_bonus": 25, "def_bonus": 2}, [])
		_add_node("cru_s2", BRANCH_SURVIVAL, 2, "Baluarte", "+35 HP y +3 DEF.", 1, ["cru_s1"], {"hp_bonus": 35, "def_bonus": 3}, [])
		_add_node("cru_s3", BRANCH_SURVIVAL, 3, "Bastión Inquebrantable", "+50 HP y +5 DEF.", 1, ["cru_s2"], {"hp_bonus": 50, "def_bonus": 5}, ["cruzado_guard_poise"])

		_add_node("cru_m1", BRANCH_MAGIC, 1, "Sello Sagrado", "+2 MAG.", 1, [], {"mag_bonus": 2}, [])
		_add_node("cru_m2", BRANCH_MAGIC, 2, "Fervor Arcano", "+3 MAG y +15 HP.", 1, ["cru_m1"], {"mag_bonus": 3, "hp_bonus": 15}, [])
		_add_node("cru_m3", BRANCH_MAGIC, 3, "Luz Protectora", "+5 MAG y +2 DEF.", 1, ["cru_m2"], {"mag_bonus": 5, "def_bonus": 2}, ["cruzado_sanctuary_aura"])
	else:
		_add_node("dur_c1", BRANCH_COMBAT, 1, "Esgrima Ágil", "+3 ATK físico.", 1, [], {"atk_bonus": 3}, [])
		_add_node("dur_c2", BRANCH_COMBAT, 2, "Estocada Precisa", "+4 ATK físico.", 1, ["dur_c1"], {"atk_bonus": 4}, [])
		_add_node("dur_c3", BRANCH_COMBAT, 3, "Maestría Clavat", "+7 ATK y +15 HP.", 1, ["dur_c2"], {"atk_bonus": 7, "hp_bonus": 15}, ["durazno_combo_finisher_boost"])

		_add_node("dur_s1", BRANCH_SURVIVAL, 1, "Vitalidad de Viajero", "+20 HP y +1 DEF.", 1, [], {"hp_bonus": 20, "def_bonus": 1}, [])
		_add_node("dur_s2", BRANCH_SURVIVAL, 2, "Paso Ligero", "+25 HP y +2 DEF.", 1, ["dur_s1"], {"hp_bonus": 25, "def_bonus": 2}, [])
		_add_node("dur_s3", BRANCH_SURVIVAL, 3, "Resiliencia del Cristal", "+40 HP y +3 DEF.", 1, ["dur_s2"], {"hp_bonus": 40, "def_bonus": 3}, ["durazno_evade_recovery"])

		_add_node("dur_m1", BRANCH_MAGIC, 1, "Afinidad Magicite", "+3 MAG.", 1, [], {"mag_bonus": 3}, [])
		_add_node("dur_m2", BRANCH_MAGIC, 2, "Pulso Elemental", "+5 MAG.", 1, ["dur_m1"], {"mag_bonus": 5}, [])
		_add_node("dur_m3", BRANCH_MAGIC, 3, "Resonancia Arcana", "+8 MAG y +10 HP.", 1, ["dur_m2"], {"mag_bonus": 8, "hp_bonus": 10}, ["durazno_fast_ring_cast"])


func _add_node(
	id: String,
	branch: String,
	tier: int,
	title: String,
	description: String,
	cost_sp: int,
	prerequisite_ids: Array[String],
	stat_modifiers: Dictionary,
	mechanic_flags: Array[String]
) -> void:
	var node: Dictionary = {
		"id": id,
		"branch": branch,
		"tier": tier,
		"title": title,
		"description": description,
		"cost_sp": cost_sp,
		"prerequisite_ids": prerequisite_ids,
		"stat_modifiers": stat_modifiers,
		"mechanic_flags": mechanic_flags,
	}
	_nodes.append(node)
	_nodes_by_id[id] = node
