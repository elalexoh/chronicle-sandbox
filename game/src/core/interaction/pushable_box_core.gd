class_name PushableBoxCore
extends RefCounted
## Entidad pura de caja empujable/jalable en el suelo (60 Hz / FX32 / 4 direcciones cardinales).
## Soporta detección de cara de contacto, empuje y jale (pull) con validación de espacio trasero,
## colisiones contra ArenaLayoutConfig y otras cajas, snap magnético a interruptores y reset.

var _box_id: String
var _display_name: String
var _spawn_position: Vector3
var _position: Vector3
var _ground_y: float = 0.0
var _half_extent: float = 0.45
var _push_speed_fx32: int = 128
var _push_contact_radius: float = 0.95
var _last_push_dir: Vector3 = Vector3.ZERO
var _is_moving: bool = false
var _blocked_last_step: bool = false
var _is_snapped_to_switch: bool = false
var _vertical_velocity: float = 0.0
var _is_falling: bool = false
var gravity_mps2: float = 20.0
var max_fall_speed_mps: float = 16.0


func _init(
	box_id: String,
	display_name: String,
	spawn_position: Vector3,
	half_extent: float = 0.45,
	push_speed_fx32: int = 128,
	_grid_snap_size: float = 0.0
) -> void:
	_box_id = box_id
	_display_name = display_name
	_spawn_position = spawn_position
	_position = spawn_position
	_ground_y = spawn_position.y
	_half_extent = maxf(0.15, half_extent)
	_push_speed_fx32 = maxi(1, push_speed_fx32)


func get_box_id() -> String:
	return _box_id


func get_display_name() -> String:
	return _display_name


func get_spawn_position() -> Vector3:
	return _spawn_position


func get_position() -> Vector3:
	return _position


func set_position(pos: Vector3) -> void:
	_position = pos


func get_half_extent() -> float:
	return _half_extent


func get_push_speed_mps() -> float:
	return LiftCarryConfig.fx32_per_frame_to_mps(_push_speed_fx32)


func get_last_push_dir() -> Vector3:
	return _last_push_dir


func is_moving() -> bool:
	return _is_moving


func clear_moving() -> void:
	_is_moving = false


func was_blocked_last_step() -> bool:
	return _blocked_last_step


func is_snapped_to_switch() -> bool:
	return _is_snapped_to_switch


func is_falling() -> bool:
	return _is_falling


func get_vertical_velocity() -> float:
	return _vertical_velocity


func reset_to_spawn() -> void:
	_position = _spawn_position
	_last_push_dir = Vector3.ZERO
	_is_moving = false
	_blocked_last_step = false
	_is_snapped_to_switch = false
	_vertical_velocity = 0.0
	_is_falling = false


static func quantize_direction_4way(dir_xz: Vector2) -> Vector2:
	if dir_xz.length_squared() <= 0.0001:
		return Vector2.ZERO
	if absf(dir_xz.x) >= absf(dir_xz.y):
		return Vector2(1.0 if dir_xz.x >= 0.0 else -1.0, 0.0)
	return Vector2(0.0, 1.0 if dir_xz.y >= 0.0 else -1.0)


func detect_contact_face(player_pos: Vector3, surface_margin: float = 0.62) -> Vector3:
	## Retorna la normal cardinal desde la caja hacia el jugador si está frente a una cara válida,
	## o Vector3.ZERO si está fuera de alcance o en una esquina ambigua.
	if absf(player_pos.y - _position.y) > 0.65:
		return Vector3.ZERO

	var dx: float = player_pos.x - _position.x
	var dz: float = player_pos.z - _position.z
	var abs_x: float = absf(dx)
	var abs_z: float = absf(dz)
	var max_reach: float = _half_extent + surface_margin
	var corner_tolerance: float = _half_extent + 0.30

	if abs_x > max_reach or abs_z > max_reach:
		return Vector3.ZERO
	if abs_x <= 0.001 and abs_z <= 0.001:
		return Vector3.ZERO

	if abs_x >= abs_z:
		if abs_z > corner_tolerance:
			return Vector3.ZERO
		return Vector3(1.0 if dx >= 0.0 else -1.0, 0.0, 0.0)
	else:
		if abs_x > corner_tolerance:
			return Vector3.ZERO
		return Vector3(0.0, 0.0, 1.0 if dz >= 0.0 else -1.0)


func can_be_pushed_by(player_pos: Vector3, player_move_dir: Vector3) -> bool:
	var face: Vector3 = detect_contact_face(player_pos, _push_contact_radius - _half_extent)
	if face == Vector3.ZERO:
		return false
	var move_xz := Vector2(player_move_dir.x, player_move_dir.z)
	if move_xz.length_squared() <= 0.0001:
		return false
	var into_box := Vector2(-face.x, -face.z)
	return move_xz.normalized().dot(into_box) >= 0.45


func try_push(
	player_pos: Vector3,
	player_move_dir: Vector3,
	delta: float,
	arena_config: ArenaLayoutConfig = null,
	other_boxes: Array[PushableBoxCore] = []
) -> bool:
	if delta <= 0.0 or not can_be_pushed_by(player_pos, player_move_dir):
		_is_moving = false
		return false
	var face: Vector3 = detect_contact_face(player_pos, _push_contact_radius - _half_extent)
	var res: Dictionary = move_along_axis(-face, delta, arena_config, other_boxes)
	return bool(res.get("moved", false))


func has_box_on_top(other_boxes: Array[PushableBoxCore]) -> bool:
	var min_top_y: float = _position.y + 0.45
	var max_top_y: float = _position.y + (_half_extent * 2.0) + 0.35
	for other in other_boxes:
		if other == null or other == self:
			continue
		var oy: float = other.get_position().y
		if oy < min_top_y or oy > max_top_y:
			continue
		var min_sep: float = (_half_extent + other.get_half_extent()) - 0.05
		var dx: float = absf(other.get_position().x - _position.x)
		var dz: float = absf(other.get_position().z - _position.z)
		if dx < min_sep and dz < min_sep:
			return true
	return false


func move_along_axis(
	axis_dir: Vector3,
	delta: float,
	arena_config: ArenaLayoutConfig = null,
	other_boxes: Array[PushableBoxCore] = [],
	player_pos: Vector3 = Vector3.ZERO,
	check_player_back: bool = false,
	player_radius: float = 0.35,
	world_blocker_fn: Callable = Callable(),
	player_world_blocker_fn: Callable = Callable()
) -> Dictionary:
	_is_moving = false
	_blocked_last_step = false
	if delta <= 0.0:
		return {"moved": false, "blocked": false, "displacement": Vector3.ZERO}
	if has_box_on_top(other_boxes):
		_blocked_last_step = true
		return {"moved": false, "blocked": true, "displacement": Vector3.ZERO}

	var dir_2d: Vector2 = quantize_direction_4way(Vector2(axis_dir.x, axis_dir.z))
	if dir_2d.length_squared() <= 0.0001:
		return {"moved": false, "blocked": false, "displacement": Vector3.ZERO}

	var dir_3d := Vector3(dir_2d.x, 0.0, dir_2d.y)
	var ticks: int = maxi(1, int(roundf(delta * LiftCarryConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LiftCarryConfig.NDS_TICK_RATE
	var speed_mps: float = get_push_speed_mps()

	var candidate_pos: Vector3 = _position
	var blocked: bool = false

	for _tick in range(ticks):
		var step_pos: Vector3 = candidate_pos + (dir_3d * speed_mps * dt)
		step_pos.y = candidate_pos.y

		if arena_config != null:
			var resolved: Vector3 = arena_config.resolve_wall_collisions(step_pos, _half_extent)
			if Vector2(resolved.x - step_pos.x, resolved.z - step_pos.z).length_squared() > 0.00001:
				step_pos.x = resolved.x
				step_pos.z = resolved.z
				blocked = true

		if _overlaps_other_box(step_pos, other_boxes):
			blocked = true
			break

		if world_blocker_fn.is_valid() and bool(world_blocker_fn.call(step_pos)):
			blocked = true
			break

		if check_player_back:
			var step_delta: Vector3 = step_pos - _position
			var next_player_pos: Vector3 = player_pos + step_delta
			if _player_blocked_behind(next_player_pos, player_radius, arena_config, other_boxes, player_world_blocker_fn):
				blocked = true
				break

		if step_pos.distance_squared_to(candidate_pos) <= 0.0000001:
			blocked = true
			break

		candidate_pos = step_pos

	var total_disp: Vector3 = candidate_pos - _position
	if total_disp.length_squared() <= 0.000001:
		_blocked_last_step = blocked
		return {"moved": false, "blocked": blocked, "displacement": Vector3.ZERO}

	_position = candidate_pos
	_last_push_dir = dir_3d
	_is_moving = true
	_blocked_last_step = blocked
	_is_snapped_to_switch = false
	return {"moved": true, "blocked": blocked, "displacement": total_disp}


func step_switch_snap(
	switch_positions: Array[Vector3],
	snap_radius: float,
	delta: float,
	snap_speed_mps: float = 3.5
) -> Dictionary:
	if delta <= 0.0 or snap_radius <= 0.0 or switch_positions.is_empty():
		return {"snapping": false, "snapped_now": false, "switch_pos": Vector3.ZERO}

	for sw_pos in switch_positions:
		if absf(_position.y - sw_pos.y) > 0.65:
			continue
		var diff_xz := Vector2(sw_pos.x - _position.x, sw_pos.z - _position.z)
		var dist: float = diff_xz.length()
		if dist > snap_radius:
			continue
		if dist <= 0.02:
			_position.x = sw_pos.x
			_position.z = sw_pos.z
			var just_snapped: bool = not _is_snapped_to_switch
			_is_snapped_to_switch = true
			return {"snapping": false, "snapped_now": just_snapped, "switch_pos": sw_pos}

		var step_dist: float = minf(dist, snap_speed_mps * delta)
		var dir_xz: Vector2 = diff_xz / dist
		_position.x += dir_xz.x * step_dist
		_position.z += dir_xz.y * step_dist
		var finished: bool = (dist - step_dist) <= 0.02
		if finished:
			_position.x = sw_pos.x
			_position.z = sw_pos.z
		var snapped_now: bool = finished and not _is_snapped_to_switch
		_is_snapped_to_switch = finished
		return {"snapping": not finished, "snapped_now": snapped_now, "switch_pos": sw_pos}

	_is_snapped_to_switch = false
	return {"snapping": false, "snapped_now": false, "switch_pos": Vector3.ZERO}


func step_gravity(delta: float, support_ground_y: float = 0.0) -> Dictionary:
	if delta <= 0.0:
		return {"falling": _is_falling, "landed_now": false}

	if _position.y <= support_ground_y + 0.005:
		var was_falling: bool = _is_falling
		_position.y = support_ground_y
		_vertical_velocity = 0.0
		_is_falling = false
		return {"falling": false, "landed_now": was_falling}

	_is_falling = true
	_is_snapped_to_switch = false
	var ticks: int = maxi(1, int(roundf(delta * LiftCarryConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LiftCarryConfig.NDS_TICK_RATE
	var landed_now: bool = false

	for _tick in range(ticks):
		_vertical_velocity = maxf(_vertical_velocity - gravity_mps2 * dt, -max_fall_speed_mps)
		_position.y += _vertical_velocity * dt
		if _position.y <= support_ground_y:
			_position.y = support_ground_y
			_vertical_velocity = 0.0
			_is_falling = false
			landed_now = true
			break

	return {"falling": _is_falling, "landed_now": landed_now}


func _player_blocked_behind(
	next_player_pos: Vector3,
	player_radius: float,
	arena_config: ArenaLayoutConfig,
	other_boxes: Array[PushableBoxCore],
	player_world_blocker_fn: Callable = Callable()
) -> bool:
	if player_world_blocker_fn.is_valid() and bool(player_world_blocker_fn.call(next_player_pos)):
		return true

	if arena_config != null:
		var resolved: Vector3 = arena_config.resolve_wall_collisions(next_player_pos, player_radius)
		if Vector2(resolved.x - next_player_pos.x, resolved.z - next_player_pos.z).length_squared() > 0.0001:
			return true

	for other in other_boxes:
		if other == null or other == self:
			continue
		if absf(other.get_position().y - next_player_pos.y) > 0.65:
			continue
		var min_sep: float = player_radius + other.get_half_extent()
		var dx: float = absf(next_player_pos.x - other.get_position().x)
		var dz: float = absf(next_player_pos.z - other.get_position().z)
		if dx < min_sep and dz < min_sep:
			return true
	return false


func _overlaps_other_box(candidate_pos: Vector3, other_boxes: Array[PushableBoxCore]) -> bool:
	for other in other_boxes:
		if other == null or other == self:
			continue
		if absf(other.get_position().y - candidate_pos.y) > 0.6:
			continue
		var min_sep: float = _half_extent + other.get_half_extent()
		var dx: float = absf(candidate_pos.x - other.get_position().x)
		var dz: float = absf(candidate_pos.z - other.get_position().z)
		if dx < min_sep and dz < min_sep:
			return true
	return false
