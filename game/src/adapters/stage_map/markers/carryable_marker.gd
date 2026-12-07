@tool
class_name CarryableMarker
extends StageMarkerBase
## Marcador de objeto transportable en el mapa (barril o llave de cristal).

@export var entity_id: String = ""
@export var display_name: String = "Barril"
@export_enum("BARREL", "CRYSTAL_KEY") var kind: String = "BARREL":
	set(val):
		kind = val
		_refresh_editor_visual()
@export var use_blockout_only: bool = false:
	set(val):
		use_blockout_only = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.8, 0.55, 0.2, 0.6) if kind == "BARREL" else Color(0.2, 0.8, 0.95, 0.6)


func _create_helper_mesh() -> Mesh:
	if kind == "CRYSTAL_KEY":
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.8, 0.5)
		if _editor_helper != null:
			_editor_helper.position = Vector3(0.0, 0.4, 0.0)
		return box

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.35
	cylinder.bottom_radius = 0.35
	cylinder.height = 0.8
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.4, 0.0)
	return cylinder


func to_dict() -> Dictionary:
	var effective_id: String = entity_id.strip_edges()
	if effective_id.is_empty():
		effective_id = String(name).to_snake_case()
	return {
		"id": effective_id,
		"display_name": display_name,
		"kind": kind,
		"position": position,
	}


func _create_editor_preview_node() -> Node3D:
	if use_blockout_only:
		return null
	if kind == "CRYSTAL_KEY":
		return instantiate_preview_scene("res://assets/models/props/kaykit_key.glb", Vector3(0.85, 0.85, 0.85), Vector3(0.0, 0.35, 0.0))
	return instantiate_preview_scene("res://assets/models/kenney_dungeon/barrel.glb")
