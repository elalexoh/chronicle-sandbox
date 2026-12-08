@tool
class_name WeightSwitchMarker
extends StageMarkerBase
## Marcador de interruptor de presión en el mapa.

@export var show_label: bool = true:
	set(val):
		show_label = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.75, 0.52, 0.22, 1.0)


func _create_editor_preview_node() -> Node3D:
	return build_blockout_preview_node(
		Vector3(1.35, 0.14, 1.35),
		get_marker_color(),
		"Placa de Peso",
		show_label
	)


func _create_helper_mesh() -> Mesh:
	return null
