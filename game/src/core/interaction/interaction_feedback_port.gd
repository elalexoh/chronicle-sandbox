class_name InteractionFeedbackPort
extends RefCounted
## Puerto/Contrato para emitir eventos visuales de levantar, apilar, lanzar
## y cambios en los puzzles de mazmorra sin acoplar el Core al SceneTree.


func on_entity_lifted(_entity_id: String, _display_name: String) -> void:
	pass


func on_lift_missed(_world_position: Vector3, _facing_rad: float) -> void:
	pass


func on_entity_stacked(_entity_id: String, _base_entity_id: String, _stack_level: int) -> void:
	pass


func on_entity_thrown(_entity_id: String, _direction: Vector3) -> void:
	pass


func on_puzzle_state_changed(
	_switch_pressed: bool,
	_pedestal_unlocked: bool,
	_gate_open: bool
) -> void:
	pass
