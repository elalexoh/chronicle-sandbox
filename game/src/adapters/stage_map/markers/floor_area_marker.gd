@tool
class_name FloorAreaMarker
extends StageMarkerBase
## Marcador de suelo editable. Su posición (X, Z) y altura Y definen el plano caminable superior.
## `thickness` define el grosor de la placa hacia abajo.

@export var size_xz: Vector2 = Vector2(12.0, 10.0):
	set(val):
		size_xz = val
		_refresh_editor_visual()

@export var thickness: float = 0.5:
	set(val):
		thickness = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.25, 0.55, 0.35, 0.45)


func _create_helper_mesh() -> Mesh:
	return null


func to_stage_box(marker_id: String) -> StageBox:
	var sz := Vector3(size_xz.x, thickness, size_xz.y)
	var snapped_box := StageGeometryMath.snap_box_yaw(sz, rotation.y)
	var final_size: Vector3 = snapped_box["size"]
	var center := Vector3(position.x, position.y - (thickness * 0.5), position.z)
	return StageBox.new(marker_id, center, final_size, StageBox.SHAPE_BOX)
