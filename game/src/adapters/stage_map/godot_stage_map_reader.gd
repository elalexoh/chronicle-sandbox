class_name GodotStageMapReader
extends RefCounted
## Adaptador que lee escenas empaquetadas (.tscn) de mapas y las transforma en StageDefinition puras para el Core.
## Desacopla por completo el árbol de nodos de Godot del dominio y valida reglas de negocio.

var _decor_cache: Dictionary = {}
var _validator: StageDefinitionValidator = StageDefinitionValidator.new()


func clear_decor_cache() -> void:
	for key in _decor_cache:
		var node: Node = _decor_cache[key]
		if is_instance_valid(node) and not node.is_inside_tree():
			node.free()
	_decor_cache.clear()


func read_sequence(seq: StageSequence) -> Array[StageDefinition]:
	clear_decor_cache()
	var result: Array[StageDefinition] = []
	if seq == null:
		push_error("GodotStageMapReader: StageSequence es nula.")
		return result

	var total: int = seq.stages.size()
	for i in range(total):
		var scene: PackedScene = seq.stages[i]
		if scene == null:
			push_error("GodotStageMapReader: PackedScene en índice %d es nula. Omitiendo." % i)
			continue
		var is_last := (i == total - 1)
		var def := read_stage(scene, is_last, i)
		if def != null:
			result.append(def)

	return result


func read_stage(scene: PackedScene, is_last: bool = false, stage_idx: int = 0) -> StageDefinition:
	if scene == null:
		push_error("GodotStageMapReader: PackedScene provista es nula.")
		var fallback := StageDefinition.new()
		fallback.title = "Mapa Inválido"
		_validator.validate(fallback, is_last)
		return fallback

	var root_instance: Node = scene.instantiate()
	if root_instance == null:
		push_error("GodotStageMapReader: Falló instantiate() de la escena.")
		var fallback := StageDefinition.new()
		_validator.validate(fallback, is_last)
		return fallback

	var root_map: StageMapRoot = root_instance as StageMapRoot
	var def := StageDefinition.new()

	if root_map != null:
		def.stage_id = root_map.name.to_snake_case()
		def.title = root_map.stage_title
		def.objective_text = root_map.objective_text
		def.objective_progress_text = root_map.objective_progress_text
		def.completed_text = root_map.completed_text
		def.floor_color = root_map.floor_color
		def.challenge = root_map.build_challenge_config()
	else:
		push_warning("GodotStageMapReader: La raíz de la escena no es StageMapRoot. Usando valores por defecto.")
		def.stage_id = root_instance.name.to_snake_case()
		def.title = root_instance.name

	## Reconstruir muros perimetrales antes de extraer Decor para garantizar paridad Editor <-> In-Game
	if root_instance is StageMapRoot:
		(root_instance as StageMapRoot).rebuild_perimeter_walls()

	## Extracción de Decor para el loader
	var decor_node: Node = root_instance.get_node_or_null("Decor")
	if decor_node == null:
		decor_node = root_instance.get_node_or_null("LevelDecor")

	var cyclops_root: Node = root_instance.get_node_or_null("CyclopsBlocks")
	if cyclops_root == null:
		cyclops_root = root_instance.find_child("CyclopsBlocks", true, false)

	if cyclops_root != null:
		def.has_cyclops_geometry = true
		if decor_node == null:
			decor_node = Node3D.new()
			decor_node.name = "LevelDecor"
			root_instance.add_child(decor_node)
		if not cyclops_root.is_ancestor_of(decor_node) and not decor_node.is_ancestor_of(cyclops_root):
			var cloned_cyclops := cyclops_root.duplicate() as Node3D
			if cloned_cyclops != null and cyclops_root is Node3D:
				cloned_cyclops.transform = StageMapRoot._get_relative_transform(cyclops_root as Node3D, root_instance as Node3D)
				decor_node.add_child(cloned_cyclops)

	## Recolectar cualquier CyclopsBlock suelto fuera de Decor/CyclopsBlocks preservando su transformada relativa
	for loose_block in root_instance.find_children("*", "CyclopsBlock", true, false):
		def.has_cyclops_geometry = true
		if decor_node == null:
			decor_node = Node3D.new()
			decor_node.name = "LevelDecor"
			root_instance.add_child(decor_node)
		var already_in_cyclops_root: bool = (cyclops_root != null and (loose_block == cyclops_root or cyclops_root.is_ancestor_of(loose_block)))
		if not decor_node.is_ancestor_of(loose_block) and not already_in_cyclops_root:
			var cloned_block := loose_block.duplicate() as Node3D
			if cloned_block != null and loose_block is Node3D:
				cloned_block.transform = StageMapRoot._get_relative_transform(loose_block as Node3D, root_instance as Node3D)
				decor_node.add_child(cloned_block)

	## Recolectar entidades instanciables (ej. GodotWyvernBoss, GodotFracturedWall, GodotTreasureChest) fuera de Decor para preservarlas en el stage
	for candidate in root_instance.find_children("*", "", true, false):
		if candidate is GodotWyvernBoss or candidate is GodotFracturedWall or candidate is GodotTreasureChest:
			if decor_node == null:
				decor_node = Node3D.new()
				decor_node.name = "LevelDecor"
				root_instance.add_child(decor_node)
			if not decor_node.is_ancestor_of(candidate):
				var cloned_boss := candidate.duplicate() as Node3D
				if cloned_boss != null:
					cloned_boss.transform = StageMapRoot._get_relative_transform(candidate as Node3D, root_instance as Node3D)
					decor_node.add_child(cloned_boss)

	if decor_node != null and decor_node is Node3D:
		if _decor_cache.has(stage_idx) and is_instance_valid(_decor_cache[stage_idx]):
			var old_node: Node = _decor_cache[stage_idx]
			if not old_node.is_inside_tree():
				old_node.free()
		_decor_cache[stage_idx] = decor_node.duplicate()

	## Recorrido de marcadores (todos con transformada relativa a StageMapRoot)
	var all_children := root_instance.find_children("*", "", true, false)
	for child in all_children:
		if not def.has_cyclops_geometry and (child.get_class() == "CyclopsBlock" or child.get_class() == "CyclopsBlocks" or child.name.begins_with("Cyclops") or child.name.begins_with("Block_")):
			def.has_cyclops_geometry = true
		var rel_xform: Transform3D = StageMapRoot._get_relative_transform(child as Node3D, root_instance as Node3D) if child is Node3D else Transform3D.IDENTITY
		var rel_pos: Vector3 = rel_xform.origin
		var rel_yaw: float = rel_xform.basis.get_euler().y
		if child is FloorAreaMarker:
			var fm := child as FloorAreaMarker
			var snapped_f := StageGeometryMath.snap_box_yaw(Vector3(fm.size_xz.x, fm.thickness, fm.size_xz.y), rel_yaw)
			var f_center := Vector3(rel_pos.x, rel_pos.y - (fm.thickness * 0.5), rel_pos.z)
			def.floors.append(StageBox.new(fm.name, f_center, snapped_f["size"], StageBox.SHAPE_BOX))
		elif child is WallMarker:
			var wm := child as WallMarker
			var snapped_w := StageGeometryMath.snap_box_yaw(wm.size, rel_yaw)
			var w_center := Vector3(rel_pos.x, rel_pos.y + (wm.size.y * 0.5), rel_pos.z)
			def.walls.append(StageBox.new(wm.name, w_center, snapped_w["size"], StageBox.SHAPE_BOX))
		elif child is ElevationBlockMarker:
			var em := child as ElevationBlockMarker
			var snapped_e := StageGeometryMath.snap_box_yaw(em.size, rel_yaw)
			var e_center := Vector3(rel_pos.x, rel_pos.y + (em.size.y * 0.5), rel_pos.z)
			def.elevation_blocks.append(StageBox.new(em.name, e_center, snapped_e["size"], StageBox.SHAPE_BOX))
		elif child is GateMarker:
			var g_dict: Dictionary = (child as GateMarker).to_gate_dict()
			g_dict["position"] = rel_pos
			if child.side == "NORTH":
				def.set_north_gate(g_dict)
			else:
				def.set_south_gate(g_dict)
		elif child is PlayerSpawnMarker:
			if child.spawn_kind == "ENTRY":
				def.has_entry_spawn = true
				def.entry_spawn = rel_pos
			else:
				def.has_return_spawn = true
				def.return_spawn = rel_pos
		elif child is GoalZoneMarker:
			var gz_dict: Dictionary = (child as GoalZoneMarker).to_goal_zone_dict()
			gz_dict["center"] = rel_pos
			def.challenge.goal_zones.append(gz_dict)
		elif child is CombatTargetMarker:
			var ct_dict: Dictionary = (child as CombatTargetMarker).to_dict()
			ct_dict["position"] = rel_pos
			def.combat_target_spawns.append(ct_dict)
		elif child is CarryableMarker:
			var c_dict: Dictionary = (child as CarryableMarker).to_dict()
			c_dict["position"] = rel_pos
			def.carryable_spawns.append(c_dict)
		elif child is WeightSwitchMarker:
			def.has_weight_switch = true
			def.weight_switch_position = rel_pos
		elif child is CrystalPedestalMarker:
			def.has_crystal_pedestal = true
			def.crystal_pedestal_position = rel_pos
		elif child is MagicAltarMarker:
			def.has_magic_altar = true
			def.magic_altar_position = rel_pos

	var warnings := _validator.validate(def, is_last)
	for w in warnings:
		push_warning("GodotStageMapReader [%s]: %s" % [def.title, w])

	root_instance.free()
	return def


func take_decor(stage_idx: int) -> Node3D:
	if not _decor_cache.has(stage_idx):
		return null
	var cached: Node3D = _decor_cache[stage_idx]
	if cached == null or not is_instance_valid(cached):
		return null
	return cached.duplicate() as Node3D
