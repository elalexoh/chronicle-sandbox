class_name FakeInteractionFeedback
extends InteractionFeedbackPort
## Doble de prueba (Fake) para capturar eventos de Lift & Carry y Puzzles
## en pruebas unitarias headless.

var lifted_events: Array[Dictionary] = []
var missed_lift_events: Array[Dictionary] = []
var stacked_events: Array[Dictionary] = []
var thrown_events: Array[Dictionary] = []
var puzzle_events: Array[Dictionary] = []


func on_entity_lifted(entity_id: String, display_name: String) -> void:
	lifted_events.append({
		"entity_id": entity_id,
		"display_name": display_name
	})


func on_lift_missed(world_position: Vector3, facing_rad: float) -> void:
	missed_lift_events.append({
		"world_position": world_position,
		"facing_rad": facing_rad
	})


func on_entity_stacked(entity_id: String, base_entity_id: String, stack_level: int) -> void:
	stacked_events.append({
		"entity_id": entity_id,
		"base_entity_id": base_entity_id,
		"stack_level": stack_level
	})


func on_entity_thrown(entity_id: String, direction: Vector3) -> void:
	thrown_events.append({
		"entity_id": entity_id,
		"direction": direction
	})


func on_puzzle_state_changed(
	switch_pressed: bool,
	pedestal_unlocked: bool,
	gate_open: bool
) -> void:
	puzzle_events.append({
		"switch_pressed": switch_pressed,
		"pedestal_unlocked": pedestal_unlocked,
		"gate_open": gate_open
	})
