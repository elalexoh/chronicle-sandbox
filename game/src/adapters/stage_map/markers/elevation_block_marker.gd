@tool
class_name ElevationBlockMarker
extends StageMarkerBase
## Marcador de plataforma escalonada o bloque de elevación. Su posición define la base del escalón.

@export var size: Vector3 = Vector3(2.0, 0.5, 2.0):
	set(val):
		size = val
		_refresh_editor_visual()


func get_marker_color() -> Color:
	return Color(0.35, 0.55, 0.75, 0.55)


func _create_helper_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(maxf(0.1, size.x), maxf(0.05, size.y), maxf(0.1, size.z))
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, size.y * 0.5, 0.0)
	return box


func to_stage_box(marker_id: String) -> StageBox:
	var snapped := StageGeometryMath.snap_box_yaw(size, rotation.y)
	var final_size: Vector3 = snapped["size"]
	var center := Vector3(position.x, position.y + (size.y * 0.5), position.z)
	return StageBox.new(marker_id, center, final_size, StageBox.SHAPE_BOX)
