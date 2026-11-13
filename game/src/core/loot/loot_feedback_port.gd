class_name LootFeedbackPort
extends RefCounted
## Puerto/Contrato para emitir eventos visuales de aparición y recolección de drops físicos
## sin acoplar la lógica de dominio al SceneTree de Godot.


func on_loot_spawned(
	_drop_id: int,
	_category: String,
	_item_id: String,
	_display_name: String,
	_amount: int,
	_world_position: Vector3
) -> void:
	pass


func on_loot_collected(
	_drop_id: int,
	_category: String,
	_item_id: String,
	_display_name: String,
	_amount: int,
	_world_position: Vector3
) -> void:
	pass
