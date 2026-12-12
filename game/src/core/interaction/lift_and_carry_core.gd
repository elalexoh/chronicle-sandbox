class_name LiftAndCarryCore
extends RefCounted
## Motor puro de la mecánica [X] Lift & Carry (FFCC: Ring of Fates).
## Permite levantar barriles, llaves de cristal o enemigos vivos frente al Clavat,
## reducir velocidad al 80%, apilarlos en torre de hasta 3 niveles o lanzarlos en parábola FX32.

var _config: LiftCarryConfig
var _input: PlayerInputPort
var _feedback_port: InteractionFeedbackPort
var _combat_feedback_port: CombatFeedbackPort
var _carryables: Array[CarryableEntityCore] = []
var _carried_entity: CarryableEntityCore = null
var _pushable_boxes: Array[PushableBoxCore] = []
var _throw_triggered: bool = false


func set_pushable_boxes(boxes: Array[PushableBoxCore]) -> void:
	_pushable_boxes = boxes
var _throw_swing_counter: int = 5000


func consume_throw_trigger() -> bool:
	var val: bool = _throw_triggered
	_throw_triggered = false
	return val


func _init(
	config: LiftCarryConfig = null,
	input_port: PlayerInputPort = null,
	feedback_port: InteractionFeedbackPort = null,
	combat_feedback_port: CombatFeedbackPort = null
) -> void:
	_config = config if config != null else LiftCarryConfig.new()
	_input = input_port
	_feedback_port = feedback_port
	_combat_feedback_port = combat_feedback_port


func register_carryable(entity: CarryableEntityCore) -> void:
	if entity != null and not _carryables.has(entity):
		_carryables.append(entity)


func get_carryables() -> Array[CarryableEntityCore]:
	return _carryables


func is_carrying() -> bool:
	return _carried_entity != null


func get_carried_entity() -> CarryableEntityCore:
	return _carried_entity


func get_move_speed_multiplier() -> float:
	if is_carrying() and _config != null:
		return _config.carry_move_speed_multiplier
	return 1.0


func step_interaction(
	player_pos: Vector3,
	facing_rad: float,
	is_in_attack_or_stance: bool,
	combat_targets: Array[CombatTargetCore],
	puzzle_core: DungeonPuzzleCore = null,
	delta: float = 1.0 / 60.0,
	arena_config: ArenaLayoutConfig = null
) -> void:
	if _config == null or delta <= 0.0:
		return

	for item in _carryables:
		if item != null:
			item.sync_from_linked_target_if_grounded()

	if _carried_entity != null:
		var linked := _carried_entity.get_linked_target()
		if linked != null and linked.is_defeated():
			_carried_entity = null
		else:
			_carried_entity.set_position(player_pos + Vector3(0.0, _config.carry_height_offset, 0.0))

	if _input != null and _input.is_button_x_just_pressed() and not is_in_attack_or_stance:
		if _carried_entity == null:
			_try_lift_nearest(player_pos, facing_rad)
		else:
			_try_stack_or_throw(player_pos, facing_rad, puzzle_core)

	for item in _carryables:
		if item == null:
			continue
		if item.get_state() == LiftCarryConfig.STATE_THROWN:
			item.step_thrown_physics(delta, _config, arena_config, _carryables, _pushable_boxes)
			if not item.has_applied_throw_hit():
				_check_thrown_impact(item, combat_targets)

	if puzzle_core != null:
		puzzle_core.evaluate_puzzles(player_pos, _carryables, _feedback_port, _pushable_boxes)


func has_lift_candidate(player_pos: Vector3, facing_rad: float) -> bool:
	return _find_best_lift_candidate(player_pos, facing_rad) != null


func _find_best_lift_candidate(player_pos: Vector3, facing_rad: float) -> CarryableEntityCore:
	var forward_dir := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
	var best_candidate: CarryableEntityCore = null
	var best_score: float = 99999.0

	for item in _carryables:
		if item == null or not item.is_available_to_lift():
			continue

		var to_item: Vector3 = item.get_position() - player_pos
		var horiz := Vector3(to_item.x, 0.0, to_item.z)
		var dist: float = horiz.length()
		if dist > _config.lift_reach:
			continue

		if dist > 0.08:
			var align: float = forward_dir.dot(horiz / dist)
			if align < _config.lift_arc_dot_threshold:
				continue

		## Si hay varios objetos apilados en la misma columna, priorizar el del nivel superior
		var score: float = dist - (float(item.get_stack_level()) * 0.25)
		if score < best_score:
			best_score = score
			best_candidate = item

	return best_candidate


func _try_lift_nearest(player_pos: Vector3, facing_rad: float) -> void:
	var best_candidate: CarryableEntityCore = _find_best_lift_candidate(player_pos, facing_rad)

	if best_candidate != null:
		_carried_entity = best_candidate
		_carried_entity.mark_carried(player_pos, _config.carry_height_offset)
		if _feedback_port != null:
			_feedback_port.on_entity_lifted(
				_carried_entity.get_entity_id(),
				_carried_entity.get_display_name()
			)
	elif _feedback_port != null:
		_feedback_port.on_lift_missed(player_pos, facing_rad)


func _try_stack_or_throw(
	player_pos: Vector3,
	facing_rad: float,
	puzzle_core: DungeonPuzzleCore = null
) -> void:
	if _carried_entity == null:
		return

	var stack_target: CarryableEntityCore = _find_stack_receiver(player_pos, facing_rad)
	if stack_target != null:
		var stacked_item: CarryableEntityCore = _carried_entity
		_carried_entity = null
		stacked_item.mark_stacked_on(stack_target, _config.stack_vertical_step)
		if _feedback_port != null:
			_feedback_port.on_entity_stacked(
				stacked_item.get_entity_id(),
				stack_target.get_entity_id(),
				stacked_item.get_stack_level()
			)
		return

	if puzzle_core != null and _try_place_on_puzzle_receptor(player_pos, facing_rad, puzzle_core):
		return

	var thrown_item: CarryableEntityCore = _carried_entity
	_carried_entity = null
	thrown_item.launch_throw(facing_rad, _config)
	_throw_triggered = true
	if _feedback_port != null:
		var dir := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
		_feedback_port.on_entity_thrown(thrown_item.get_entity_id(), dir)


func _try_place_on_puzzle_receptor(
	player_pos: Vector3,
	facing_rad: float,
	puzzle_core: DungeonPuzzleCore
) -> bool:
	if _carried_entity == null or puzzle_core == null:
		return false

	var forward_dir := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
	var receptors: Array[Vector3] = [
		puzzle_core.get_switch_position(),
		puzzle_core.get_pedestal_position()
	]

	for target_pos in receptors:
		var to_rec: Vector3 = target_pos - player_pos
		var horiz := Vector3(to_rec.x, 0.0, to_rec.z)
		var dist: float = horiz.length()
		if dist <= (_config.stack_reach + 0.55):
			var align: float = 1.0 if dist <= 0.15 else forward_dir.dot(horiz / dist)
			if align >= 0.15:
				var placed_item: CarryableEntityCore = _carried_entity
				_carried_entity = null
				placed_item.mark_placed_on_ground(target_pos)
				return true

	return false


func _find_stack_receiver(player_pos: Vector3, facing_rad: float) -> CarryableEntityCore:
	var forward_dir := Vector3(sin(facing_rad), 0.0, cos(facing_rad))
	var best_top: CarryableEntityCore = null
	var best_level: int = 0

	for item in _carryables:
		if item == null or item == _carried_entity or not item.is_stationary_on_ground():
			continue

		var to_item: Vector3 = item.get_position() - player_pos
		var horiz := Vector3(to_item.x, 0.0, to_item.z)
		var dist: float = horiz.length()
		if dist > _config.stack_reach:
			continue

		if dist > 0.08:
			var align: float = forward_dir.dot(horiz / dist)
			if align < 0.25:
				continue

		if item.get_stack_level() >= best_level:
			best_level = item.get_stack_level()
			best_top = item

	if best_top != null and best_top.get_stack_level() < _config.max_stack_height:
		return best_top
	return null


func _check_thrown_impact(
	thrown_item: CarryableEntityCore,
	combat_targets: Array[CombatTargetCore]
) -> void:
	var item_pos: Vector3 = thrown_item.get_position()
	var linked_self: CombatTargetCore = thrown_item.get_linked_target()

	for target in combat_targets:
		if target == null or target.is_defeated() or target == linked_self:
			continue

		var to_target: Vector3 = target.get_current_position() - item_pos
		var horiz_dist: float = Vector2(to_target.x, to_target.z).length()
		if horiz_dist <= _config.throw_hit_radius and absf(to_target.y) <= 1.6:
			_throw_swing_counter += 1
			var kb_dir := Vector3(to_target.x, 0.0, to_target.z)
			if kb_dir.length_squared() > 0.001:
				kb_dir = kb_dir.normalized()
			else:
				kb_dir = Vector3.BACK

			var dmg: int = target.apply_hit(
				_throw_swing_counter,
				_config.throw_impact_damage,
				kb_dir,
				_config.throw_impact_knockback_fx32,
				_config.throw_impact_hitstop_frames,
				8
			)
			thrown_item.mark_throw_hit_applied()

			if _combat_feedback_port != null:
				_combat_feedback_port.on_hit_landed(
					target.get_target_id(),
					dmg,
					target.get_current_position(),
					true
				)
				if target.is_defeated():
					_combat_feedback_port.on_target_defeated(
						target.get_target_id(),
						target.get_current_position()
					)
			return
