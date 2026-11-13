@tool
class_name CombatTargetMarker
extends StageMarkerBase
## Marcador de objetivo de combate o enemigo en el mapa.

@export var target_id: String = ""
@export var display_name: String = "Enemigo"
@export var max_hp: int = 100
@export var defense: int = 0
@export var is_immortal: bool = false
@export var is_stationary: bool = false
@export var respawn_seconds: float = 3.0
@export_enum("AUTO", "ORC", "ORC_LARGE", "DUMMY", "CHEST") var model_kind: String = "AUTO":
	set(val):
		model_kind = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	if model_kind == "CHEST":
		return Color(0.9, 0.7, 0.2, 0.6)
	if is_immortal:
		return Color(0.5, 0.5, 0.5, 0.6)
	return Color(0.85, 0.25, 0.25, 0.6)


func _create_helper_mesh() -> Mesh:
	if model_kind == "CHEST":
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.7, 0.7)
		if _editor_helper != null:
			_editor_helper.position = Vector3(0.0, 0.35, 0.0)
		return box

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.4
	cylinder.bottom_radius = 0.4
	cylinder.height = 1.4
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.7, 0.0)
	return cylinder


func to_dict() -> Dictionary:
	var effective_id: String = target_id.strip_edges()
	if effective_id.is_empty():
		effective_id = String(name).to_snake_case()
	return {
		"id": effective_id,
		"display_name": display_name,
		"max_hp": max_hp,
		"defense": defense,
		"is_immortal": is_immortal,
		"is_stationary": is_stationary,
		"position": position,
		"respawn_seconds": respawn_seconds,
		"model_kind": model_kind,
	}
