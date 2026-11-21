class_name FakeCombatFeedback
extends CombatFeedbackPort
## Doble de prueba (Fake) para capturar eventos de combate, números de daño,
## derrotas y respawns en las pruebas unitarias headless.

var hit_events: Array[Dictionary] = []
var defeated_events: Array[Dictionary] = []
var respawned_events: Array[Dictionary] = []


func on_hit_landed(
	target_id: String,
	damage: int,
	world_position: Vector3,
	is_heavy_hit: bool,
	surface_material: String = "metal"
) -> void:
	hit_events.append({
		"target_id": target_id,
		"damage": damage,
		"world_position": world_position,
		"is_heavy_hit": is_heavy_hit,
		"surface_material": surface_material
	})


func on_target_defeated(target_id: String, world_position: Vector3) -> void:
	defeated_events.append({
		"target_id": target_id,
		"world_position": world_position
	})


func on_target_respawned(target_id: String, world_position: Vector3) -> void:
	respawned_events.append({
		"target_id": target_id,
		"world_position": world_position
	})
