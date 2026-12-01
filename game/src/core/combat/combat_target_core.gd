class_name CombatTargetCore
extends RefCounted
## Entidad pura de dominio que modela un objetivo de combate en la arena:
## Soporta Dummy de entrenamiento inmortal (`is_immortal = true`) y monstruos con HP finito,
## defensa, knockback FX32 amortiguado a 60 Hz, hitstop, parpadeo de daño y respawn automático.

var _target_id: String
var _display_name: String
var _max_hp: int
var _current_hp: int
var _defense: int
var _is_immortal: bool
var _is_stationary: bool = false
var _knockback_multiplier: float = 1.0
var _knockback_damping: float = -1.0
var _surface_material: String = "metal"
var _spawn_position: Vector3
var _current_position: Vector3
var _respawn_seconds: float

var _defeated: bool = false
var _respawn_timer_sec: float = 0.0
var _hitstop_frames_remaining: int = 0
var _flash_frames_remaining: int = 0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _total_damage_taken: int = 0
var _last_hit_swing_id: int = -1
var _incoming_damage_multiplier: float = 1.0
var _heavy_hit_pending: bool = false
var _xp_reward: int = 0
var _xp_claimed: bool = false


func _init(
	target_id: String,
	display_name: String,
	max_hp: int,
	defense: int,
	immortal: bool,
	spawn_position: Vector3,
	respawn_seconds: float = 3.0,
	xp_reward: int = -1
) -> void:
	_target_id = target_id
	_display_name = display_name
	_max_hp = maxi(1, max_hp)
	_current_hp = _max_hp
	_defense = maxi(0, defense)
	_is_immortal = immortal
	_spawn_position = spawn_position
	_current_position = spawn_position
	_respawn_seconds = maxf(0.0, respawn_seconds)
	if xp_reward >= 0:
		_xp_reward = xp_reward
	else:
		_xp_reward = 0 if is_immortal else 25


func get_target_id() -> String:
	return _target_id


func get_display_name() -> String:
	return _display_name


func get_max_hp() -> int:
	return _max_hp


func get_current_hp() -> int:
	return _current_hp


func get_defense() -> int:
	return _defense


func is_immortal() -> bool:
	return _is_immortal


func get_surface_material() -> String:
	return _surface_material


func set_surface_material(material_type: String) -> void:
	_surface_material = material_type


func set_stationary(stationary: bool) -> void:
	_is_stationary = stationary


func is_stationary() -> bool:
	return _is_stationary


func set_knockback_multiplier(mult: float) -> void:
	_knockback_multiplier = maxf(0.0, mult)


func get_knockback_multiplier() -> float:
	return _knockback_multiplier


func set_knockback_damping(damping: float) -> void:
	_knockback_damping = clampf(damping, 0.0, 0.99) if damping >= 0.0 else -1.0


func get_knockback_damping() -> float:
	return _knockback_damping


func is_defeated() -> bool:
	return _defeated


func set_xp_reward(amount: int) -> void:
	_xp_reward = maxi(0, amount)


func get_xp_reward() -> int:
	return _xp_reward


func consume_xp_reward() -> int:
	if not _defeated or _xp_claimed or _xp_reward <= 0:
		return 0
	_xp_claimed = true
	return _xp_reward


func get_spawn_position() -> Vector3:
	return _spawn_position


func get_current_position() -> Vector3:
	return _current_position


func set_current_position(pos: Vector3) -> void:
	_current_position = pos


func get_hitstop_frames_remaining() -> int:
	return _hitstop_frames_remaining


func is_flashing() -> bool:
	return _flash_frames_remaining > 0


func get_flash_frames_remaining() -> int:
	return _flash_frames_remaining


func get_knockback_velocity() -> Vector3:
	return _knockback_velocity


func get_total_damage_taken() -> int:
	return _total_damage_taken


func get_last_hit_swing_id() -> int:
	return _last_hit_swing_id


func set_incoming_damage_multiplier(mult: float) -> void:
	_incoming_damage_multiplier = maxf(0.1, mult)


func get_incoming_damage_multiplier() -> float:
	return _incoming_damage_multiplier


func mark_heavy_hit() -> void:
	_heavy_hit_pending = true


func consume_heavy_hit() -> bool:
	var was_pending: bool = _heavy_hit_pending
	_heavy_hit_pending = false
	return was_pending


func get_respawn_timer_sec() -> float:
	return _respawn_timer_sec


func can_be_hit_by_swing(swing_id: int) -> bool:
	return not _defeated and swing_id > 0 and _last_hit_swing_id != swing_id


func apply_hit(
	swing_id: int,
	raw_damage: int,
	knockback_dir: Vector3,
	knockback_fx32: int,
	hitstop_frames: int,
	flash_frames: int
) -> int:
	_last_hit_swing_id = swing_id
	var base_damage: int = maxi(1, raw_damage - _defense)
	var final_damage: int = maxi(1, int(roundf(float(base_damage) * _incoming_damage_multiplier)))
	_total_damage_taken += final_damage

	_hitstop_frames_remaining = maxi(_hitstop_frames_remaining, hitstop_frames)
	_flash_frames_remaining = maxi(_flash_frames_remaining, flash_frames)

	var kb_speed_mps: float = 0.0 if _is_stationary else (MeleeCombatConfig.fx32_per_frame_to_mps(knockback_fx32) * _knockback_multiplier)
	var horiz_dir := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if horiz_dir.length_squared() > 0.0001:
		horiz_dir = horiz_dir.normalized()
	else:
		horiz_dir = Vector3(0.0, 0.0, 1.0)
	_knockback_velocity = horiz_dir * kb_speed_mps

	if _is_immortal:
		_current_hp = maxi(1, _current_hp - final_damage)
	else:
		_current_hp = maxi(0, _current_hp - final_damage)
		if _current_hp == 0:
			_defeated = true
			_respawn_timer_sec = _respawn_seconds

	return final_damage


func step_target(
	delta: float,
	damping_per_frame: float = 0.80,
	arena_config: ArenaLayoutConfig = null
) -> bool:
	if delta <= 0.0:
		return false

	if _defeated:
		if _respawn_seconds > 0.0:
			_respawn_timer_sec = maxf(0.0, _respawn_timer_sec - delta)
			if _respawn_timer_sec <= 0.0:
				_defeated = false
				_xp_claimed = false
				_current_hp = _max_hp
				_current_position = _spawn_position
				_knockback_velocity = Vector3.ZERO
				_hitstop_frames_remaining = 0
				_flash_frames_remaining = 0
				return true
		return false

	var ticks: int = maxi(1, int(roundf(delta * MeleeCombatConfig.NDS_TICK_RATE)))
	var frame_dt: float = 1.0 / MeleeCombatConfig.NDS_TICK_RATE
	var effective_damping: float = _knockback_damping if _knockback_damping >= 0.0 else damping_per_frame

	for _tick in range(ticks):
		if _flash_frames_remaining > 0:
			_flash_frames_remaining -= 1

		if _hitstop_frames_remaining > 0:
			_hitstop_frames_remaining -= 1
			continue

		if _knockback_velocity.length_squared() > 0.001:
			_current_position += _knockback_velocity * frame_dt
			_knockback_velocity *= effective_damping
			if _knockback_velocity.length_squared() <= 0.005:
				_knockback_velocity = Vector3.ZERO
			if arena_config != null:
				_current_position = arena_config.resolve_wall_collisions(_current_position, 0.45)

	return false


func force_respawn() -> void:
	_defeated = false
	_xp_claimed = false
	_current_hp = _max_hp
	_current_position = _spawn_position
	_knockback_velocity = Vector3.ZERO
	_hitstop_frames_remaining = 0
	_flash_frames_remaining = 0
	_respawn_timer_sec = 0.0
	_last_hit_swing_id = -1
	_incoming_damage_multiplier = 1.0
	_heavy_hit_pending = false
