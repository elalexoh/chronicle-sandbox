@tool
class_name StageMapRoot
extends Node3D
## Nodo raíz de una escena de mapa editable (.tscn).
## Expone en el Inspector de Godot la configuración de título, textos de objetivo, color y tipo de reto.

@export var stage_title: String = "Stage"
@export_multiline var objective_text: String = "Reto: Completa el objetivo de la sala."
@export_multiline var objective_progress_text: String = ""
@export_multiline var completed_text: String = ""
@export var floor_color: Color = Color(0.36, 0.42, 0.24, 1.0)

@export_enum("NONE", "REACH_ZONE", "DEFEAT_ENEMIES", "OPEN_CHEST_AND_LOOT", "SOLVE_PUZZLES", "CAST_ON_ALTAR") var challenge_type: String = "NONE"

@export_group("Parámetros del Reto")
@export var challenge_enemy_count: int = 0
@export var challenge_chest_id: String = ""
@export var challenge_require_switch: bool = true
@export var challenge_require_pedestal: bool = true

@export_group("Muros Perimetrales")
@export var auto_perimeter_walls: bool = true:
	set(val):
		auto_perimeter_walls = val
		_rebuild_perimeter_walls()
@export_range(0.5, 5.0, 0.1) var wall_height: float = 1.6:
	set(val):
		wall_height = val
		_rebuild_perimeter_walls()
@export_range(0.2, 2.0, 0.1) var wall_thickness: float = 0.6:
	set(val):
		wall_thickness = val
		_rebuild_perimeter_walls()
@export var wall_color: Color = Color(0.24, 0.27, 0.32, 1.0):
	set(val):
		wall_color = val
		_rebuild_perimeter_walls()
@export var show_walls_in_editor: bool = true:
	set(val):
		show_walls_in_editor = val
		if Engine.is_editor_hint():
			set_node_perimeter_walls_visible(self, show_walls_in_editor)
@export var refresh_perimeter_walls: bool = false:
	set(_val):
		refresh_perimeter_walls = false
		_rebuild_perimeter_walls()


func _enter_tree() -> void:
	if Engine.is_editor_hint() or auto_perimeter_walls:
		_rebuild_perimeter_walls()


func _ready() -> void:
	if auto_perimeter_walls:
		_rebuild_perimeter_walls()


func rebuild_perimeter_walls() -> void:
	_rebuild_perimeter_walls()


static func set_node_perimeter_walls_visible(search_root: Node, visible_meshes: bool) -> void:
	if search_root == null or not is_instance_valid(search_root):
		return
	var targets: Array[Node] = []
	if search_root.name == "PerimeterWalls":
		targets.append(search_root)
	else:
		var found := search_root.find_child("PerimeterWalls", true, false)
		if found != null:
			targets.append(found)
	for walls_node in targets:
		for child in walls_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi != null:
				mi.visible = visible_meshes


func _rebuild_perimeter_walls() -> void:
	var decor: Node3D = get_node_or_null("Decor") as Node3D
	if decor == null:
		if not auto_perimeter_walls:
			return
		decor = Node3D.new()
		decor.name = "Decor"
		add_child(decor)

	var existing: Node = decor.get_node_or_null("PerimeterWalls")
	if existing != null and is_instance_valid(existing):
		decor.remove_child(existing)
		if is_inside_tree():
			existing.queue_free()
		else:
			existing.free()

	if not auto_perimeter_walls:
		return

	var floor_rects: Array[Rect2] = collect_floor_rects_xz()
	if floor_rects.is_empty():
		return

	var gates: Array[Dictionary] = []
	for child in find_children("*", "", true, false):
		if child is GateMarker:
			var gm := child as GateMarker
			var g_pos: Vector3 = _get_relative_transform(gm, self).origin
			gates.append({
				"position": g_pos,
				"gap_width": gm.gap_width,
				"side": gm.side
			})

	var segments: Array[Dictionary] = PerimeterWallCore.compute_perimeter_segments(
		floor_rects, gates, wall_thickness, wall_height
	)
	if segments.is_empty():
		return

	var walls_root := Node3D.new()
	walls_root.name = "PerimeterWalls"
	decor.add_child(walls_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = wall_color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX

	for i in range(segments.size()):
		var seg: Dictionary = segments[i]
		var center: Vector3 = seg["center"] as Vector3
		var size: Vector3 = seg["size"] as Vector3

		var seg_node := Node3D.new()
		seg_node.name = "PerimeterWall_%d" % i
		seg_node.position = center
		walls_root.add_child(seg_node)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.visible = show_walls_in_editor if Engine.is_editor_hint() else false
		seg_node.add_child(mi)

		var sb := StaticBody3D.new()
		seg_node.add_child(sb)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)


func collect_floor_rects_xz() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for node in find_children("*", "", true, false):
		if node is CyclopsBlock:
			var cb := node as CyclopsBlock
			var mvd := cb.mesh_vector_data
			if mvd == null or not mvd.vertex_data.has("position"):
				continue
			var pos_res: Variant = mvd.vertex_data["position"]
			if pos_res == null or not ("data" in pos_res):
				continue
			var pts: PackedFloat32Array = pos_res.data
			if pts.size() < 3:
				continue
			var rel_xform: Transform3D = _get_relative_transform(cb, self)
			var min_v := Vector3(INF, INF, INF)
			var max_v := Vector3(-INF, -INF, -INF)
			for i in range(0, pts.size(), 3):
				var wp: Vector3 = rel_xform * Vector3(pts[i], pts[i + 1], pts[i + 2])
				min_v.x = minf(min_v.x, wp.x)
				min_v.y = minf(min_v.y, wp.y)
				min_v.z = minf(min_v.z, wp.z)
				max_v.x = maxf(max_v.x, wp.x)
				max_v.y = maxf(max_v.y, wp.y)
				max_v.z = maxf(max_v.z, wp.z)
			if absf(max_v.y) <= 0.25 and min_v.y < -0.1:
				rects.append(Rect2(Vector2(min_v.x, min_v.z), Vector2(max_v.x - min_v.x, max_v.z - min_v.z)))

	if rects.is_empty():
		for node in find_children("*", "", true, false):
			if node is FloorAreaMarker:
				var fm := node as FloorAreaMarker
				var f_pos: Vector3 = _get_relative_transform(fm, self).origin
				rects.append(Rect2(
					Vector2(f_pos.x - fm.size_xz.x * 0.5, f_pos.z - fm.size_xz.y * 0.5),
					fm.size_xz
				))
	return rects


static func _get_relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xform = (cur as Node3D).transform * xform
		cur = cur.get_parent()
	return xform


func build_challenge_config() -> StageChallengeConfig:
	var params: Dictionary = {}
	match challenge_type:
		"DEFEAT_ENEMIES":
			params["count"] = challenge_enemy_count
		"OPEN_CHEST_AND_LOOT":
			params["chest_id"] = challenge_chest_id
		"SOLVE_PUZZLES":
			params["require_switch"] = challenge_require_switch
			params["require_pedestal"] = challenge_require_pedestal

	return StageChallengeConfig.new(challenge_type, params)
