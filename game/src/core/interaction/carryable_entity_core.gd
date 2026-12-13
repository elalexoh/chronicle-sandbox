class_name CarryableEntityCore
extends RefCounted
## Entidad pura levantable (Barril, Llave/Orbe de Cristal o Enemigo vivo enlazado).
## Gestiona su estado (GROUNDED, CARRIED, STACKED, THROWN), nivel de apilamiento (1..3),
## trayectoria parabólica de lanzamiento a 60 Hz y sincronización con CombatTargetCore.

var _entity_id: String
var _display_name: String
var _kind: String
var _spawn_position: Vector3
var _position: Vector3
var _ground_y: float = 0.0
var _state: String = LiftCarryConfig.STATE_GROUNDED
var _velocity: Vector3 = Vector3.ZERO
var _stack_base_id: String = ""
var _stack_level: int = 1
var _half_extent: float = 0.35
var _height: float = 0.75
var _linked_target: CombatTargetCore
var _hit_applied_on_current_throw: bool = false


func _init(
	entity_id: String,
	display_name: String,
	kind: String,
	spawn_position: Vector3,
	linked_target: CombatTargetCore = null
) -> void:
	_entity_id = entity_id
	_display_name = display_name
	_kind = kind
	_spawn_position = spawn_position
	_position = spawn_position
	_ground_y = spawn_position.y
	if _kind == LiftCarryConfig.KIND_CRYSTAL_KEY:
		_half_extent = 0.225
		_height = 0.70
	else:
		_half_extent = 0.35
		_height = 0.75
	_linked_target = linked_target


func get_entity_id() -> String:
	return _entity_id


func get_display_name() -> String:
	return _display_name


func get_kind() -> String:
	return _kind


func get_position() -> Vector3:
	return _position


func set_position(pos: Vector3) -> void:
	_position = pos
	if _linked_target != null and not _linked_target.is_defeated():
		_linked_target.set_current_position(pos)


func set_ground_y(y: float) -> void:
	_ground_y = y


func get_velocity() -> Vector3:
	return _velocity


func set_velocity(vel: Vector3) -> void:
	_velocity = vel


func get_state() -> String:
	return _state


func get_stack_base_id() -> String:
	return _stack_base_id


func get_stack_level() -> int:
	return _stack_level


func get_half_extent() -> float:
	return _half_extent


func get_height() -> float:
	return _height


func get_linked_target() -> CombatTargetCore:
	return _linked_target


func is_available_to_lift() -> bool:
	if _linked_target != null and _linked_target.is_defeated():
		return false
	return _state == LiftCarryConfig.STATE_GROUNDED or _state == LiftCarryConfig.STATE_STACKED


func is_stationary_on_ground() -> bool:
	if _linked_target != null and _linked_target.is_defeated():
		return false
	return _state == LiftCarryConfig.STATE_GROUNDED or _state == LiftCarryConfig.STATE_STACKED


func mark_carried(carrier_pos: Vector3, carry_height_offset: float) -> void:
	_state = LiftCarryConfig.STATE_CARRIED
	_stack_base_id = ""
	_stack_level = 1
	_velocity = Vector3.ZERO
	set_position(carrier_pos + Vector3(0.0, carry_height_offset, 0.0))


func mark_stacked_on(base_entity: CarryableEntityCore, vertical_step: float) -> void:
	if base_entity == null:
		return
	_state = LiftCarryConfig.STATE_STACKED
	_stack_base_id = base_entity.get_entity_id()
	_stack_level = base_entity.get_stack_level() + 1
	_velocity = Vector3.ZERO
	var base_pos: Vector3 = base_entity.get_position()
	set_position(Vector3(base_pos.x, base_pos.y + vertical_step, base_pos.z))


func mark_stacked_preserving_xz(base_entity: CarryableEntityCore, world_pos: Vector3) -> void:
	## Apila sobre base_entity conservando las coordenadas (x, z) de impacto/caída sin centrar.
	if base_entity == null:
		return
	_state = LiftCarryConfig.STATE_STACKED
	_stack_base_id = base_entity.get_entity_id()
	_stack_level = base_entity.get_stack_level() + 1
	_velocity = Vector3.ZERO
	_ground_y = world_pos.y
	set_position(world_pos)


func mark_placed_on_ground(target_pos: Vector3) -> void:
	_state = LiftCarryConfig.STATE_GROUNDED
	_stack_base_id = ""
	_stack_level = 1
	_velocity = Vector3.ZERO
	set_position(Vector3(target_pos.x, _ground_y, target_pos.z))


func launch_throw(facing_rad: float, config: LiftCarryConfig) -> void:
	_state = LiftCarryConfig.STATE_THROWN
	_stack_base_id = ""
	_stack_level = 1
	_hit_applied_on_current_throw = false

	var h_speed: float = LiftCarryConfig.fx32_per_frame_to_mps(config.throw_horizontal_fx32)
	var v_speed: float = LiftCarryConfig.fx32_per_frame_to_mps(config.throw_vertical_fx32)
	_velocity = Vector3(
		sin(facing_rad) * h_speed,
		v_speed,
		cos(facing_rad) * h_speed
	)


func has_applied_throw_hit() -> bool:
	return _hit_applied_on_current_throw


func mark_throw_hit_applied() -> void:
	_hit_applied_on_current_throw = true


func bounce_out_from(origin_pos: Vector3, ground_y: float, horiz_speed: float = 2.6, vert_speed: float = 2.2) -> void:
	_state = LiftCarryConfig.STATE_THROWN
	_stack_base_id = ""
	_stack_level = 1
	_hit_applied_on_current_throw = false
	_ground_y = ground_y
	var diff_xz := Vector2(_position.x - origin_pos.x, _position.z - origin_pos.z)
	if diff_xz.length_squared() <= 0.0004:
		diff_xz = Vector2(0.0, 1.0)
	var dir_xz: Vector2 = diff_xz.normalized()
	_position = Vector3(
		origin_pos.x + dir_xz.x * 0.95,
		maxf(_position.y, origin_pos.y + 0.35),
		origin_pos.z + dir_xz.y * 0.95
	)
	_velocity = Vector3(dir_xz.x * horiz_speed, vert_speed, dir_xz.y * horiz_speed)


func sync_from_linked_target_if_grounded() -> void:
	if _linked_target == null:
		return
	if _linked_target.is_defeated():
		_state = LiftCarryConfig.STATE_GROUNDED
		_stack_base_id = ""
		_stack_level = 1
		return
	if _state == LiftCarryConfig.STATE_GROUNDED:
		_position = _linked_target.get_current_position()


func step_thrown_physics(
	delta: float,
	config: LiftCarryConfig,
	arena_config: ArenaLayoutConfig = null,
	other_carryables: Array[CarryableEntityCore] = [],
	pushable_boxes: Array[PushableBoxCore] = []
) -> bool:
	## Retorna true cuando el objeto lanzado toca el suelo o la tapa superior de otra caja y aterriza.
	if _state != LiftCarryConfig.STATE_THROWN or delta <= 0.0:
		return false

	var ticks: int = maxi(1, int(roundf(delta * LiftCarryConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LiftCarryConfig.NDS_TICK_RATE
	var grav_accel: float = LiftCarryConfig.fx32_per_frame_to_mps(config.throw_gravity_per_frame_fx32) * LiftCarryConfig.NDS_TICK_RATE
	var obstacles: Array[Dictionary] = _build_box_obstacles(other_carryables, pushable_boxes)

	for _tick in range(ticks):
		_velocity.y -= grav_accel * dt
		var cand_pos := Vector3(
			_position.x + (_velocity.x * dt),
			_position.y,
			_position.z + (_velocity.z * dt)
		)

		if arena_config != null:
			var resolved: Vector3 = arena_config.resolve_wall_collisions(cand_pos, _half_extent)
			cand_pos.x = resolved.x
			cand_pos.z = resolved.z

		cand_pos = _resolve_horizontal_box_collisions(cand_pos, _position.y, obstacles)

		var next_y: float = _position.y + (_velocity.y * dt)
		var support_y: float = _ground_y
		var support_carryable: CarryableEntityCore = null

		if _velocity.y <= 0.0:
			for obs in obstacles:
				var obs_pos: Vector3 = obs["pos"]
				var obs_half: float = obs["half"]
				var obs_height: float = obs["height"]
				var min_sep: float = _half_extent + obs_half
				if absf(cand_pos.x - obs_pos.x) >= min_sep - 0.001 or absf(cand_pos.z - obs_pos.z) >= min_sep - 0.001:
					continue

				var obs_top: float = obs_pos.y + obs_height
				if _position.y >= obs_top - 0.14 and next_y <= obs_top:
					var obs_carryable: CarryableEntityCore = obs["carryable"] as CarryableEntityCore
					if obs_carryable != null and obs_carryable.get_stack_level() >= config.max_stack_height:
						cand_pos = _push_outside_xz(cand_pos, obs_pos, min_sep)
						continue
					if obs_top > support_y:
						support_y = obs_top
						support_carryable = obs_carryable

		if next_y <= support_y:
			cand_pos.y = support_y
			_velocity = Vector3.ZERO
			if support_carryable != null:
				mark_stacked_preserving_xz(support_carryable, cand_pos)
			else:
				_state = LiftCarryConfig.STATE_GROUNDED
				_stack_base_id = ""
				_stack_level = 1
				_ground_y = support_y
				set_position(cand_pos)
			return true

		cand_pos.y = next_y
		set_position(cand_pos)

	return false


func _build_box_obstacles(
	other_carryables: Array[CarryableEntityCore],
	pushable_boxes: Array[PushableBoxCore]
) -> Array[Dictionary]:
	var obstacles: Array[Dictionary] = []
	for other in other_carryables:
		if other == null or other == self or not other.is_stationary_on_ground():
			continue
		obstacles.append({
			"pos": other.get_position(),
			"half": other.get_half_extent(),
			"height": other.get_height(),
			"carryable": other
		})
	for box in pushable_boxes:
		if box == null:
			continue
		obstacles.append({
			"pos": box.get_position(),
			"half": box.get_half_extent(),
			"height": box.get_half_extent() * 1.9,
			"carryable": null
		})
	return obstacles


func _resolve_horizontal_box_collisions(
	cand_pos: Vector3,
	curr_y: float,
	obstacles: Array[Dictionary]
) -> Vector3:
	var resolved := cand_pos
	for obs in obstacles:
		var obs_pos: Vector3 = obs["pos"]
		var obs_half: float = obs["half"]
		var obs_height: float = obs["height"]
		if curr_y >= obs_pos.y + obs_height - 0.04 or curr_y + _height <= obs_pos.y + 0.04:
			continue
		var min_sep: float = _half_extent + obs_half
		var dx: float = resolved.x - obs_pos.x
		var dz: float = resolved.z - obs_pos.z
		if absf(dx) < min_sep and absf(dz) < min_sep:
			resolved = _push_outside_xz(resolved, obs_pos, min_sep)
	return resolved


func _push_outside_xz(cand_pos: Vector3, obs_pos: Vector3, min_sep: float) -> Vector3:
	var resolved := cand_pos
	var dx: float = resolved.x - obs_pos.x
	var dz: float = resolved.z - obs_pos.z
	var pen_x: float = min_sep - absf(dx)
	var pen_z: float = min_sep - absf(dz)
	if pen_x <= pen_z:
		resolved.x = obs_pos.x + ((1.0 if dx >= 0.0 else -1.0) * min_sep)
		_velocity.x = 0.0
	else:
		resolved.z = obs_pos.z + ((1.0 if dz >= 0.0 else -1.0) * min_sep)
		_velocity.z = 0.0
	return resolved
