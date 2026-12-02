@tool
class_name WeightSwitchMarker
extends StageMarkerBase
## Marcador de interruptor de presión en el mapa.


func get_marker_color() -> Color:
	return Color(0.4, 0.45, 0.85, 0.6)


func _create_editor_preview_node() -> Node3D:
	return instantiate_preview_scene("res://assets/models/kenney_dungeon/trap.glb")


func _create_helper_mesh() -> Mesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.65
	cylinder.bottom_radius = 0.65
	cylinder.height = 0.1
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.05, 0.0)
	return cylinder
