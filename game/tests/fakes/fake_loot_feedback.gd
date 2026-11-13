class_name FakeLootFeedback
extends LootFeedbackPort
## Doble de prueba (Fake) para capturar eventos de aparición y recolección de botín
## en pruebas unitarias headless.

var spawned_events: Array[Dictionary] = []
var collected_events: Array[Dictionary] = []


func on_loot_spawned(
	drop_id: int,
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	world_position: Vector3
) -> void:
	spawned_events.append({
		"drop_id": drop_id,
		"category": category,
		"item_id": item_id,
		"display_name": display_name,
		"amount": amount,
		"world_position": world_position
	})


func on_loot_collected(
	drop_id: int,
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	world_position: Vector3
) -> void:
	collected_events.append({
		"drop_id": drop_id,
		"category": category,
		"item_id": item_id,
		"display_name": display_name,
		"amount": amount,
		"world_position": world_position
	})
