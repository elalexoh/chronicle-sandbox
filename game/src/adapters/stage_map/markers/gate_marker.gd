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
	var frame := Node3D.new()
	frame.name = "CyclopsGateFramePreview"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.42, 0.52) if side == "NORTH" else Color(0.55, 0.35, 0.25)

	var pillar_w: float = 0.35
	var pillar_h: float = 2.2
	var depth: float = 0.40
	var half_span: float = (gap_width * 0.5) + (pillar_w * 0.5)

	frame.add_child(_make_cyclops_part("LeftPillar", Vector3(pillar_w, pillar_h, depth), Vector3(-half_span, 0.0, 0.0), mat))
	frame.add_child(_make_cyclops_part("RightPillar", Vector3(pillar_w, pillar_h, depth), Vector3(half_span, 0.0, 0.0), mat))
	frame.add_child(_make_cyclops_part("TopLintel", Vector3(gap_width + pillar_w * 2.0, 0.38, depth), Vector3(0.0, pillar_h, 0.0), mat))
	return frame


func _make_cyclops_part(part_name: String, size: Vector3, local_origin: Vector3, mat: Material) -> CyclopsBlock:
	var block := CyclopsBlock.new()
	block.name = part_name
	block.collision_layer = 0
	block.collision_mask = 0
	block.materials = [mat]
	var bounds := AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	var vol := ConvexVolume.new()
	vol.init_block(bounds, Transform2D.IDENTITY, 0)
	vol.translate(-bounds.position)
	block.mesh_vector_data = vol.to_mesh_vector_data()
	block.position = local_origin + bounds.position
	return block


func _create_helper_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(gap_width, 2.4, 0.4)
	if _editor_helper != null:
		_editor_helper.position = Vector3(0.0, 1.2, 0.0)
	return box


func to_gate_dict() -> Dictionary:
	return StageDefinition.make_gate(position, gap_width, trigger_margin, blocker_size)
