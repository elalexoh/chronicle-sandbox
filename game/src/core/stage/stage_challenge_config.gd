class_name StageChallengeConfig
extends RefCounted
## Configuración pura del reto de un Stage, definida desde el mapa editable.

const TYPE_NONE: String = "NONE"
const TYPE_REACH_ZONE: String = "REACH_ZONE"
const TYPE_DEFEAT_ENEMIES: String = "DEFEAT_ENEMIES"
const TYPE_OPEN_CHEST_AND_LOOT: String = "OPEN_CHEST_AND_LOOT"
const TYPE_SOLVE_PUZZLES: String = "SOLVE_PUZZLES"
const TYPE_CAST_ON_ALTAR: String = "CAST_ON_ALTAR"

const ALL_TYPES: Array[String] = [
	TYPE_NONE,
	TYPE_REACH_ZONE,
	TYPE_DEFEAT_ENEMIES,
	TYPE_OPEN_CHEST_AND_LOOT,
	TYPE_SOLVE_PUZZLES,
	TYPE_CAST_ON_ALTAR
]

var challenge_type: String = TYPE_NONE
## Parámetros: "count" (int), "chest_id" (String), "require_switch" (bool), "require_pedestal" (bool).
var params: Dictionary = {}
## Zonas objetivo de REACH_ZONE: {"id": String, "center": Vector3, "size_xz": Vector2, "require_jump": bool}.
var goal_zones: Array[Dictionary] = []


func _init(type_name: String = TYPE_NONE, challenge_params: Dictionary = {}) -> void:
	challenge_type = type_name if ALL_TYPES.has(type_name) else TYPE_NONE
	params = challenge_params.duplicate()


static func is_valid_type(type_name: String) -> bool:
	return ALL_TYPES.has(type_name)


func get_int_param(key: String, default_value: int = 0) -> int:
	return int(params.get(key, default_value))


func get_bool_param(key: String, default_value: bool = false) -> bool:
	return bool(params.get(key, default_value))


func get_string_param(key: String, default_value: String = "") -> String:
	return str(params.get(key, default_value))
