@tool
class_name MagicAltarMarker
extends StageMarkerBase
## Marcador de altar elemental en el mapa.


func get_marker_color() -> Color:
	return Color(0.2, 0.8, 0.85, 0.6)


func _create_helper_mesh() -> Mesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.6
	cylinder.height = 1.1
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.55, 0.0)
	return cylinder


func _create_editor_preview_node() -> Node3D:
	return instantiate_preview_scene("res://src/scenes/props/chronicle_prop.tscn")
