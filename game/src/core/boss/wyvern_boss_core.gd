class_name WyvernBossCore
extends RefCounted
## Núcleo puro de dominio (sin SceneTree) para la entidad Wyvern Boss.
## Encapsula su máquina de estados (extensible a IA futura) y delega la resolución
## de HP, defensa, knockback e invulnerabilidad por swing en CombatTargetCore.

enum BossState {
	IDLE,
	DEAD,
}

var _combat_target: CombatTargetCore
var _ai_core: EnemyAICore
var _state: BossState = BossState.IDLE
var _next_direct_swing_id: int = 1
var _death_drops_pending: bool = false
var _death_drops_dispatched: bool = false
var _enrage_hp_ratio: float = 0.50
var _stagger_damage_mult: float = 1.50


func _init(
	target_id: String = "wyvern_boss",
	display_name: String = "JEFE: WYVERN DRAGON",
	max_hp: int = 120,
	defense: int = 2,
	is_immortal: bool = false,
	spawn_position: Vector3 = Vector3.ZERO,
	ai_config: EnemyAIConfig = null
) -> void:
	_combat_target = CombatTargetCore.new(
		target_id,
		display_name,
		max_hp,
		defense,
		is_immortal,
		spawn_position,
		0.0
	)
	_combat_target.set_stationary(true)
	_combat_target.set_knockback_multiplier(0.0)
	_combat_target.set_surface_material("flesh")
	_ai_core = EnemyAICore.new(ai_config, spawn_position, 0.0)


func get_state() -> BossState:
	return _state


func is_alive() -> bool:
	return _state != BossState.DEAD and not _combat_target.is_defeated()


func get_combat_target() -> CombatTargetCore:
	return _combat_target


func get_ai_core() -> EnemyAICore:
	return _ai_core


func get_ai_state() -> EnemyAICore.AIState:
	return _ai_core.get_state()


func is_enraged() -> bool:
	return _ai_core.is_enraged()


func is_staggered() -> bool:
	return _ai_core.get_state() == EnemyAICore.AIState.STAGGERED


func set_enrage_hp_ratio(ratio: float) -> void:
	_enrage_hp_ratio = clampf(ratio, 0.05, 0.95)


func set_stagger_damage_multiplier(mult: float) -> void:
	_stagger_damage_mult = maxf(1.0, mult)


func consume_pending_death_drops() -> bool:
	if _death_drops_pending and not _death_drops_dispatched:
		_death_drops_pending = false
		_death_drops_dispatched = true
		return true
	return false


func reset_boss() -> void:
	_combat_target.force_respawn()
	_ai_core.reset()
	_state = BossState.IDLE
	_death_drops_pending = false
	_death_drops_dispatched = false


func tick_ai(
	delta_sec: float,
	player_pos: Vector3,
	player_alive: bool = true,
	step_combat_target: bool = false
) -> Dictionary:
	var boss_state_changed: bool = tick(delta_sec, step_combat_target)

	if is_alive():
		if float(get_current_hp()) <= float(get_max_hp()) * _enrage_hp_ratio:
			_ai_core.set_enraged(true)
		if _combat_target.consume_heavy_hit():
			_ai_core.trigger_stagger()
	else:
		_combat_target.consume_heavy_hit()

	var ai_result: Dictionary = _ai_core.tick(delta_sec, player_pos, player_alive, is_alive())
	_combat_target.set_current_position(_ai_core.get_current_position())
	_combat_target.set_incoming_damage_multiplier(
		_stagger_damage_mult if _ai_core.get_state() == EnemyAICore.AIState.STAGGERED else 1.0
	)
	ai_result["boss_state_changed"] = boss_state_changed
	ai_result["boss_state"] = _state
	return ai_result


func get_current_hp() -> int:
	return _combat_target.get_current_hp()


func get_max_hp() -> int:
	return _combat_target.get_max_hp()


func apply_damage(amount: int) -> int:
	if not is_alive() or amount <= 0:
		return 0
	var swing_id: int = _next_direct_swing_id
	_next_direct_swing_id += 1
	var dealt: int = _combat_target.apply_hit(swing_id, amount, Vector3.ZERO, 0, 2, 6)
	if _combat_target.is_defeated():
		if _state != BossState.DEAD and not _death_drops_dispatched:
			_death_drops_pending = true
		_state = BossState.DEAD
	return dealt


func tick(delta_sec: float, step_combat_target: bool = false) -> bool:
	if step_combat_target and delta_sec > 0.0:
		_combat_target.step_target(delta_sec)

	var prev_state: BossState = _state
	if _combat_target.is_defeated():
		if _state != BossState.DEAD and not _death_drops_dispatched:
			_death_drops_pending = true
		_state = BossState.DEAD
	elif _state == BossState.DEAD and not _combat_target.is_defeated():
		_state = BossState.IDLE
		_death_drops_pending = false
		_death_drops_dispatched = false

	return _state != prev_state


func evaluate_melee_hit(
	ai_result: Dictionary,
	boss_pos: Vector3,
	player_pos: Vector3,
	player_alive: bool,
	fallback_damage: int = 10
) -> Dictionary:
	if not bool(ai_result.get("hitbox_active", false)) or not player_alive:
		return {"hit": false}

	var hitbox_center: Vector3 = ai_result.get("hitbox_center", boss_pos)
	var hitbox_radius: float = float(ai_result.get("hitbox_radius", 1.5))
	var horiz_dist: float = Vector2(player_pos.x - hitbox_center.x, player_pos.z - hitbox_center.z).length()
	var vert_diff: float = absf(player_pos.y - boss_pos.y)
	if horiz_dist > (hitbox_radius + 0.45) or vert_diff > 2.2:
		return {"hit": false}

	var kb_dir := Vector3(player_pos.x - boss_pos.x, 0.0, player_pos.z - boss_pos.z)
	if kb_dir.length_squared() <= 0.001:
		kb_dir = _ai_core.get_forward_direction()

	return {
		"hit": true,
		"damage": int(ai_result.get("attack_damage", fallback_damage)),
		"knockback_dir": kb_dir.normalized() if kb_dir.length_squared() > 0.0001 else Vector3.BACK,
		"knockback_speed": float(ai_result.get("knockback_speed", 6.0)),
		"swing_id": int(ai_result.get("attack_swing_id", -1)),
		"invuln_sec": 0.8,
	}
