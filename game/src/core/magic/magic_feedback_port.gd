class_name MagicFeedbackPort
extends RefCounted
## Contrato hacia la capa visual 3D para notificar cambios de Magicite activa,
## anillos fijados en el suelo (Ring Lock), lanzamientos de hechizos (Spell Stacking)
## y feedback cuando se intenta canalizar sin esferas.


func on_magicite_selected(
	_item_id: String,
	_display_name: String,
	_remaining_count: int
) -> void:
	pass


func on_ring_locked(
	_item_id: String,
	_position: Vector3,
	_locked_index: int
) -> void:
	pass


func on_spell_cast(
	_spell_data: Dictionary,
	_position: Vector3,
	_stacked_count: int
) -> void:
	pass


func on_empty_magicite_feedback(_selected_name: String, _world_position: Vector3) -> void:
	pass


func on_modular_spell_cast(
	_cast_state: CastState,
	_origin_pos: Vector3,
	_target_pos: Vector3,
	_aim_direction: Vector3
) -> void:
	pass
