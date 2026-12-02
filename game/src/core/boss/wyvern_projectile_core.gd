class_name WyvernProjectileCore
extends RefCounted
## Simulación pura del proyectil de fuego del Wyvern (movimiento XZ, vida útil e impacto).

var position: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.BACK
var speed_mps: float = 9.5
var damage: int = 10
var swing_id: int = -1
var knockback_speed: float = 5.5
var lifetime_sec: float = 2.4
var hit_radius: float = 0.85
var max_vertical_diff: float = 1.8
var invuln_sec: float = 0.8
var elapsed_sec: float = 0.0
var expired: bool = false


func setup(
	origin_pos: Vector3,
	dir_xz: Vector3,
	p_speed_mps: float = 9.5,
	p_damage: int = 10,
	p_swing_id: int = -1,
	p_knockback_speed: float = 5.5
) -> void:
	position = origin_pos
	var flat := Vector3(dir_xz.x, 0.0, dir_xz.z)
	direction = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.BACK
	speed_mps = maxf(0.5, p_speed_mps)
	damage = maxi(1, p_damage)
	swing_id = p_swing_id
	knockback_speed = maxf(0.0, p_knockback_speed)
	elapsed_sec = 0.0
	expired = false


func step(delta: float, has_target: bool = false, target_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if expired:
		return {"expired": true, "hit": false, "position": position}

	var dt: float = maxf(0.0, delta)
	elapsed_sec += dt
	if elapsed_sec >= lifetime_sec:
		expired = true
		return {"expired": true, "hit": false, "position": position}

	position += direction * (speed_mps * dt)
	var hit: bool = false
	if has_target:
		var horiz_dist: float = Vector2(target_pos.x - position.x, target_pos.z - position.z).length()
		if horiz_dist <= hit_radius and absf(target_pos.y - position.y) <= max_vertical_diff:
			hit = true
			expired = true

	return {
		"expired": expired,
		"hit": hit,
		"position": position,
		"damage": damage,
		"direction": direction,
		"knockback_speed": knockback_speed,
		"swing_id": swing_id,
		"invuln_sec": invuln_sec,
	}
