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
			decor_node.add_child(cyclops_root.duplicate())

	## Recolectar cualquier CyclopsBlock suelto en la raíz o fuera de Decor para que siempre se vea en el juego
	for loose_block in root_instance.find_children("*", "CyclopsBlock", true, false):
		def.has_cyclops_geometry = true
		if decor_node == null:
			decor_node = Node3D.new()
			decor_node.name = "LevelDecor"
			root_instance.add_child(decor_node)
		if not decor_node.is_ancestor_of(loose_block):
			var cloned_block := loose_block.duplicate() as Node3D
			if cloned_block != null and loose_block is Node3D:
				decor_node.add_child(cloned_block)

	## Recolectar entidades instanciables (ej. GodotWyvernBoss) fuera de Decor para preservarlas en el stage
	for candidate in root_instance.find_children("*", "", true, false):
		if candidate is GodotWyvernBoss:
			if decor_node == null:
				decor_node = Node3D.new()
				decor_node.name = "LevelDecor"
				root_instance.add_child(decor_node)
			if not decor_node.is_ancestor_of(candidate):
				var cloned_boss := candidate.duplicate() as Node3D
				if cloned_boss != null:
					decor_node.add_child(cloned_boss)

	if root_instance is StageMapRoot:
		(root_instance as StageMapRoot).rebuild_perimeter_walls()

	if decor_node != null and decor_node is Node3D:
		if _decor_cache.has(stage_idx) and is_instance_valid(_decor_cache[stage_idx]):
			var old_node: Node = _decor_cache[stage_idx]
			if not old_node.is_inside_tree():
				old_node.free()
		_decor_cache[stage_idx] = decor_node.duplicate()

	## Recorrido de marcadores
	var all_children := root_instance.find_children("*", "", true, false)
	for child in all_children:
		if not def.has_cyclops_geometry and (child.get_class() == "CyclopsBlock" or child.get_class() == "CyclopsBlocks" or child.name.begins_with("Cyclops") or child.name.begins_with("Block_")):
			def.has_cyclops_geometry = true
		if child is FloorAreaMarker:
			def.floors.append(child.to_stage_box(child.name))
		elif child is WallMarker:
			def.walls.append(child.to_stage_box(child.name))
		elif child is ElevationBlockMarker:
			def.elevation_blocks.append(child.to_stage_box(child.name))
		elif child is GateMarker:
			if child.side == "NORTH":
				def.set_north_gate(child.to_gate_dict())
			else:
				def.set_south_gate(child.to_gate_dict())
		elif child is PlayerSpawnMarker:
			if child.spawn_kind == "ENTRY":
				def.has_entry_spawn = true
				def.entry_spawn = child.position
			else:
				def.has_return_spawn = true
				def.return_spawn = child.position
		elif child is GoalZoneMarker:
			def.challenge.goal_zones.append(child.to_goal_zone_dict())
		elif child is CombatTargetMarker:
			def.combat_target_spawns.append(child.to_dict())
		elif child is CarryableMarker:
			var c_dict: Dictionary = child.to_dict()
			c_dict["position"] = StageMapRoot._get_relative_transform(child as Node3D, root_instance as Node3D).origin
			def.carryable_spawns.append(c_dict)
		elif child is WeightSwitchMarker:
			def.has_weight_switch = true
			def.weight_switch_position = child.position
		elif child is CrystalPedestalMarker:
			def.has_crystal_pedestal = true
			def.crystal_pedestal_position = child.position
		elif child is MagicAltarMarker:
			def.has_magic_altar = true
			def.magic_altar_position = child.position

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
