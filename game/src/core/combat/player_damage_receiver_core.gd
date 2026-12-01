class_name PlayerDamageReceiverCore
extends RefCounted
## Núcleo puro de recepción de daño, i-frames, hitstun, knockback y caída a 0 HP del jugador.

const KNOCKBACK_DECEL_MPS2: float = 12.0
const HIGH_KNOCKBACK_THRESHOLD: float = 8.0
const HIGH_KNOCKBACK_UP_SPEED: float = 3.2

var invuln_timer_sec: float = 0.0
var stun_timer_sec: float = 0.0
var last_enemy_swing_id: int = -1
var knockback_velocity: Vector3 = Vector3.ZERO
var pending_knockback_up: float = 0.0
var has_active_party: bool = false


func is_invulnerable() -> bool:
	return invuln_timer_sec > 0.0


func is_stunned() -> bool:
	return stun_timer_sec > 0.0


func receive_hit(
	stats: ClavatStatsCore,
	raw_damage: int,
	knockback_dir: Vector3,
	knockback_speed: float,
	swing_id: int = -1,
	invuln_sec: float = 0.8,
	stun_sec: float = 0.22
) -> Dictionary:
	if stats == null or raw_damage <= 0 or is_invulnerable():
		return {"applied": false, "dealt": 0, "defeated": false}
	if swing_id >= 0 and swing_id == last_enemy_swing_id:
		return {"applied": false, "dealt": 0, "defeated": false}
	if not stats.is_alive():
		return {"applied": false, "dealt": 0, "defeated": false}

	var dealt: int = stats.take_damage(raw_damage, true)
	invuln_timer_sec = maxf(0.0, invuln_sec)
	stun_timer_sec = maxf(stun_timer_sec, maxf(0.0, stun_sec))
	if swing_id >= 0:
		last_enemy_swing_id = swing_id

	var dir_xz := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	var kb_dir: Vector3 = dir_xz.normalized() if dir_xz.length_squared() > 0.001 else Vector3.BACK
	knockback_velocity = kb_dir * maxf(0.0, knockback_speed)
	if knockback_speed >= HIGH_KNOCKBACK_THRESHOLD:
		pending_knockback_up = HIGH_KNOCKBACK_UP_SPEED

	var defeated: bool = not stats.is_alive()
	var auto_revived: bool = false
	if defeated:
		knockback_velocity = Vector3.ZERO
		if not has_active_party:
			stats.reset_full_hp()
			auto_revived = true

	return {
		"applied": true,
		"dealt": dealt,
		"defeated": defeated,
		"auto_revived": auto_revived,
		"current_hp": stats.get_current_hp(),
		"max_hp": stats.get_max_hp(),
	}


func step(delta: float) -> Dictionary:
	var dt: float = maxf(0.0, delta)
	if invuln_timer_sec > 0.0:
		invuln_timer_sec = maxf(0.0, invuln_timer_sec - dt)

	var stunned_now: bool = false
	if stun_timer_sec > 0.0:
		stun_timer_sec = maxf(0.0, stun_timer_sec - dt)
		stunned_now = true

	var kb_step: Vector3 = Vector3.ZERO
	if knockback_velocity.length_squared() > 0.001:
		kb_step = knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, KNOCKBACK_DECEL_MPS2 * dt)

	var up_impulse: float = 0.0
	if pending_knockback_up > 0.0:
		up_impulse = pending_knockback_up
		pending_knockback_up = 0.0

	return {
		"stunned": stunned_now,
		"knockback_velocity": kb_step,
		"up_impulse": up_impulse,
	}
