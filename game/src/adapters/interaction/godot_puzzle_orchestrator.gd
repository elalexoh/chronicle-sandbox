class_name GodotPuzzleOrchestrator
extends Node
## Orquestador agnóstico a la escena para puzzles modulares (Spec 183).
## Descubre receptores elementales, fuentes de Nácar, placas de peso, pedestales,
## cajas empujables y objetos cargables dentro del stage activo, evaluando PuzzleGateGraphCore.

signal gate_output_changed(output_id: String, is_open: bool)
signal puzzle_summary_changed(summary_text: String)

var _stage_root: Node = null
var _player: GodotPlayerController = null
var _inventory: InventoryCore = null
var _magic_orchestrator: GodotMagicSystemOrchestrator = null
var _lift_carry_core: LiftAndCarryCore = null
var _arena_layout_config: ArenaLayoutConfig = null
var _stage_puzzle_core: DungeonPuzzleCore = null

var _graph: PuzzleGateGraphCore = PuzzleGateGraphCore.new()
var _receptors: Array[GodotElementalReceptor] = []
var _fountains: Array[GodotNacarFountain] = []
var _boxes: Array[GodotPushableBox] = []
var _switches: Array[Node3D] = []
var _pedestals: Array[Node3D] = []
var _carryables: Array[CarryableEntityCore] = []
var _carryable_spawns: Dictionary = {} ## CarryableEntityCore -> Vector3
var _carryable_views: Dictionary = {} ## CarryableEntityCore -> Node3D
var _marker_views: Dictionary = {} ## Node3D (WeightSwitch/CrystalPedestal) -> Dictionary { "root": Node3D, "mat": StandardMaterial3D, "label": Label3D }

var _gate_inputs_map: Dictionary = {} ## output_id: String -> Array[String]
var _gate_ops_map: Dictionary = {} ## output_id: String -> String ("AND" | "OR")
var _last_summary: String = ""
var _audio_director: AudioDirectorCore = null
var _prev_switch_states: Dictionary = {} ## sw.name -> bool
var _prev_box_positions: Dictionary = {} ## GodotPushableBox -> Vector3


func setup(
	stage_root: Node,
	player: GodotPlayerController,
	inventory: InventoryCore,
	magic_orchestrator: GodotMagicSystemOrchestrator = null,
	lift_carry_core: LiftAndCarryCore = null
) -> void:
	_unbind_magic_signal()
	_stage_root = stage_root
	_player = player
	_inventory = inventory
	_magic_orchestrator = magic_orchestrator
	_lift_carry_core = lift_carry_core
	if _lift_carry_core == null and _player != null:
		_lift_carry_core = LiftAndCarryCore.new(LiftCarryConfig.new(), _player.get_input_adapter())

	if _magic_orchestrator != null and not _magic_orchestrator.magic_impact_detonated.is_connected(_on_magic_impact_detonated):
		_magic_orchestrator.magic_impact_detonated.connect(_on_magic_impact_detonated)

	refresh_stage_elements()


func rebind_player(new_player: GodotPlayerController) -> void:
	_player = new_player
	if _player != null:
		var prev_carryables: Array[CarryableEntityCore] = _carryables.duplicate()
		_lift_carry_core = LiftAndCarryCore.new(LiftCarryConfig.new(), _player.get_input_adapter())
		for ent in prev_carryables:
			_lift_carry_core.register_carryable(ent)


func set_arena_layout_config(cfg: ArenaLayoutConfig) -> void:
	_arena_layout_config = cfg


func set_audio_director(director: AudioDirectorCore) -> void:
	_audio_director = director


func _emit_sfx(sfx_id: String) -> void:
	if _audio_director != null:
		_audio_director.play_sfx(sfx_id)


func register_carryable(entity: CarryableEntityCore, spawn_pos: Vector3) -> void:
	if entity == null:
		return
	if not _carryables.has(entity):
		_carryables.append(entity)
	_carryable_spawns[entity] = spawn_pos
	if _lift_carry_core != null:
		_lift_carry_core.register_carryable(entity)
	if _stage_root != null and is_instance_valid(_stage_root) and not _carryable_views.has(entity):
		var view: Node3D = _create_carryable_blockout_view(entity)
		view.position = entity.get_position()
		_stage_root.add_child(view)
		_carryable_views[entity] = view


func refresh_stage_elements() -> void:
	_graph = PuzzleGateGraphCore.new()
	_receptors.clear()
	_fountains.clear()
	_boxes.clear()
	_switches.clear()
	_pedestals.clear()
	_carryables.clear()
	_carryable_spawns.clear()
	_prev_switch_states.clear()
	_prev_box_positions.clear()
	for ent in _carryable_views:
		var raw_v: Variant = _carryable_views[ent]
		if is_instance_valid(raw_v):
			(raw_v as Node).queue_free()
	_carryable_views.clear()
	for mk in _marker_views:
		var m_dict: Dictionary = _marker_views[mk]
		var raw_mr: Variant = m_dict.get("root", null)
		if is_instance_valid(raw_mr):
			(raw_mr as Node).queue_free()
	_marker_views.clear()
	if _player != null:
		_lift_carry_core = LiftAndCarryCore.new(LiftCarryConfig.new(), _player.get_input_adapter())
	_gate_inputs_map.clear()
	_gate_ops_map.clear()
	_last_summary = ""

	if _stage_root == null or not is_instance_valid(_stage_root):
		return

	_scan_recursive(_stage_root)

	## Registrar compuertas descubiertas en PuzzleGateGraphCore
	for output_id in _gate_inputs_map:
		var inputs: Array[String] = _gate_inputs_map[output_id]
		var op: String = str(_gate_ops_map.get(output_id, PuzzleGateGraphCore.OP_AND))
		_graph.register_gate(output_id, op, inputs)

	var sw_pos: Vector3 = _switches[0].global_position if not _switches.is_empty() else Vector3(9999, 9999, 9999)
	var ped_pos: Vector3 = _pedestals[0].global_position if not _pedestals.is_empty() else Vector3(9999, 9999, 9999)
	_stage_puzzle_core = DungeonPuzzleCore.new(
		sw_pos,
		ped_pos,
		Vector3(0, 0, -999),
		LiftCarryConfig.new(),
		not _switches.is_empty(),
		not _pedestals.is_empty()
	)

	evaluate_now()


func is_output_open(output_id: String = "north_gate") -> bool:
	if not _gate_inputs_map.has(output_id):
		return true
	return _graph.is_output_open(output_id)


func is_carrying() -> bool:
	return _lift_carry_core != null and _lift_carry_core.is_carrying()


func get_graph() -> PuzzleGateGraphCore:
	return _graph


func export_stage_state() -> Dictionary:
	var activated_receptors: Array[String] = []
	for rec in _receptors:
		if rec != null and is_instance_valid(rec) and rec.is_activated():
			activated_receptors.append(rec.receptor_id)
	var open_outputs: Array[String] = []
	for out_id in _gate_inputs_map:
		if _graph.is_output_open(out_id):
			open_outputs.append(out_id)
	return {
		"activated_receptors": activated_receptors,
		"open_outputs": open_outputs
	}


func import_stage_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	var activated: Array = state.get("activated_receptors", [])
	for rec in _receptors:
		if rec != null and is_instance_valid(rec) and activated.has(rec.receptor_id):
			rec.force_activate()
	var open_outputs: Array = state.get("open_outputs", [])
	for out_id in open_outputs:
		var out_str: String = str(out_id)
		var inputs: Array = _gate_inputs_map.get(out_str, [])
		for in_id in inputs:
			_graph.set_input_state(str(in_id), true)
	evaluate_now()
	for out_id in open_outputs:
		if _graph.is_output_open(str(out_id)):
			gate_output_changed.emit(str(out_id), true)


func _scan_recursive(node: Node) -> void:
	if node is GodotElementalReceptor:
		var rec := node as GodotElementalReceptor
		_receptors.append(rec)
		var out_id: String = rec.output_target_id if rec.output_target_id != "" else "north_gate"
		if not rec.is_obstacle:
			_add_gate_input(out_id, rec.receptor_id, PuzzleGateGraphCore.OP_AND)
	elif node is GodotNacarFountain:
		_fountains.append(node as GodotNacarFountain)
	elif node is GodotPushableBox:
		_boxes.append(node as GodotPushableBox)
	elif node is WeightSwitchMarker:
		var sw := node as Node3D
		_switches.append(sw)
		var out_id: String = str(sw.get_meta("output_target_id", "north_gate"))
		var op: String = str(sw.get_meta("gate_operator", "AND"))
		_add_gate_input(out_id, sw.name, op)
		_create_marker_blockout_view(sw, false)
	elif node is CrystalPedestalMarker:
		var ped := node as Node3D
		_pedestals.append(ped)
		var out_id: String = str(ped.get_meta("output_target_id", "north_gate"))
		var op: String = str(ped.get_meta("gate_operator", "AND"))
		_add_gate_input(out_id, ped.name, op)
		_create_marker_blockout_view(ped, true)

	for child in node.get_children():
		_scan_recursive(child)


func _add_gate_input(output_id: String, input_id: String, op_mode: String) -> void:
	if output_id == "" or input_id == "":
		return
	if not _gate_inputs_map.has(output_id):
		var empty_arr: Array[String] = []
		_gate_inputs_map[output_id] = empty_arr
		_gate_ops_map[output_id] = op_mode
	var arr: Array[String] = _gate_inputs_map[output_id]
	if not arr.has(input_id):
		arr.append(input_id)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _stage_root == null or not is_instance_valid(_stage_root):
		return

	if _player != null and is_instance_valid(_player):
		var p_pos: Vector3 = _player.global_position
		if _lift_carry_core != null:
			var prev_positions: Dictionary = {}
			for item in _carryables:
				if item != null:
					prev_positions[item] = item.get_position()
					if item.get_state() == LiftCarryConfig.STATE_CARRIED:
						item.set_ground_y(p_pos.y)
			var push_cores: Array[PushableBoxCore] = []
			for box in _boxes:
				if box != null and is_instance_valid(box):
					var bc: PushableBoxCore = box.get_core()
					if bc != null:
						push_cores.append(bc)
			_lift_carry_core.set_pushable_boxes(push_cores)

			var empty_targets: Array[CombatTargetCore] = []
			var facing_rad: float = _player.get_locomotion_core().get_facing_angle_rad() if _player.get_locomotion_core() != null else _player.rotation.y
			var is_pushing: bool = _player.is_push_box_active() if _player.has_method("is_push_box_active") else false
			var suppress_lift: bool = is_pushing and not _lift_carry_core.is_carrying()
			var was_carrying: bool = _lift_carry_core.is_carrying()
			_lift_carry_core.step_interaction(p_pos, facing_rad, suppress_lift, empty_targets, _stage_puzzle_core, delta, _arena_layout_config)
			var now_carrying: bool = _lift_carry_core.is_carrying()
			if not was_carrying and now_carrying:
				_emit_sfx("sfx_lift_object")
			elif was_carrying and not now_carrying:
				_emit_sfx("sfx_throw_object")
			if _player.has_method("set_carrying_state"):
				_player.set_carrying_state(now_carrying, _lift_carry_core.get_move_speed_multiplier())
			if _player.has_method("set_carryable_near"):
				_player.set_carryable_near(not now_carrying and not is_pushing and _lift_carry_core.has_lift_candidate(p_pos, facing_rad))
			if now_carrying and is_pushing and _player.has_method("clear_push_box_coupling"):
				_player.clear_push_box_coupling()
			_resolve_thrown_carryable_collisions(delta, prev_positions)
		for fountain in _fountains:
			if fountain != null and is_instance_valid(fountain):
				fountain.set_player_on_tile(fountain.is_player_on_tile(p_pos))

	for ent in _carryable_views:
		var raw_v: Variant = _carryable_views[ent]
		if ent != null and is_instance_valid(raw_v):
			var v: Node3D = raw_v as Node3D
			v.position = ent.get_position()
			var col_shape: CollisionShape3D = v.get_node_or_null("GroundBody/CollisionShape3D") as CollisionShape3D
			if col_shape != null:
				col_shape.disabled = not ent.is_stationary_on_ground()
			var lbl: Label3D = v.get_node_or_null("CarryableLabel") as Label3D
			if lbl != null:
				lbl.visible = (ent.get_state() != LiftCarryConfig.STATE_CARRIED)
				if ent.get_stack_level() > 1:
					lbl.text = "%s (Torre Nv.%d)" % [ent.get_display_name(), ent.get_stack_level()]
				else:
					lbl.text = "%s\n%s" % [ent.get_display_name(), InputDeviceCore.get_shared().format_action_prompt("lift", "Levantar")]

	_enforce_anti_softlock()
	for box in _boxes:
		if box != null and is_instance_valid(box):
			var cur_bpos: Vector3 = box.global_position
			if _prev_box_positions.has(box):
				var prev_bpos: Vector3 = _prev_box_positions[box] as Vector3
				if cur_bpos.distance_squared_to(prev_bpos) > 0.0004:
					_emit_sfx("sfx_box_push")
			_prev_box_positions[box] = cur_bpos
	evaluate_now()


func _create_carryable_blockout_view(entity: CarryableEntityCore) -> Node3D:
	var root := Node3D.new()
	root.name = "Carryable_%s" % entity.get_entity_id()
	var is_key: bool = entity.get_kind() == LiftCarryConfig.KIND_CRYSTAL_KEY

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.7, 0.45) if is_key else Vector3(0.7, 0.75, 0.7)
	mesh_inst.mesh = box
	mesh_inst.position = Vector3(0.0, box.size.y * 0.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.albedo_color = Color(0.25, 0.85, 1.0, 1.0) if is_key else Color(0.85, 0.58, 0.24, 1.0)
	if is_key:
		mat.emission_enabled = true
		mat.emission = Color(0.15, 0.65, 0.85, 1.0)
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	root.add_child(body)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var col_box := BoxShape3D.new()
	col_box.size = box.size
	col.shape = col_box
	col.position = mesh_inst.position
	body.add_child(col)

	var lbl := Label3D.new()
	lbl.name = "CarryableLabel"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lbl.pixel_size = 0.005
	lbl.font_size = 22
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, box.size.y + 0.35, 0.0)
	lbl.text = "%s\n%s" % [entity.get_display_name(), InputDeviceCore.get_shared().format_action_prompt("lift", "Levantar")]
	lbl.modulate = mat.albedo_color
	root.add_child(lbl)
	return root


func _create_marker_blockout_view(marker: Node3D, is_pedestal: bool) -> void:
	if marker == null or _marker_views.has(marker):
		return
	var root := Node3D.new()
	root.name = "MarkerVisual_%s" % marker.name

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.95, 0.65, 0.95) if is_pedestal else Vector3(1.35, 0.14, 1.35)
	mesh_inst.mesh = box
	mesh_inst.position = Vector3(0.0, box.size.y * 0.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.albedo_color = Color(0.32, 0.48, 0.68, 1.0) if is_pedestal else Color(0.75, 0.52, 0.22, 1.0)
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	var lbl := Label3D.new()
	lbl.name = "MarkerLabel"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lbl.pixel_size = 0.005
	lbl.font_size = 22
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, box.size.y + 0.45, 0.0)
	root.add_child(lbl)

	marker.add_child(root)
	_marker_views[marker] = {
		"root": root,
		"mat": mat,
		"label": lbl
	}


func _update_marker_blockout_view(marker: Node3D, is_pedestal: bool, active: bool) -> void:
	if not _marker_views.has(marker):
		return
	var m_dict: Dictionary = _marker_views[marker]
	var mat := m_dict.get("mat", null) as StandardMaterial3D
	var lbl := m_dict.get("label", null) as Label3D
	if mat != null:
		if is_pedestal:
			mat.albedo_color = Color(0.28, 0.88, 1.0, 1.0) if active else Color(0.32, 0.48, 0.68, 1.0)
		else:
			mat.albedo_color = Color(0.28, 0.92, 0.45, 1.0) if active else Color(0.75, 0.52, 0.22, 1.0)
		mat.emission_enabled = active
		if active:
			mat.emission = mat.albedo_color * 0.35
	if lbl != null:
		if is_pedestal:
			lbl.text = "Pedestal Cristal\n[%s]" % ("ACTIVO" if active else "LLAVE [X]")
			lbl.modulate = Color(0.45, 0.95, 1.0, 1.0) if active else Color(0.75, 0.85, 1.0, 1.0)
		else:
			lbl.text = "Placa de Peso\n[%s]" % ("ACTIVA" if active else "INACTIVA")
			lbl.modulate = Color(0.45, 1.0, 0.55, 1.0) if active else Color(0.95, 0.82, 0.55, 1.0)


func evaluate_now() -> void:
	var p_pos: Vector3 = _player.global_position if (_player != null and is_instance_valid(_player)) else Vector3(9999, 9999, 9999)

	for rec in _receptors:
		if rec != null and is_instance_valid(rec) and not rec.is_obstacle:
			_graph.set_input_state(rec.receptor_id, rec.is_activated())

	for sw in _switches:
		if sw == null or not is_instance_valid(sw):
			continue
		var sw_pos: Vector3 = sw.global_position
		var pressed: bool = _is_point_near_xz(p_pos, sw_pos, 0.85, 0.75)
		if not pressed:
			for box in _boxes:
				if box != null and is_instance_valid(box):
					if _is_point_near_xz(box.global_position, sw_pos, 0.90, 0.75):
						pressed = true
						break
		if not pressed:
			for item in _carryables:
				if item != null and item.is_stationary_on_ground():
					if _is_point_near_xz(item.get_position(), sw_pos, 1.05, 0.85):
						pressed = true
						item.set_ground_y(sw_pos.y + 0.14)
						item.set_position(Vector3(sw_pos.x, sw_pos.y + 0.14, sw_pos.z))
						break
		if _prev_switch_states.has(sw.name):
			var prev_pressed: bool = bool(_prev_switch_states[sw.name])
			if not prev_pressed and pressed:
				_emit_sfx("sfx_plate_press")
			elif prev_pressed and not pressed:
				_emit_sfx("sfx_plate_release")
		_prev_switch_states[sw.name] = pressed
		_graph.set_input_state(sw.name, pressed)
		_update_marker_blockout_view(sw, false, pressed)

	for ped in _pedestals:
		if ped == null or not is_instance_valid(ped):
			continue
		var ped_pos: Vector3 = ped.global_position
		var unlocked: bool = false
		for item in _carryables:
			if item != null and item.is_stationary_on_ground() and item.get_kind() == LiftCarryConfig.KIND_CRYSTAL_KEY:
				if _is_point_near_xz(item.get_position(), ped_pos, 1.05, 1.2):
					unlocked = true
					item.set_position(Vector3(ped_pos.x, ped_pos.y + 0.65, ped_pos.z))
					break
		_graph.set_input_state(ped.name, unlocked)
		_update_marker_blockout_view(ped, true, unlocked)

	var changes: Dictionary = _graph.evaluate_all()
	for output_id in changes:
		var is_open: bool = bool(changes[output_id])
		if is_open:
			_emit_sfx("sfx_gate_open")
		gate_output_changed.emit(output_id, is_open)

	var summary: String = _build_summary()
	if summary != _last_summary:
		_last_summary = summary
		puzzle_summary_changed.emit(summary)


func _enforce_anti_softlock() -> void:
	for item in _carryables:
		if item != null and item.get_position().y < -4.0:
			var origin: Vector3 = _carryable_spawns.get(item, Vector3.ZERO)
			item.set_ground_y(origin.y)
			item.set_position(origin)
			item.set_velocity(Vector3.ZERO)


func _resolve_thrown_carryable_collisions(delta: float, prev_positions: Dictionary = {}) -> void:
	if _stage_root == null or not _stage_root.is_inside_tree():
		return
	var world_3d: World3D = _stage_root.get_world_3d()
	if world_3d == null:
		return
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	if space == null:
		return

	var base_exclude_rids: Array[RID] = []
	if _player != null and is_instance_valid(_player):
		base_exclude_rids.append(_player.get_rid())
	for ent in _carryable_views:
		var raw_v: Variant = _carryable_views[ent]
		if is_instance_valid(raw_v):
			var ground_body := (raw_v as Node).get_node_or_null("GroundBody") as CollisionObject3D
			if ground_body != null:
				base_exclude_rids.append(ground_body.get_rid())
	for box in _boxes:
		if box != null and is_instance_valid(box):
			var box_body := box.get_node_or_null("BoxBody") as CollisionObject3D
			if box_body != null:
				base_exclude_rids.append(box_body.get_rid())

	for item in _carryables:
		if item == null or item.get_state() != LiftCarryConfig.STATE_THROWN:
			continue

		var pos: Vector3 = item.get_position()
		var prev_pos: Vector3 = prev_positions.get(item, pos)
		var vel: Vector3 = item.get_velocity()
		var half: float = item.get_half_extent()
		var horiz_vel := Vector3(vel.x, 0.0, vel.z)
		if horiz_vel.length_squared() > 0.001:
			var dir_xz: Vector3 = horiz_vel.normalized()
			var side_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
			var lateral_offsets: Array[float] = [0.0, -half * 0.85, half * 0.85]
			var best_hit_dist: float = INF
			var best_hit_pt := Vector3.ZERO
			for lat in lateral_offsets:
				var lat_vec: Vector3 = side_xz * lat
				var from_pt := Vector3(prev_pos.x, pos.y + 0.35, prev_pos.z) + lat_vec - dir_xz * 0.15
				var to_pt := Vector3(pos.x, pos.y + 0.35, pos.z) + lat_vec + dir_xz * maxf(half + 0.05, horiz_vel.length() * delta)
				var wall_q := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
				wall_q.exclude = base_exclude_rids
				wall_q.hit_from_inside = true
				var wall_hit: Dictionary = space.intersect_ray(wall_q)
				if not wall_hit.is_empty() and not (wall_hit.get("collider", null) is CharacterBody3D):
					var hit_pt: Vector3 = wall_hit["position"] as Vector3
					var d: float = from_pt.distance_squared_to(hit_pt)
					if d < best_hit_dist:
						best_hit_dist = d
						best_hit_pt = hit_pt - lat_vec
			if best_hit_dist < INF:
				var clamped_pos := Vector3(best_hit_pt.x - dir_xz.x * (half + 0.03), pos.y, best_hit_pt.z - dir_xz.z * (half + 0.03))
				item.set_position(clamped_pos)
				item.set_velocity(Vector3(0.0, vel.y, 0.0))
				pos = clamped_pos

		var e: float = half * 0.90
		var down_offsets: Array[Vector2] = [
			Vector2.ZERO,
			Vector2(e, e),
			Vector2(-e, e),
			Vector2(e, -e),
			Vector2(-e, -e),
		]
		var has_floor_hit: bool = false
		var highest_floor_y: float = -INF
		for off in down_offsets:
			var down_q := PhysicsRayQueryParameters3D.create(
				pos + Vector3(off.x, 0.5, off.y),
				pos + Vector3(off.x, -8.0, off.y)
			)
			down_q.exclude = base_exclude_rids
			var down_hit: Dictionary = space.intersect_ray(down_q)
			if not down_hit.is_empty() and not (down_hit.get("collider", null) is CharacterBody3D):
				var hit_y: float = float((down_hit["position"] as Vector3).y)
				if hit_y <= pos.y + 0.35:
					has_floor_hit = true
					highest_floor_y = maxf(highest_floor_y, hit_y)
		if has_floor_hit:
			item.set_ground_y(highest_floor_y)

	for box in _boxes:
		if box != null and is_instance_valid(box) and box.global_position.y < -4.0:
			var core: PushableBoxCore = box.get_core()
			if core != null:
				core.reset_to_spawn()
				box.sync_from_core()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _player == null or not is_instance_valid(_player):
		return
	var is_interact: bool = false
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		is_interact = key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_E
	elif event is InputEventJoypadButton:
		var joy_ev := event as InputEventJoypadButton
		is_interact = joy_ev.pressed and not joy_ev.is_echo() and joy_ev.button_index == JOY_BUTTON_Y
	if not is_interact:
		return

	var input_adapter: GodotPlayerInputAdapter = _player.get_input_adapter()
	if input_adapter != null and input_adapter.is_input_blocked():
		return
	if _player.has_method("is_push_box_active") and _player.is_push_box_active():
		return
	if _lift_carry_core != null and _lift_carry_core.is_carrying():
		return

	var p_pos: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
	if try_interact_fountains(p_pos) > 0:
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func try_interact_fountains(player_pos: Vector3) -> int:
	var total_added: int = 0
	for fountain in _fountains:
		if fountain != null and is_instance_valid(fountain) and fountain.is_player_on_tile(player_pos):
			total_added += fountain.try_refill_player(player_pos, _inventory)
	if total_added > 0:
		_emit_sfx("sfx_fountain_heal")
	return total_added


func _on_magic_impact_detonated(pos: Vector3, _stacked_count: int, element: String) -> void:
	var any_activated: bool = false
	for rec in _receptors:
		if rec != null and is_instance_valid(rec):
			if rec.try_activate_by_spell(pos, element, 1.65):
				any_activated = true
	if any_activated:
		_emit_sfx("sfx_receptor_activate")
		evaluate_now()


func _is_point_near_xz(a: Vector3, b: Vector3, radius: float, max_y_diff: float) -> bool:
	var horiz: float = Vector2(a.x - b.x, a.z - b.z).length()
	return horiz <= radius and absf(a.y - b.y) <= max_y_diff


func _build_summary() -> String:
	if _gate_inputs_map.is_empty():
		return ""
	var parts: Array[String] = []
	for out_id in _gate_inputs_map:
		var state_str: String = "ABIERTA" if _graph.is_output_open(out_id) else "CERRADA"
		parts.append("%s: %s" % [out_id, state_str])
	return " | ".join(parts)


func _unbind_magic_signal() -> void:
	if _magic_orchestrator != null and is_instance_valid(_magic_orchestrator):
		if _magic_orchestrator.magic_impact_detonated.is_connected(_on_magic_impact_detonated):
			_magic_orchestrator.magic_impact_detonated.disconnect(_on_magic_impact_detonated)
