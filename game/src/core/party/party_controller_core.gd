class_name PartyControllerCore
extends RefCounted
## Coordinador puro del Party Dual (Durazno y El Cruzado).
## Gestiona el cambio de líder en vivo, impide cambiar a un compañero caído,
## ejecuta auto-swap si el líder llega a 0 HP y detecta derrota total (party wipe).

var _roster: PartyRosterCore
var _active_leader_id: String = ProgressionCore.ROLE_DURAZNO


func _init(roster: PartyRosterCore = null) -> void:
	_roster = roster if roster != null else PartyRosterCore.new()
	_active_leader_id = _roster.get_active_member_id()


func get_roster() -> PartyRosterCore:
	return _roster


func get_active_leader_id() -> String:
	return _active_leader_id


func get_ally_id() -> String:
	return ProgressionCore.ROLE_CRUZADO if _active_leader_id == ProgressionCore.ROLE_DURAZNO else ProgressionCore.ROLE_DURAZNO


func is_member_alive(member_id: String) -> bool:
	var stats: ClavatStatsCore = _roster.get_member_stats(member_id)
	return stats != null and stats.is_alive()


func is_party_wiped() -> bool:
	return not is_member_alive(ProgressionCore.ROLE_DURAZNO) and not is_member_alive(ProgressionCore.ROLE_CRUZADO)


func switch_leader() -> bool:
	var candidate_id: String = get_ally_id()
	if not is_member_alive(candidate_id):
		return false
	_active_leader_id = candidate_id
	_roster.set_active_member_id(candidate_id)
	return true


func check_leader_ko_autoswap() -> Dictionary:
	if is_member_alive(_active_leader_id):
		return {"swapped": false, "wiped": false, "new_leader_id": _active_leader_id}

	var ally_id: String = get_ally_id()
	if is_member_alive(ally_id):
		_active_leader_id = ally_id
		_roster.set_active_member_id(ally_id)
		return {"swapped": true, "wiped": false, "new_leader_id": _active_leader_id}

	return {"swapped": false, "wiped": true, "new_leader_id": _active_leader_id}
