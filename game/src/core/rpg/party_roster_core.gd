class_name PartyRosterCore
extends RefCounted
## Contenedor puro del grupo del PoC (Durazno y El Cruzado).
## Mantiene fichas independientes de estadísticas, progresión y árbol de habilidades,
## y reparte la XP de combate/misiones al 100% para ambos personajes.

const MEMBER_IDS: Array[String] = [
	ProgressionCore.ROLE_DURAZNO,
	ProgressionCore.ROLE_CRUZADO,
]

var _members: Dictionary = {}
var _active_member_id: String = ProgressionCore.ROLE_DURAZNO


func _init(
	durazno_visual: CharacterVisualPort = null,
	cruzado_visual: CharacterVisualPort = null
) -> void:
	_members[ProgressionCore.ROLE_DURAZNO] = ClavatStatsCore.new(durazno_visual, ProgressionCore.ROLE_DURAZNO)
	_members[ProgressionCore.ROLE_CRUZADO] = ClavatStatsCore.new(cruzado_visual, ProgressionCore.ROLE_CRUZADO)


func get_member_ids() -> Array[String]:
	return MEMBER_IDS.duplicate()


func get_member_stats(member_id: String) -> ClavatStatsCore:
	return _members.get(member_id, null) as ClavatStatsCore


func get_active_member_id() -> String:
	return _active_member_id


func set_active_member_id(member_id: String) -> bool:
	if not _members.has(member_id):
		return false
	_active_member_id = member_id
	return true


func get_active_stats() -> ClavatStatsCore:
	return get_member_stats(_active_member_id)


func grant_party_xp(amount: int) -> Dictionary:
	if amount <= 0:
		return {"xp_granted": 0, "results": {}}
	var results: Dictionary = {}
	for member_id in MEMBER_IDS:
		var stats: ClavatStatsCore = get_member_stats(member_id)
		if stats != null:
			results[member_id] = stats.add_xp(amount)
	return {
		"xp_granted": amount,
		"results": results,
	}
