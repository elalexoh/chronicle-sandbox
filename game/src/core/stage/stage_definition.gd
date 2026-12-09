class_name StageDefinition
extends RefCounted
## Definición pura de un Stage generada a partir de un mapa editable (.tscn) por el adaptador lector.
## El Core solo consume estos datos; no conoce escenas ni nodos de Godot.

const MODEL_AUTO: String = "AUTO"
const MODEL_ORC: String = "ORC"
const MODEL_ORC_LARGE: String = "ORC_LARGE"
const MODEL_DUMMY: String = "DUMMY"
const MODEL_CHEST: String = "CHEST"

const DEFAULT_GATE_GAP_WIDTH: float = 3.5
const DEFAULT_NORTH_TRIGGER_MARGIN: float = 0.45
const DEFAULT_SOUTH_TRIGGER_MARGIN: float = 0.55
const DEFAULT_GATE_BLOCKER_SIZE: Vector3 = Vector3(3.2, 2.4, 0.45)

var stage_id: String = ""
var title: String = ""
var objective_text: String = ""
var objective_progress_text: String = ""
var completed_text: String = ""
var floor_color: Color = Color(0.36, 0.42, 0.24, 1.0)
var has_cyclops_geometry: bool = false

var floors: Array[StageBox] = []
var walls: Array[StageBox] = []
var elevation_blocks: Array[StageBox] = []

## Formato: {"id", "display_name", "max_hp", "defense", "is_immortal", "is_stationary",
## "position", "respawn_seconds", "model_kind"}
var combat_target_spawns: Array[Dictionary] = []
## Formato: {"id", "display_name", "kind", "position"}
var carryable_spawns: Array[Dictionary] = []

var has_weight_switch: bool = false
var weight_switch_position: Vector3 = Vector3.ZERO
var has_crystal_pedestal: bool = false
var crystal_pedestal_position: Vector3 = Vector3.ZERO
var has_magic_altar: bool = false
var magic_altar_position: Vector3 = Vector3.ZERO

## Formato de puertas: {"position": Vector3, "gap_width": float, "trigger_margin": float, "blocker_size": Vector3}
var has_north_gate: bool = false
var north_gate: Dictionary = {}
var has_south_gate: bool = false
var south_gate: Dictionary = {}

var has_entry_spawn: bool = false
var entry_spawn: Vector3 = Vector3.ZERO
var has_return_spawn: bool = false
var return_spawn: Vector3 = Vector3.ZERO

var challenge: StageChallengeConfig = StageChallengeConfig.new()


static func make_gate(
	position: Vector3,
	gap_width: float = DEFAULT_GATE_GAP_WIDTH,
	trigger_margin: float = DEFAULT_NORTH_TRIGGER_MARGIN,
	blocker_size: Vector3 = DEFAULT_GATE_BLOCKER_SIZE
) -> Dictionary:
	return {
		"position": position,
		"gap_width": gap_width,
		"trigger_margin": trigger_margin,
		"blocker_size": blocker_size
	}


func set_north_gate(gate: Dictionary) -> void:
	has_north_gate = true
	north_gate = gate


func set_south_gate(gate: Dictionary) -> void:
	has_south_gate = true
	south_gate = gate


func get_north_gate_position() -> Vector3:
	return north_gate.get("position", Vector3.ZERO)


func get_south_gate_position() -> Vector3:
	return south_gate.get("position", Vector3.ZERO)


## Spawn al entrar (desde el Sur). Si no existe, el validador lo completa.
func get_entry_spawn() -> Vector3:
	return entry_spawn


## Spawn al regresar desde el Norte. Si no existe, se usa el de entrada.
func get_return_spawn() -> Vector3:
	return return_spawn if has_return_spawn else entry_spawn


func get_bounds_rect() -> Rect2:
	return StageGeometryMath.union_rect(floors)


## Determina si un objetivo de combate se trata como cofre (por `model_kind` o, en AUTO, por prefijo de id).
static func is_chest_spawn(info: Dictionary) -> bool:
	var kind: String = str(info.get("model_kind", MODEL_AUTO))
	if kind == MODEL_CHEST:
		return true
	if kind == MODEL_AUTO:
		return str(info.get("id", "")).begins_with("treasure_chest")
	return false


## Reemplaza dinámicamente el contador "SALA X/Y:" por el índice actual y el total real de stages.
static func format_dynamic_stage_title(raw_title: String, stage_idx: int, total_stages: int) -> String:
	var total: int = maxi(1, total_stages)
	var current: int = clampi(stage_idx + 1, 1, total)
	if not raw_title.begins_with("SALA "):
		return raw_title
	var colon_idx: int = raw_title.find(":")
	if colon_idx < 0:
		return raw_title
	var prefix: String = raw_title.substr(0, colon_idx)
	var suffix: String = raw_title.substr(colon_idx)
	if prefix.find("FINAL") >= 0:
		return "SALA %d/%d (FINAL)%s" % [current, total, suffix]
	return "SALA %d/%d%s" % [current, total, suffix]
