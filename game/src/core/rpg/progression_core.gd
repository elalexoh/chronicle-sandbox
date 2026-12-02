class_name ProgressionCore
extends RefCounted
## Motor puro de progresión RPG: experiencia (XP), subida de niveles y puntos de habilidad (SP).
## Soporta roles diferenciados para Durazno y El Cruzado hasta el tope del PoC (Nivel 10).

const ROLE_DURAZNO: String = "durazno"
const ROLE_CRUZADO: String = "cruzado"

const MIN_LEVEL: int = 1
const MAX_LEVEL: int = 10
const SP_PER_LEVEL: int = 1
const BASE_XP_STEP: int = 50

const ROLE_PROFILES: Dictionary = {
	ROLE_DURAZNO: {
		"name": "Durazno",
		"base_hp": 120,
		"base_atk": 14,
		"base_def": 8,
		"base_mag": 12,
		"growth_hp": 12,
		"growth_atk": 2,
		"growth_def": 1,
		"growth_mag": 2,
	},
	ROLE_CRUZADO: {
		"name": "El Cruzado",
		"base_hp": 160,
		"base_atk": 16,
		"base_def": 13,
		"base_mag": 7,
		"growth_hp": 18,
		"growth_atk": 2,
		"growth_def": 2,
		"growth_mag": 1,
	},
}

var _role_id: String = ROLE_DURAZNO
var _level: int = MIN_LEVEL
var _xp: int = 0
var _available_sp: int = 0


func _init(role_id: String = ROLE_DURAZNO) -> void:
	_role_id = role_id if ROLE_PROFILES.has(role_id) else ROLE_DURAZNO


func get_role_id() -> String:
	return _role_id


func get_role_name() -> String:
	return str(ROLE_PROFILES[_role_id].get("name", "Durazno"))


func get_level() -> int:
	return _level


func get_xp() -> int:
	return _xp


func get_available_sp() -> int:
	return _available_sp


static func get_xp_required_for_level(target_level: int) -> int:
	var clamped: int = clampi(target_level, MIN_LEVEL, MAX_LEVEL)
	if clamped <= MIN_LEVEL:
		return 0
	return BASE_XP_STEP * (clamped - 1) * clamped


func get_xp_for_next_level() -> int:
	if _level >= MAX_LEVEL:
		return get_xp_required_for_level(MAX_LEVEL)
	return get_xp_required_for_level(_level + 1)


func get_xp_remaining_to_next_level() -> int:
	if _level >= MAX_LEVEL:
		return 0
	return maxi(0, get_xp_for_next_level() - _xp)


func add_xp(amount: int) -> Dictionary:
	var old_level: int = _level
	if amount <= 0 or _level >= MAX_LEVEL:
		return {
			"leveled_up": false,
			"old_level": old_level,
			"new_level": _level,
			"sp_gained": 0,
		}

	var max_xp: int = get_xp_required_for_level(MAX_LEVEL)
	_xp = mini(_xp + amount, max_xp)
	var sp_gained: int = 0

	while _level < MAX_LEVEL and _xp >= get_xp_required_for_level(_level + 1):
		_level += 1
		_available_sp += SP_PER_LEVEL
		sp_gained += SP_PER_LEVEL

	return {
		"leveled_up": _level > old_level,
		"old_level": old_level,
		"new_level": _level,
		"sp_gained": sp_gained,
	}


func spend_sp(amount: int) -> bool:
	if amount <= 0 or _available_sp < amount:
		return false
	_available_sp -= amount
	return true


func get_base_max_hp() -> int:
	var profile: Dictionary = ROLE_PROFILES[_role_id]
	return int(profile["base_hp"]) + (_level - 1) * int(profile["growth_hp"])


func get_base_atk() -> int:
	var profile: Dictionary = ROLE_PROFILES[_role_id]
	return int(profile["base_atk"]) + (_level - 1) * int(profile["growth_atk"])


func get_base_def() -> int:
	var profile: Dictionary = ROLE_PROFILES[_role_id]
	return int(profile["base_def"]) + (_level - 1) * int(profile["growth_def"])


func get_base_mag() -> int:
	var profile: Dictionary = ROLE_PROFILES[_role_id]
	return int(profile["base_mag"]) + (_level - 1) * int(profile["growth_mag"])
