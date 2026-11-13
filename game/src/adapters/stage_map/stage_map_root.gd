@tool
class_name StageMapRoot
extends Node3D
## Nodo raíz de una escena de mapa editable (.tscn).
## Expone en el Inspector de Godot la configuración de título, textos de objetivo, color y tipo de reto.

@export var stage_title: String = "Stage"
@export_multiline var objective_text: String = "Reto: Completa el objetivo de la sala."
@export_multiline var objective_progress_text: String = ""
@export_multiline var completed_text: String = ""
@export var floor_color: Color = Color(0.36, 0.42, 0.24, 1.0)

@export_enum("NONE", "REACH_ZONE", "DEFEAT_ENEMIES", "OPEN_CHEST_AND_LOOT", "SOLVE_PUZZLES", "CAST_ON_ALTAR") var challenge_type: String = "NONE"

@export_group("Parámetros del Reto")
@export var challenge_enemy_count: int = 0
@export var challenge_chest_id: String = ""
@export var challenge_require_switch: bool = true
@export var challenge_require_pedestal: bool = true


func build_challenge_config() -> StageChallengeConfig:
	var params: Dictionary = {}
	match challenge_type:
		"DEFEAT_ENEMIES":
			params["count"] = challenge_enemy_count
		"OPEN_CHEST_AND_LOOT":
			params["chest_id"] = challenge_chest_id
		"SOLVE_PUZZLES":
			params["require_switch"] = challenge_require_switch
			params["require_pedestal"] = challenge_require_pedestal

	return StageChallengeConfig.new(challenge_type, params)
