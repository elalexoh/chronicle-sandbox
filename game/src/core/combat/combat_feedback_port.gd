class_name CombatFeedbackPort
extends RefCounted
## Puerto/Contrato para emitir eventos visuales y sonoros de feedback retro NDS
## (números de daño flotantes, chispas de impacto, derrota y respawn de objetivos)
## sin acoplar la lógica de dominio al SceneTree de Godot.


func on_hit_landed(
	_target_id: String,
	_damage: int,
	_world_position: Vector3,
	_is_heavy_hit: bool,
	_surface_material: String = "metal"
) -> void:
	pass


func on_target_defeated(_target_id: String, _world_position: Vector3) -> void:
	pass


func on_target_respawned(_target_id: String, _world_position: Vector3) -> void:
	pass
