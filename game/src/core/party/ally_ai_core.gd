class_name AllyAICore
extends RefCounted
## Máquina de estados pura a 60 Hz para el compañero controlado por IA (Durazno o El Cruzado).
## Modos: FOLLOW (formación), ENGAGE (acercamiento a enemigo), ATTACK (golpe melee) y KO.

enum State {
	FOLLOW,
	ENGAGE,
	ATTACK,
	KO,
}

var follow_stop_distance: float = 2.0
var follow_resume_distance: float = 2.8
var teleport_distance: float = 10.0
var aggro_radius: float = 5.5
var max_leash_from_leader: float = 7.0
var attack_range: float = 1.45
var attack_cooldown_sec: float = 0.75

var _state: State = State.FOLLOW
var _attack_cooldown_timer: float = 0.0


func get_state() -> State:
	return _state


func reset() -> void:
	_state = State.FOLLOW
	_attack_cooldown_timer = 0.0


func step(
	delta: float,
	is_alive: bool,
	ally_pos: Vector3,
	leader_pos: Vector3,
	enemy_positions: Array[Vector3]
) -> Dictionary:
	if not is_alive:
		_state = State.KO
		return {
			"state": _state,
			"move_dir_xz": Vector2.ZERO,
			"trigger_attack": false,
			"teleport_to": Vector3.ZERO,
			"should_teleport": false,
		}

	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	var dist_to_leader: float = Vector2(leader_pos.x - ally_pos.x, leader_pos.z - ally_pos.z).length()
	if dist_to_leader > teleport_distance:
		_state = State.FOLLOW
		return {
			"state": _state,
			"move_dir_xz": Vector2.ZERO,
			"trigger_attack": false,
			"teleport_to": leader_pos + Vector3(-1.5, 0.0, 1.2),
			"should_teleport": true,
		}

	## Buscar enemigo más cercano dentro de aggro_radius si el líder está cerca
	var nearest_enemy: Vector3 = Vector3.ZERO
	var nearest_dist: float = aggro_radius
	var has_enemy: bool = false
	if dist_to_leader <= max_leash_from_leader:
		for epos in enemy_positions:
			var d: float = Vector2(epos.x - ally_pos.x, epos.z - ally_pos.z).length()
			if d <= nearest_dist:
				nearest_dist = d
				nearest_enemy = epos
				has_enemy = true

	if has_enemy:
		var to_enemy := Vector2(nearest_enemy.x - ally_pos.x, nearest_enemy.z - ally_pos.z)
		if nearest_dist <= attack_range:
			_state = State.ATTACK
			var do_attack: bool = _attack_cooldown_timer <= 0.0
			if do_attack:
				_attack_cooldown_timer = attack_cooldown_sec
			return {
				"state": _state,
				"move_dir_xz": to_enemy.normalized() if to_enemy.length_squared() > 0.0001 else Vector2.ZERO,
				"trigger_attack": do_attack,
				"teleport_to": Vector3.ZERO,
				"should_teleport": false,
			}
		_state = State.ENGAGE
		return {
			"state": _state,
			"move_dir_xz": to_enemy.normalized() if to_enemy.length_squared() > 0.0001 else Vector2.ZERO,
			"trigger_attack": false,
			"teleport_to": Vector3.ZERO,
			"should_teleport": false,
		}

	## Sin enemigos: seguir al líder
	_state = State.FOLLOW
	var to_leader := Vector2(leader_pos.x - ally_pos.x, leader_pos.z - ally_pos.z)
	var move_vec: Vector2 = Vector2.ZERO
	if dist_to_leader > follow_resume_distance or (dist_to_leader > follow_stop_distance and to_leader.length_squared() > 0.0001):
		if dist_to_leader > follow_stop_distance:
			move_vec = to_leader.normalized()

	return {
		"state": _state,
		"move_dir_xz": move_vec,
		"trigger_attack": false,
		"teleport_to": Vector3.ZERO,
		"should_teleport": false,
	}
