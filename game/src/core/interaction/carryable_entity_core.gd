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
	arena_config: ArenaLayoutConfig = null
) -> bool:
	## Retorna true cuando el objeto lanzado toca el suelo y aterriza.
	if _state != LiftCarryConfig.STATE_THROWN or delta <= 0.0:
		return false

	var ticks: int = maxi(1, int(roundf(delta * LiftCarryConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LiftCarryConfig.NDS_TICK_RATE
	var grav_accel: float = LiftCarryConfig.fx32_per_frame_to_mps(config.throw_gravity_per_frame_fx32) * LiftCarryConfig.NDS_TICK_RATE

	for _tick in range(ticks):
		_velocity.y -= grav_accel * dt
		var next_pos: Vector3 = _position + (_velocity * dt)

		if arena_config != null:
			var resolved: Vector3 = arena_config.resolve_wall_collisions(next_pos, 0.42)
			next_pos.x = resolved.x
			next_pos.z = resolved.z

		if next_pos.y <= _ground_y:
			next_pos.y = _ground_y
			_velocity = Vector3.ZERO
			_state = LiftCarryConfig.STATE_GROUNDED
			set_position(next_pos)
			return true

		set_position(next_pos)

	return false
