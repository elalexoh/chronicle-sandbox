class_name FracturedWallCore
extends RefCounted
## Núcleo puro de muro falso fracturado destructible (Clean Core, sin SceneTree).
## Resiste un número configurable de golpes melee (por defecto 2), evita multi-hit por swing_id
## y calcula colapso con parámetros de hitstop y micro-shake.

const STATE_INTACT: int = 0
const STATE_CRACKED: int = 1
const STATE_COLLAPSED: int = 2

var _wall_id: String
var _max_hits: int
var _remaining_hits: int
var _half_extents: Vector3
var _last_swing_id: int = -1

var hit_hitstop_frames: int = 4
var collapse_hitstop_frames: int = 8
var hit_shake_intensity: float = 0.16
var hit_shake_duration: float = 0.14
var collapse_shake_intensity: float = 0.34
var collapse_shake_duration: float = 0.28


func _init(
	wall_id: String = "fractured_wall",
	max_hits: int = 2,
	half_extents: Vector3 = Vector3(1.0, 1.25, 0.35)
) -> void:
	_wall_id = wall_id if wall_id != "" else "fractured_wall"
	_max_hits = maxi(1, max_hits)
	_remaining_hits = _max_hits
	_half_extents = Vector3(
		maxf(0.1, absf(half_extents.x)),
		maxf(0.1, absf(half_extents.y)),
		maxf(0.1, absf(half_extents.z))
	)


func get_wall_id() -> String:
	return _wall_id


func get_max_hits() -> int:
	return _max_hits


func get_remaining_hits() -> int:
	return _remaining_hits


func set_half_extents(half_extents: Vector3) -> void:
	_half_extents = Vector3(
		maxf(0.1, absf(half_extents.x)),
		maxf(0.1, absf(half_extents.y)),
		maxf(0.1, absf(half_extents.z))
	)


func get_half_extents() -> Vector3:
	return _half_extents


func is_collapsed() -> bool:
	return _remaining_hits <= 0


func get_state() -> int:
	if _remaining_hits <= 0:
		return STATE_COLLAPSED
	if _remaining_hits < _max_hits:
		return STATE_CRACKED
	return STATE_INTACT


func can_be_hit_by_swing(swing_id: int) -> bool:
	if is_collapsed():
		return false
	if swing_id < 0:
		return true
	return swing_id != _last_swing_id


func reset(new_max_hits: int = -1) -> void:
	if new_max_hits > 0:
		_max_hits = new_max_hits
	_remaining_hits = _max_hits
	_last_swing_id = -1


func apply_hit(swing_id: int = -1) -> Dictionary:
	if not can_be_hit_by_swing(swing_id):
		return {
			"hit": false,
			"collapsed": is_collapsed(),
			"remaining_hits": _remaining_hits,
			"hitstop_frames": 0,
			"shake_intensity": 0.0,
			"shake_duration": 0.0,
		}

	if swing_id >= 0:
		_last_swing_id = swing_id
	_remaining_hits = maxi(0, _remaining_hits - 1)
	var collapsed_now: bool = (_remaining_hits == 0)

	return {
		"hit": true,
		"collapsed": collapsed_now,
		"remaining_hits": _remaining_hits,
		"hitstop_frames": collapse_hitstop_frames if collapsed_now else hit_hitstop_frames,
		"shake_intensity": collapse_shake_intensity if collapsed_now else hit_shake_intensity,
		"shake_duration": collapse_shake_duration if collapsed_now else hit_shake_duration,
	}


func try_melee_hit(
	swing_id: int,
	attacker_pos: Vector3,
	attacker_facing_rad: float,
	melee_reach: float,
	arc_dot_threshold: float,
	wall_pos: Vector3,
	is_spin: bool = false,
	wall_yaw_rad: float = 0.0
) -> Dictionary:
	if not can_be_hit_by_swing(swing_id):
		return _empty_hit_result()

	var delta_world: Vector3 = attacker_pos - wall_pos
	if absf(delta_world.y) > (_half_extents.y + 1.25):
		return _empty_hit_result()

	var cos_y: float = cos(-wall_yaw_rad)
	var sin_y: float = sin(-wall_yaw_rad)
	var local_x: float = delta_world.x * cos_y + delta_world.z * sin_y
	var local_z: float = -delta_world.x * sin_y + delta_world.z * cos_y

	var clamped_x: float = clampf(local_x, -_half_extents.x, _half_extents.x)
	var clamped_z: float = clampf(local_z, -_half_extents.z, _half_extents.z)

	var inv_cos: float = cos(wall_yaw_rad)
	var inv_sin: float = sin(wall_yaw_rad)
	var closest_world_x: float = wall_pos.x + (clamped_x * inv_cos + clamped_z * inv_sin)
	var closest_world_z: float = wall_pos.z + (-clamped_x * inv_sin + clamped_z * inv_cos)

	var to_wall_horiz := Vector3(closest_world_x - attacker_pos.x, 0.0, closest_world_z - attacker_pos.z)
	var dist: float = to_wall_horiz.length()
	if dist > maxf(0.2, melee_reach):
		return _empty_hit_result()

	if not is_spin and dist > 0.05:
		var forward_dir := Vector3(sin(attacker_facing_rad), 0.0, cos(attacker_facing_rad))
		var dir_to_wall: Vector3 = to_wall_horiz / dist
		if forward_dir.dot(dir_to_wall) < arc_dot_threshold:
			return _empty_hit_result()

	return apply_hit(swing_id)


func _empty_hit_result() -> Dictionary:
	return {
		"hit": false,
		"collapsed": is_collapsed(),
		"remaining_hits": _remaining_hits,
		"hitstop_frames": 0,
		"shake_intensity": 0.0,
		"shake_duration": 0.0,
	}


static func compute_wall_layout(
	total_size: Vector3,
	breakable_width: float,
	breakable_offset_x: float = 0.0
) -> Dictionary:
	var total_w: float = maxf(0.2, total_size.x)
	var bw: float = clampf(breakable_width, 0.2, total_w)
	var half_total: float = total_w * 0.5
	var half_b: float = bw * 0.5
	var max_offset: float = maxf(0.0, half_total - half_b)
	var center_x: float = clampf(breakable_offset_x, -max_offset, max_offset)
	var left_w: float = maxf(0.0, (center_x - half_b) - (-half_total))
	var right_w: float = maxf(0.0, half_total - (center_x + half_b))
	return {
		"total_width": total_w,
		"left_width": left_w,
		"left_center_x": -half_total + (left_w * 0.5),
		"breakable_width": bw,
		"breakable_center_x": center_x,
		"right_width": right_w,
		"right_center_x": half_total - (right_w * 0.5),
	}
