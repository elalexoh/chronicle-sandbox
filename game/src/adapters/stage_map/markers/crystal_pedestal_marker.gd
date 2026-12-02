@tool
class_name CrystalPedestalMarker
extends StageMarkerBase
## Marcador de pedestal para la llave de cristal en el mapa.


func get_marker_color() -> Color:
	return Color(0.7, 0.3, 0.85, 0.6)


func _create_editor_preview_node() -> Node3D:
	return instantiate_preview_scene("res://assets/models/kenney_dungeon/column.glb")


func _create_helper_mesh() -> Mesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.4
	cylinder.bottom_radius = 0.45
	cylinder.height = 0.9
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.45, 0.0)
	return cylinder
