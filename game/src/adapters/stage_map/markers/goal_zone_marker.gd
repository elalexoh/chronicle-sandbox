@tool
class_name GoalZoneMarker
extends StageMarkerBase
## Marcador de zona objetivo (usado en retos tipo REACH_ZONE).

@export var size_xz: Vector2 = Vector2(3.0, 3.0):
	set(val):
		size_xz = val
		_refresh_editor_visual()

@export var require_jump: bool = false


func get_marker_color() -> Color:
	return Color(1.0, 0.85, 0.2, 0.5)


func _create_helper_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(maxf(0.2, size_xz.x), 0.2, maxf(0.2, size_xz.y))
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 0.1, 0.0)
	return box


func to_goal_zone_dict() -> Dictionary:
	return {
		"center": position,
		"size_xz": size_xz,
		"require_jump": require_jump,
	}
