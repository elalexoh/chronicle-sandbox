class_name TutorialStageDirectorCore
extends RefCounted
## Director puro de la Mazmorra Tutorial basada en secuencias de StageDefinition.
## Cada Stage posee su propia geometría, spawns, puertas y reto evaluado por StageChallengeEvaluatorCore.

var _stages: Array[StageDefinition] = []
var _evaluators: Array[StageChallengeEvaluatorCore] = []
var _completed_stages: Array[bool] = []
var _current_stage: int = 0
var _gate_rearm_pending: bool = false
var _rearm_origin_pos: Vector3 = Vector3.ZERO
var loop_sequence: bool = true


func _init(stages: Array = [], starting_stage: int = 0) -> void:
	if not stages.is_empty():
		for item in stages:
			if item is StageDefinition:
				_stages.append(item)
		_current_stage = clampi(starting_stage, 0, maxi(0, _stages.size() - 1))
	else:
		_populate_default_stages()
		_current_stage = clampi(starting_stage, 0, _stages.size() - 1)

	_setup_evaluators()


func get_stage_count() -> int:
	return _stages.size()


func get_current_stage() -> int:
	return _current_stage


func get_current_definition() -> StageDefinition:
	if _current_stage >= 0 and _current_stage < _stages.size():
		return _stages[_current_stage]
	return null


func is_stage_completed(stage_idx: int) -> bool:
	if stage_idx < 0 or stage_idx >= _completed_stages.size():
		return false
	return _completed_stages[stage_idx]


func is_current_stage_completed() -> bool:
	return is_stage_completed(_current_stage)


func is_north_gate_open() -> bool:
	return is_current_stage_completed()


func can_return_south() -> bool:
	return _current_stage > 0


func get_stage_title(stage_idx: int = -1) -> String:
	var idx: int = _current_stage if stage_idx < 0 else stage_idx
	if idx >= 0 and idx < _stages.size():
		return _stages[idx].title
	return "STAGE TUTORIAL"


func get_stage_objective_text() -> String:
	if _current_stage >= 0 and _current_stage < _evaluators.size():
		var def: StageDefinition = _stages[_current_stage]
		return _evaluators[_current_stage].format_objective(def, _current_stage, _stages.size())
	return ""


func evaluate_stage_progress(
	player_pos: Vector3,
	is_on_floor: bool,
	combat_targets: Array[CombatTargetCore],
	inventory: InventoryCore = null,
	puzzle_core: DungeonPuzzleCore = null,
	magic_caster: MagicCasterCore = null
) -> Dictionary:
	if _stages.is_empty():
		return {
			"changed": false,
			"new_stage": _current_stage,
			"spawn_position": player_pos,
			"direction": "NONE"
		}

	var curr_def: StageDefinition = _stages[_current_stage]
	var curr_eval: StageChallengeEvaluatorCore = _evaluators[_current_stage]

	## 1. Evaluar si se cumple la condición del reto en el Stage actual
	if not _completed_stages[_current_stage]:
		var ok: bool = curr_eval.evaluate(
			player_pos,
			is_on_floor,
			combat_targets,
			inventory,
			puzzle_core,
			magic_caster
		)
		if ok:
			_completed_stages[_current_stage] = true

	var inside_north: bool = is_north_gate_open() and curr_def.has_north_gate and _is_inside_north_gate(player_pos, curr_def)
	var inside_south: bool = can_return_south() and curr_def.has_south_gate and _is_inside_south_gate(player_pos, curr_def)

	if _gate_rearm_pending:
		if (not inside_north and not inside_south) or player_pos.distance_to(_rearm_origin_pos) > 1.5:
			_gate_rearm_pending = false
		else:
			return {
				"changed": false,
				"new_stage": _current_stage,
				"spawn_position": player_pos,
				"direction": "NONE"
			}

	## 2. Evaluar cruce del portal Norte
	if inside_north:
		if _current_stage < (_stages.size() - 1):
			_current_stage += 1
		elif loop_sequence:
			_current_stage = 0
		else:
			return {
				"changed": false,
				"new_stage": _current_stage,
				"spawn_position": player_pos,
				"direction": "NONE"
			}
		_gate_rearm_pending = true
		_rearm_origin_pos = player_pos
		var next_def: StageDefinition = _stages[_current_stage]
		return {
			"changed": true,
			"new_stage": _current_stage,
			"spawn_position": next_def.get_entry_spawn(),
			"direction": "NORTH"
		}

	## 3. Evaluar cruce del portal Sur
	if inside_south:
		_current_stage -= 1
		_gate_rearm_pending = true
		_rearm_origin_pos = player_pos
		var prev_def: StageDefinition = _stages[_current_stage]
		return {
			"changed": true,
			"new_stage": _current_stage,
			"spawn_position": prev_def.get_return_spawn(),
			"direction": "SOUTH"
		}

	return {
		"changed": false,
		"new_stage": _current_stage,
		"spawn_position": player_pos,
		"direction": "NONE"
	}


func _is_inside_north_gate(player_pos: Vector3, curr_def: StageDefinition) -> bool:
	var n_gate: Dictionary = curr_def.north_gate
	var n_pos: Vector3 = n_gate.get("position", Vector3(0.0, 0.0, -4.8))
	var n_gap_half: float = float(n_gate.get("gap_width", StageDefinition.DEFAULT_GATE_GAP_WIDTH)) * 0.5
	var n_margin: float = float(n_gate.get("trigger_margin", StageDefinition.DEFAULT_NORTH_TRIGGER_MARGIN))
	return player_pos.z <= (n_pos.z + n_margin) and absf(player_pos.x - n_pos.x) <= n_gap_half


func _is_inside_south_gate(player_pos: Vector3, curr_def: StageDefinition) -> bool:
	var s_gate: Dictionary = curr_def.south_gate
	var s_pos: Vector3 = s_gate.get("position", Vector3(0.0, 0.0, 5.2))
	var s_gap_half: float = float(s_gate.get("gap_width", StageDefinition.DEFAULT_GATE_GAP_WIDTH)) * 0.5
	var s_margin: float = float(s_gate.get("trigger_margin", StageDefinition.DEFAULT_SOUTH_TRIGGER_MARGIN))
	return player_pos.z >= (s_pos.z - s_margin) and absf(player_pos.x - s_pos.x) <= s_gap_half


func _populate_default_stages() -> void:
	_stages.clear()
	for i in range(5):
		_stages.append(StageDefinitionBuilder.tutorial_stage(i))


func _setup_evaluators() -> void:
	_evaluators.clear()
	_completed_stages.clear()
	for s in _stages:
		var ev := StageChallengeEvaluatorCore.new(s.challenge)
		_evaluators.append(ev)
		_completed_stages.append(ev.is_completed())
