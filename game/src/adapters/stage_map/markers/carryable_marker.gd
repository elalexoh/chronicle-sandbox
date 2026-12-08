@tool
class_name CarryableMarker
extends StageMarkerBase
## Marcador de objeto transportable en el mapa (barril o llave de cristal).

@export var entity_id: String = ""
@export var display_name: String = "Barril":
	set(val):
		display_name = val
		_refresh_editor_visual()
@export_enum("BARREL", "CRYSTAL_KEY") var kind: String = "BARREL":
	set(val):
		kind = val
		_refresh_editor_visual()
@export var show_label: bool = true:
	set(val):
		show_label = val
		_refresh_editor_visual()
@export var use_blockout_only: bool = false:
	set(val):
		use_blockout_only = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.85, 0.58, 0.24, 1.0) if kind == "BARREL" else Color(0.25, 0.85, 1.0, 1.0)


func _create_helper_mesh() -> Mesh:
	return null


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
	if kind == "CRYSTAL_KEY":
		return build_blockout_preview_node(
			Vector3(0.45, 0.7, 0.45),
			Color(0.25, 0.85, 1.0, 1.0),
			display_name,
			show_label,
			Color(0.15, 0.65, 0.85, 1.0)
		)
	return build_blockout_preview_node(
		Vector3(0.7, 0.75, 0.7),
		Color(0.85, 0.58, 0.24, 1.0),
		display_name,
		show_label
	)
