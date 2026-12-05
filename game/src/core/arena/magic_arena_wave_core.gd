class_name MagicArenaWaveCore
extends RefCounted
## Director puro de oleadas estilo Roguelike / Vampire Survivors para la Arena Mágica.
## Gestiona el tiempo, bajas, densidad de spawns y mezcla de los 3 arquetipos activos.

enum WaveState {
	PREPARING,
	ACTIVE,
	INTERMISSION,
}

var wave_number: int = 0
var wave_state: WaveState = WaveState.PREPARING
var wave_elapsed_sec: float = 0.0
var wave_duration_sec: float = 20.0
var kills_count: int = 0
var active_enemies_count: int = 0
var max_active_enemies: int = 18
var spawn_interval_sec: float = 0.6

var _spawn_timer_sec: float = 0.0
var _spawn_counter: int = 0


func start_next_wave() -> void:
	wave_number += 1
	wave_state = WaveState.ACTIVE
	wave_elapsed_sec = 0.0
	wave_duration_sec = 25.0 + float(wave_number - 1) * 5.0
	spawn_interval_sec = maxf(0.4, 0.6 - float(wave_number - 1) * 0.05)
	max_active_enemies = mini(35, 18 + (wave_number - 1) * 5)
	_spawn_timer_sec = spawn_interval_sec


func reset_arena() -> void:
	wave_number = 0
	wave_state = WaveState.PREPARING
	wave_elapsed_sec = 0.0
	kills_count = 0
	active_enemies_count = 0
	_spawn_timer_sec = 0.0
	_spawn_counter = 0


func register_enemy_killed() -> void:
	kills_count += 1
	active_enemies_count = maxi(0, active_enemies_count - 1)


func set_active_enemies_count(count: int) -> void:
	active_enemies_count = maxi(0, count)


func step(
	delta: float,
	player_pos: Vector3,
	arena_half_extent: float = 11.5
) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	if wave_state != WaveState.ACTIVE or delta <= 0.0:
		return spawns

	wave_elapsed_sec += delta
	if wave_elapsed_sec >= wave_duration_sec:
		wave_state = WaveState.INTERMISSION
		return spawns

	_spawn_timer_sec += delta
	if _spawn_timer_sec >= spawn_interval_sec and active_enemies_count < max_active_enemies:
		_spawn_timer_sec = 0.0
		var desired_batch: int = clampi(1 + wave_number, 2, 4)
		var batch_size: int = mini(desired_batch, max_active_enemies - active_enemies_count)
		for _i in range(batch_size):
			_spawn_counter += 1
			var archetype: String = _pick_archetype_for_wave(_spawn_counter)
			var angle: float = float(_spawn_counter) * 2.399963 ## Ángulo áureo para distribuir alrededor
			var radius: float = 7.5 + float(_spawn_counter % 3) * 1.4
			var pos := Vector3(
				clampf(player_pos.x + cos(angle) * radius, -arena_half_extent, arena_half_extent),
				0.0,
				clampf(player_pos.z + sin(angle) * radius, -arena_half_extent, arena_half_extent)
			)
			spawns.append({
				"id": "wave_%d_enemy_%d" % [wave_number, _spawn_counter],
				"archetype_id": archetype,
				"position": pos,
			})
			active_enemies_count += 1

	return spawns


func _pick_archetype_for_wave(seq: int) -> String:
	if wave_number <= 1:
		## En oleada 1 ya aparecen los 3 arquetipos: perseguidor, mago y tanque
		var mod1: int = seq % 5
		if mod1 == 3:
			return EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE
		if mod1 == 0:
			return EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON
		return EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE

	var mod_n: int = seq % 4
	if mod_n == 1:
		return EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MAGE
	if mod_n == 3:
		return EnemyBestiaryCatalog.ARCHETYPE_SHIELD_SKELETON
	return EnemyBestiaryCatalog.ARCHETYPE_GOBLIN_MELEE
