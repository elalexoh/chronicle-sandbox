class_name EnemyAICore
extends RefCounted
## Máquina de estados de IA de combate cuerpo a cuerpo y repertorio táctico a 60 Hz (sin SceneTree).
## Reutilizable por jefes (WyvernBossCore) y futuros enemigos de mazmorra.

enum AIState {
	IDLE,
	CHASE,
	WINDUP,
	ATTACK,
	RECOVER,
	RETURNING,
	STAGGERED,
	DEAD,
}

enum AttackPattern {
	FRONT_BITE,
	TAIL_SWEEP,
	FIRE_BREATH,
}

var _config: EnemyAIConfig
var _state: AIState = AIState.IDLE
var _active_pattern: AttackPattern = AttackPattern.FRONT_BITE
var _spawn_position: Vector3 = Vector3.ZERO
var _current_position: Vector3 = Vector3.ZERO
var _initial_facing_rad: float = 0.0
var _facing_rad: float = 0.0
var _state_timer_sec: float = 0.0
var _attack_swing_id: int = 0
var _desired_velocity: Vector3 = Vector3.ZERO

var _is_enraged: bool = false
var _combo_remaining: int = 0
var _ranged_cooldown_timer: float = 0.0
var _stagger_duration_target: float = 1.5
var _projectile_emitted_this_attack: bool = false


func _init(
	config: EnemyAIConfig = null,
	spawn_position: Vector3 = Vector3.ZERO,
	initial_facing_rad: float = 0.0
) -> void:
	_config = config if config != null else EnemyAIConfig.new()
	_spawn_position = spawn_position
	_current_position = spawn_position
	_initial_facing_rad = initial_facing_rad
	_facing_rad = initial_facing_rad


func reset() -> void:
	_state = AIState.IDLE
	_active_pattern = AttackPattern.FRONT_BITE
	_current_position = _spawn_position
	_facing_rad = _initial_facing_rad
	_state_timer_sec = 0.0
	_desired_velocity = Vector3.ZERO
	_is_enraged = false
	_combo_remaining = 0
	_ranged_cooldown_timer = 0.0
	_projectile_emitted_this_attack = false


func get_config() -> EnemyAIConfig:
	return _config


func get_state() -> AIState:
	return _state


func get_active_pattern() -> AttackPattern:
	return _active_pattern


func is_enraged() -> bool:
	return _is_enraged


func set_enraged(enabled: bool) -> void:
	_is_enraged = enabled


func get_spawn_position() -> Vector3:
	return _spawn_position


func set_spawn_position(pos: Vector3) -> void:
	_spawn_position = pos


func get_current_position() -> Vector3:
	return _current_position


func set_current_position(pos: Vector3) -> void:
	_current_position = pos


func get_facing_rad() -> float:
	return _facing_rad


func get_forward_direction() -> Vector3:
	return Vector3(sin(_facing_rad), 0.0, cos(_facing_rad))


func get_desired_velocity() -> Vector3:
	return _desired_velocity


func get_state_timer_sec() -> float:
	return _state_timer_sec


func get_ranged_cooldown_remaining() -> float:
	return _ranged_cooldown_timer


func get_state_duration_sec() -> float:
	match _state:
		AIState.WINDUP:
			return _config.windup_sec * (_config.enrage_windup_mult if _is_enraged else 1.0)
		AIState.ATTACK:
			return _config.attack_duration_sec
		AIState.RECOVER:
			return _config.attack_cooldown_sec * (_config.enrage_cooldown_mult if _is_enraged else 1.0)
		AIState.STAGGERED:
			return _stagger_duration_target
		_:
			return 0.0


func get_attack_swing_id() -> int:
	return _attack_swing_id


func is_attack_hitbox_active() -> bool:
	return _state == AIState.ATTACK and _active_pattern != AttackPattern.FIRE_BREATH


func get_attack_hitbox_center() -> Vector3:
	if _active_pattern == AttackPattern.TAIL_SWEEP:
		return _current_position
	return _current_position + get_forward_direction() * _config.attack_reach


func get_attack_hitbox_radius() -> float:
	if _active_pattern == AttackPattern.TAIL_SWEEP:
		return _config.tail_sweep_radius
	return _config.attack_hitbox_radius


func get_active_attack_damage() -> int:
	match _active_pattern:
		AttackPattern.TAIL_SWEEP:
			return _config.tail_sweep_damage
		AttackPattern.FIRE_BREATH:
			return _config.ranged_damage
		_:
			return _config.attack_damage


func get_active_knockback_speed() -> float:
	match _active_pattern:
		AttackPattern.TAIL_SWEEP:
			return _config.tail_sweep_knockback_mps
		AttackPattern.FIRE_BREATH:
			return _config.ranged_knockback_mps
		_:
			return _config.knockback_speed_mps


func trigger_stagger(duration_sec: float = -1.0) -> void:
	if _state == AIState.DEAD:
		return
	_stagger_duration_target = duration_sec if duration_sec > 0.0 else _config.stagger_duration_sec
	_combo_remaining = 0
	_desired_velocity = Vector3.ZERO
	_enter_state(AIState.STAGGERED)


func tick(
	delta_sec: float,
	player_pos: Vector3,
	player_alive: bool,
	is_alive: bool
) -> Dictionary:
	var prev_state: AIState = _state

	if not is_alive:
		if _state != AIState.DEAD:
			_enter_state(AIState.DEAD)
		_desired_velocity = Vector3.ZERO
		_combo_remaining = 0
		return _build_result(prev_state != _state, false)

	if _state == AIState.DEAD:
		_enter_state(AIState.IDLE)

	var dt: float = maxf(0.0, delta_sec)
	if _ranged_cooldown_timer > 0.0:
		_ranged_cooldown_timer = maxf(0.0, _ranged_cooldown_timer - dt)

	var to_player_xz := Vector3(player_pos.x - _current_position.x, 0.0, player_pos.z - _current_position.z)
	var dist_to_player: float = to_player_xz.length()
	var dist_from_spawn: float = Vector2(
		_current_position.x - _spawn_position.x,
		_current_position.z - _spawn_position.z
	).length()

	var spawn_projectile: bool = false

	match _state:
		AIState.IDLE:
			_step_idle(player_alive, dist_to_player)
		AIState.CHASE:
			_step_chase(dt, player_alive, to_player_xz, dist_to_player, dist_from_spawn)
		AIState.WINDUP:
			_step_windup(dt)
		AIState.ATTACK:
			spawn_projectile = _step_attack(dt, player_alive, to_player_xz, dist_to_player)
		AIState.RECOVER:
			_step_recover(dt, player_alive, to_player_xz, dist_to_player, dist_from_spawn)
		AIState.RETURNING:
			_step_returning(dt, player_alive, dist_to_player)
		AIState.STAGGERED:
			_step_staggered(dt, player_alive, to_player_xz, dist_to_player, dist_from_spawn)

	if dt > 0.0 and _desired_velocity.length_squared() > 0.000001:
		_current_position += _desired_velocity * dt

	return _build_result(prev_state != _state, spawn_projectile)


func _step_idle(player_alive: bool, dist_to_player: float) -> void:
	_desired_velocity = Vector3.ZERO
	if player_alive and dist_to_player <= _config.aggro_radius:
		_enter_state(AIState.CHASE)


func _step_chase(
	dt: float,
	player_alive: bool,
	to_player_xz: Vector3,
	dist_to_player: float,
	dist_from_spawn: float
) -> void:
	if not player_alive or dist_from_spawn > _config.leash_radius:
		_enter_state(AIState.RETURNING)
		_desired_velocity = Vector3.ZERO
		return

	var dir_norm: Vector3 = to_player_xz.normalized() if dist_to_player > 0.001 else get_forward_direction()
	var dot_front: float = get_forward_direction().dot(dir_norm)

	# 1. Coletazo 360° si el jugador rodea por detrás/flancos en corto alcance
	if dist_to_player <= _config.tail_sweep_radius and dot_front < 0.35:
		_start_attack_windup(AttackPattern.TAIL_SWEEP, to_player_xz, true)
		return

	# 2. Ataque frontal melee
	if dist_to_player <= _config.attack_range:
		_start_attack_windup(AttackPattern.FRONT_BITE, to_player_xz, true)
		return

	# 3. Ataque a distancia (Aliento / Proyectil de Fuego)
	if dist_to_player <= _config.ranged_attack_max_dist and _ranged_cooldown_timer <= 0.0 and dist_to_player > (_config.attack_range * 1.4):
		_start_attack_windup(AttackPattern.FIRE_BREATH, to_player_xz, true)
		return

	var move_spd: float = _config.move_speed_mps * (_config.enrage_speed_mult if _is_enraged else 1.0)
	_rotate_toward(dir_norm, dt)
	_desired_velocity = dir_norm * move_spd


func _start_attack_windup(pattern: AttackPattern, to_player_xz: Vector3, reset_combo: bool) -> void:
	_active_pattern = pattern
	if pattern != AttackPattern.TAIL_SWEEP:
		_snap_facing_to(to_player_xz)
	if pattern == AttackPattern.FIRE_BREATH:
		_ranged_cooldown_timer = _config.ranged_cooldown_sec
	if reset_combo:
		_combo_remaining = (_config.enrage_combo_count - 1) if _is_enraged else 0
	_desired_velocity = Vector3.ZERO
	_projectile_emitted_this_attack = false
	_enter_state(AIState.WINDUP)


func _step_windup(dt: float) -> void:
	_desired_velocity = Vector3.ZERO
	_state_timer_sec += dt
	var effective_windup: float = _config.windup_sec * (_config.enrage_windup_mult if _is_enraged else 1.0)
	if _state_timer_sec >= effective_windup:
		_attack_swing_id += 1
		_projectile_emitted_this_attack = false
		_enter_state(AIState.ATTACK)


func _step_attack(
	dt: float,
	player_alive: bool,
	to_player_xz: Vector3,
	dist_to_player: float
) -> bool:
	var spawn_proj: bool = false
	if _active_pattern == AttackPattern.FIRE_BREATH and not _projectile_emitted_this_attack:
		_projectile_emitted_this_attack = true
		spawn_proj = true

	_state_timer_sec += dt
	if _active_pattern == AttackPattern.FRONT_BITE:
		_desired_velocity = get_forward_direction() * _config.attack_lunge_speed_mps
	else:
		_desired_velocity = Vector3.ZERO

	if _state_timer_sec >= _config.attack_duration_sec:
		_desired_velocity = Vector3.ZERO
		if _combo_remaining > 0 and player_alive and dist_to_player <= _config.ranged_attack_max_dist:
			_combo_remaining -= 1
			var next_pattern: AttackPattern = AttackPattern.FRONT_BITE
			if dist_to_player <= _config.tail_sweep_radius and get_forward_direction().dot(to_player_xz.normalized() if dist_to_player > 0.001 else get_forward_direction()) < 0.35:
				next_pattern = AttackPattern.TAIL_SWEEP
			elif dist_to_player > _config.attack_range * 1.4:
				next_pattern = AttackPattern.FIRE_BREATH
			_start_attack_windup(next_pattern, to_player_xz, false)
		else:
			_enter_state(AIState.RECOVER)

	return spawn_proj


func _step_recover(
	dt: float,
	player_alive: bool,
	to_player_xz: Vector3,
	dist_to_player: float,
	dist_from_spawn: float
) -> void:
	_desired_velocity = Vector3.ZERO
	_state_timer_sec += dt
	var effective_cd: float = _config.attack_cooldown_sec * (_config.enrage_cooldown_mult if _is_enraged else 1.0)
	if _state_timer_sec < effective_cd:
		return

	if player_alive and dist_from_spawn <= _config.leash_radius and dist_to_player <= _config.aggro_radius:
		if dist_to_player <= _config.attack_range:
			_start_attack_windup(AttackPattern.FRONT_BITE, to_player_xz, true)
		else:
			_enter_state(AIState.CHASE)
	else:
		_enter_state(AIState.IDLE)


func _step_staggered(
	dt: float,
	player_alive: bool,
	to_player_xz: Vector3,
	dist_to_player: float,
	dist_from_spawn: float
) -> void:
	_desired_velocity = Vector3.ZERO
	_state_timer_sec += dt
	if _state_timer_sec < _stagger_duration_target:
		return

	if player_alive and dist_from_spawn <= _config.leash_radius and dist_to_player <= _config.aggro_radius:
		if dist_to_player <= _config.attack_range:
			_start_attack_windup(AttackPattern.FRONT_BITE, to_player_xz, true)
		else:
			_enter_state(AIState.CHASE)
	else:
		_enter_state(AIState.IDLE)


func _step_returning(dt: float, player_alive: bool, dist_to_player: float) -> void:
	var to_spawn_xz := Vector3(_spawn_position.x - _current_position.x, 0.0, _spawn_position.z - _current_position.z)
	var dist_to_spawn: float = to_spawn_xz.length()
	if dist_to_spawn <= _config.spawn_return_tolerance:
		_current_position.x = _spawn_position.x
		_current_position.z = _spawn_position.z
		_desired_velocity = Vector3.ZERO
		_enter_state(AIState.IDLE)
		return

	if player_alive and dist_to_player <= _config.aggro_radius and dist_to_spawn < (_config.leash_radius * 0.5):
		_enter_state(AIState.CHASE)
		return

	var move_dir: Vector3 = to_spawn_xz.normalized()
	_rotate_toward(move_dir, dt)
	_desired_velocity = move_dir * _config.move_speed_mps


func _enter_state(next_state: AIState) -> void:
	_state = next_state
	_state_timer_sec = 0.0


func _snap_facing_to(dir_xz: Vector3) -> void:
	if dir_xz.length_squared() > 0.0001:
		_facing_rad = atan2(dir_xz.x, dir_xz.z)


func _rotate_toward(dir_xz: Vector3, dt: float) -> void:
	if dir_xz.length_squared() <= 0.0001:
		return
	var target_rad: float = atan2(dir_xz.x, dir_xz.z)
	if dt <= 0.0:
		_facing_rad = target_rad
		return
	var diff: float = wrapf(target_rad - _facing_rad, -PI, PI)
	var max_step: float = _config.turn_speed_rad * dt
	if absf(diff) <= max_step:
		_facing_rad = target_rad
	else:
		_facing_rad = wrapf(_facing_rad + signf(diff) * max_step, -PI, PI)


func _build_result(state_changed: bool, spawn_projectile: bool) -> Dictionary:
	return {
		"state": _state,
		"pattern": _active_pattern,
		"is_enraged": _is_enraged,
		"state_elapsed": _state_timer_sec,
		"state_duration": get_state_duration_sec(),
		"ranged_cd": _ranged_cooldown_timer,
		"state_changed": state_changed,
		"desired_velocity": _desired_velocity,
		"facing_rad": _facing_rad,
		"hitbox_active": is_attack_hitbox_active(),
		"hitbox_center": get_attack_hitbox_center(),
		"hitbox_radius": get_attack_hitbox_radius(),
		"attack_swing_id": _attack_swing_id,
		"attack_damage": get_active_attack_damage(),
		"knockback_speed": get_active_knockback_speed(),
		"spawn_projectile": spawn_projectile,
		"projectile_origin": _current_position + get_forward_direction() * 1.2 + Vector3(0.0, 1.0, 0.0),
		"projectile_dir": get_forward_direction(),
		"projectile_speed": _config.projectile_speed_mps,
		"projectile_damage": _config.ranged_damage,
	}
