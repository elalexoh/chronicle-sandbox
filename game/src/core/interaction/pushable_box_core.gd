class_name PushableBoxCore
extends RefCounted
## Entidad pura de caja empujable en el suelo (60 Hz / FX32 / 8 direcciones).
## Permite al jugador empujar cajas pesadas hacia sensores de peso (WeightSwitchMarker)
## respetando colisiones de muros (ArenaLayoutConfig) y otras cajas.

var _box_id: String
var _display_name: String
var _spawn_position: Vector3
var _position: Vector3
var _ground_y: float = 0.0
var _half_extent: float = 0.45
var _push_speed_fx32: int = 128
var _push_contact_radius: float = 0.95
var _grid_snap_size: float = 0.0
var _last_push_dir: Vector3 = Vector3.ZERO
var _push_accum: Vector3 = Vector3.ZERO


func _init(
	box_id: String,
	display_name: String,
	spawn_position: Vector3,
	half_extent: float = 0.45,
	push_speed_fx32: int = 128,
	grid_snap_size: float = 0.0
) -> void:
	_box_id = box_id
	_display_name = display_name
	_spawn_position = spawn_position
	_position = spawn_position
	_ground_y = spawn_position.y
	_half_extent = maxf(0.15, half_extent)
	_push_speed_fx32 = maxi(1, push_speed_fx32)
	_grid_snap_size = maxf(0.0, grid_snap_size)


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


func reset_to_spawn() -> void:
	_position = _spawn_position
	_last_push_dir = Vector3.ZERO


static func quantize_direction_8way(dir_xz: Vector2) -> Vector2:
	if dir_xz.length_squared() <= 0.0001:
		return Vector2.ZERO
	var angle: float = atan2(dir_xz.y, dir_xz.x)
	var octant: int = int(roundf(angle / (PI / 4.0)))
	var snapped_angle: float = float(octant) * (PI / 4.0)
	return Vector2(cos(snapped_angle), sin(snapped_angle)).normalized()


func can_be_pushed_by(player_pos: Vector3, player_move_dir: Vector3) -> bool:
	if absf(player_pos.y - _position.y) > 0.6:
		return false

	var move_xz := Vector2(player_move_dir.x, player_move_dir.z)
	if move_xz.length_squared() <= 0.0001:
		return false

	var to_box := Vector2(_position.x - player_pos.x, _position.z - player_pos.z)
	var dist: float = to_box.length()
	if dist <= 0.001 or dist > _push_contact_radius:
		return false

	var align: float = move_xz.normalized().dot(to_box / dist)
	return align >= 0.45


func try_push(
	player_pos: Vector3,
	player_move_dir: Vector3,
	delta: float,
	arena_config: ArenaLayoutConfig = null,
	other_boxes: Array[PushableBoxCore] = []
) -> bool:
	if delta <= 0.0 or not can_be_pushed_by(player_pos, player_move_dir):
		return false

	var move_xz := Vector2(player_move_dir.x, player_move_dir.z)
	var push_dir_2d: Vector2 = quantize_direction_8way(move_xz)
	if push_dir_2d.length_squared() <= 0.0001:
		return false

	var push_dir_3d := Vector3(push_dir_2d.x, 0.0, push_dir_2d.y)
	var ticks: int = maxi(1, int(roundf(delta * LiftCarryConfig.NDS_TICK_RATE)))
	var dt: float = 1.0 / LiftCarryConfig.NDS_TICK_RATE
	var speed_mps: float = get_push_speed_mps()

	var candidate_pos: Vector3 = _position
	for _tick in range(ticks):
		var step_pos: Vector3 = candidate_pos + (push_dir_3d * speed_mps * dt)
		step_pos.y = _ground_y
		if arena_config != null:
			var resolved: Vector3 = arena_config.resolve_wall_collisions(step_pos, _half_extent)
			step_pos.x = resolved.x
			step_pos.z = resolved.z
		if _overlaps_other_box(step_pos, other_boxes):
			break
		candidate_pos = step_pos

	if _grid_snap_size > 0.0:
		_push_accum += candidate_pos - _position
		var snap_dx: float = float(int(_push_accum.x / _grid_snap_size)) * _grid_snap_size
		var snap_dz: float = float(int(_push_accum.z / _grid_snap_size)) * _grid_snap_size
		if absf(snap_dx) < _grid_snap_size and absf(snap_dz) < _grid_snap_size:
			return false
		_push_accum.x -= snap_dx
		_push_accum.z -= snap_dz
		candidate_pos = Vector3(_position.x + snap_dx, _ground_y, _position.z + snap_dz)
		if arena_config != null:
			var resolved_snap: Vector3 = arena_config.resolve_wall_collisions(candidate_pos, _half_extent)
			candidate_pos.x = resolved_snap.x
			candidate_pos.z = resolved_snap.z
		if _overlaps_other_box(candidate_pos, other_boxes):
			return false

	if candidate_pos.distance_squared_to(_position) <= 0.000001:
		return false

	_position = candidate_pos
	_last_push_dir = push_dir_3d
	return true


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
