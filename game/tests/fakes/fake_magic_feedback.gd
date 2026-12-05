class_name FakeMagicFeedback
extends MagicFeedbackPort
## Doble de prueba (Fake) para capturar eventos de selección de Magicite,
## anillos fijados (Ring Lock) y lanzamientos de hechizos (Spell Stacking) en tests unitarios.

var selected_events: Array[Dictionary] = []
var ring_locked_events: Array[Dictionary] = []
var spell_cast_events: Array[Dictionary] = []
var empty_feedback_events: Array[Dictionary] = []
var modular_cast_events: Array[Dictionary] = []


func on_magicite_selected(
	item_id: String,
	display_name: String,
	remaining_count: int
) -> void:
	selected_events.append({
		"item_id": item_id,
		"display_name": display_name,
		"remaining_count": remaining_count
	})


func on_ring_locked(
	item_id: String,
	position: Vector3,
	locked_index: int
) -> void:
	ring_locked_events.append({
		"item_id": item_id,
		"position": position,
		"locked_index": locked_index
	})


func on_spell_cast(
	spell_data: Dictionary,
	position: Vector3,
	stacked_count: int
) -> void:
	spell_cast_events.append({
		"spell_data": spell_data,
		"position": position,
		"stacked_count": stacked_count
	})


func on_empty_magicite_feedback(selected_name: String, world_position: Vector3) -> void:
	empty_feedback_events.append({
		"selected_name": selected_name,
		"world_position": world_position
	})


func on_modular_spell_cast(
	cast_state: CastState,
	origin_pos: Vector3,
	target_pos: Vector3,
	aim_direction: Vector3
) -> void:
	modular_cast_events.append({
		"cast_state": cast_state,
		"origin_pos": origin_pos,
		"target_pos": target_pos,
		"aim_direction": aim_direction
	})
