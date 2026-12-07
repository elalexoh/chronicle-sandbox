class_name PuzzleGateGraphCore
extends RefCounted
## Evaluador puro de compuertas lógicas (AND / OR) para puzzles multi-nodo.
## Conecta N entradas identificadas por ID (placas, pedestales, receptores elementales)
## hacia múltiples salidas (rejas de puerta, cofres opcionales, puentes).

const OP_AND: String = "AND"
const OP_OR: String = "OR"

var _inputs: Dictionary = {} ## input_id: String -> bool
var _gates: Dictionary = {} ## output_id: String -> { "operator": String, "inputs": Array[String] }
var _outputs: Dictionary = {} ## output_id: String -> bool


func set_input_state(input_id: String, active: bool) -> void:
	if input_id == "":
		return
	_inputs[input_id] = active


func get_input_state(input_id: String) -> bool:
	return bool(_inputs.get(input_id, false))


func register_gate(output_id: String, operator_mode: String, input_ids: Array[String]) -> void:
	if output_id == "":
		return
	var normalized_op: String = OP_OR if operator_mode.strip_edges().to_upper() == OP_OR else OP_AND
	var clean_inputs: Array[String] = []
	for id in input_ids:
		if id != "" and not clean_inputs.has(id):
			clean_inputs.append(id)
	_gates[output_id] = {
		"operator": normalized_op,
		"inputs": clean_inputs
	}
	_evaluate_single_gate(output_id)


func is_output_open(output_id: String) -> bool:
	return bool(_outputs.get(output_id, false))


func evaluate_all() -> Dictionary:
	var changed_outputs: Dictionary = {}
	for output_id in _gates:
		var prev: bool = bool(_outputs.get(output_id, false))
		var next: bool = _evaluate_single_gate(output_id)
		if next != prev:
			changed_outputs[output_id] = next
	return changed_outputs


func _evaluate_single_gate(output_id: String) -> bool:
	var gate_def: Dictionary = _gates.get(output_id, {})
	if gate_def.is_empty():
		_outputs[output_id] = false
		return false

	var op: String = str(gate_def.get("operator", OP_AND))
	var input_ids: Array[String] = gate_def.get("inputs", [])
	if input_ids.is_empty():
		_outputs[output_id] = true
		return true

	var result: bool = (op == OP_AND)
	for id in input_ids:
		var active: bool = bool(_inputs.get(id, false))
		if op == OP_AND and not active:
			result = false
			break
		if op == OP_OR and active:
			result = true
			break

	_outputs[output_id] = result
	return result


func reset_all() -> void:
	for id in _inputs:
		_inputs[id] = false
	for output_id in _outputs:
		_outputs[output_id] = false
