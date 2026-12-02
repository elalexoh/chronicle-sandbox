@tool
class_name GateMarker
extends StageMarkerBase
## Marcador de puerta/portal (NorthGate o SouthGate).

@export_enum("NORTH", "SOUTH") var side: String = "NORTH":
	set(val):
		side = val
		_refresh_editor_visual()

@export var gap_width: float = StageDefinition.DEFAULT_GATE_GAP_WIDTH
@export var trigger_margin: float = StageDefinition.DEFAULT_NORTH_TRIGGER_MARGIN
@export var blocker_size: Vector3 = StageDefinition.DEFAULT_GATE_BLOCKER_SIZE


func get_marker_color() -> Color:
	return Color(0.2, 0.85, 0.95, 0.5) if side == "NORTH" else Color(0.95, 0.45, 0.25, 0.5)


func _create_editor_preview_node() -> Node3D:
	return instantiate_preview_scene("res://assets/models/kenney_dungeon/gate.glb")


func _create_helper_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(gap_width, 2.4, 0.4)
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 1.2, 0.0)
	return box


func to_gate_dict() -> Dictionary:
	return StageDefinition.make_gate(position, gap_width, trigger_margin, blocker_size)
