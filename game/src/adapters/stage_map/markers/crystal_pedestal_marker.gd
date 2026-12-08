@tool
class_name CrystalPedestalMarker
extends StageMarkerBase
## Marcador de pedestal para la llave de cristal en el mapa.

@export var show_label: bool = true:
	set(val):
		show_label = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.32, 0.48, 0.68, 1.0)


func _create_editor_preview_node() -> Node3D:
	return build_blockout_preview_node(
		Vector3(0.95, 0.65, 0.95),
		get_marker_color(),
		"Pedestal Cristal",
		show_label
	)


func _create_helper_mesh() -> Mesh:
	return null
