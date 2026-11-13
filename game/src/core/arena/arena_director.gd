class_name ArenaDirector
extends RefCounted
## Orquestador puro de dominio que construye el nivel a través de ArenaBuilderPort
## y formatea el estado de depuración del HUD sin acoplarse a nodos de Godot.

var _config: ArenaLayoutConfig
var _builder: ArenaBuilderPort
var _clock: ClockPort
var _is_built: bool = false
var _boot_msec: int = 0
var _effective_spawn_position: Vector3 = Vector3.ZERO


func _init(config: ArenaLayoutConfig, builder: ArenaBuilderPort, clock: ClockPort) -> void:
	_config = config
	_builder = builder
	_clock = clock


func build_arena() -> bool:
	if _config == null or _builder == null or _clock == null:
		return false

	_boot_msec = _clock.now_msec()
	_builder.clear_arena()

	_build_geometry()

	_effective_spawn_position = _config.spawn_position
	if not _config.is_within_bounds(_effective_spawn_position, _config.spawn_capsule_radius):
		_effective_spawn_position = _config.clamp_to_bounds(_effective_spawn_position, _config.spawn_capsule_radius)

	_builder.build_spawn_placeholder(
		_effective_spawn_position,
		_config.spawn_capsule_height,
		_config.spawn_capsule_radius
	)

	_builder.configure_camera(
		_config.camera_position,
		_config.camera_target,
		_config.camera_fov
	)

	_is_built = true
	refresh_debug_hud(60)
	return true


func rebuild_level() -> bool:
	if _config == null or _builder == null or not _is_built:
		return false

	_builder.clear_level()
	_build_geometry()

	_effective_spawn_position = _config.spawn_position
	if not _config.is_within_bounds(_effective_spawn_position, _config.spawn_capsule_radius):
		_effective_spawn_position = _config.clamp_to_bounds(_effective_spawn_position, _config.spawn_capsule_radius)

	refresh_debug_hud(60)
	return true


func is_built() -> bool:
	return _is_built


func get_effective_spawn_position() -> Vector3:
	return _effective_spawn_position


func refresh_debug_hud(fps: int) -> String:
	if not _is_built or _config == null or _builder == null or _clock == null:
		return ""

	var elapsed_msec: int = maxi(0, _clock.now_msec() - _boot_msec)
	var elapsed_sec: float = float(elapsed_msec) / 1000.0
	var block_count: int = _config.get_elevation_blocks().size()
	var bounds: Rect2 = _config.get_bounds_rect()
	var hud_text := (
		"[%s] | Suelo: %dx%dm | Escalones: %d | Spawn: (%.1f, %.1f, %.1f) | FPS: %d | Tiempo: %.1fs"
		% [
			_config.arena_name,
			int(bounds.size.x),
			int(bounds.size.y),
			block_count,
			_effective_spawn_position.x,
			_effective_spawn_position.y,
			_effective_spawn_position.z,
			fps,
			elapsed_sec
		]
	)
	_builder.update_debug_hud(hud_text)
	return hud_text


func _build_geometry() -> void:
	var floors: Array[StageBox] = _config.get_floors()
	if not floors.is_empty():
		for f in floors:
			_builder.build_floor(f.id, f.size, f.center)
	else:
		_builder.build_floor("floor_main", _config.floor_size, _config.floor_position)

	for blk in _config.get_elevation_blocks():
		var block_id: String = str(blk.get("id", "block"))
		var block_size: Vector3 = blk.get("size", Vector3.ONE)
		var block_pos: Vector3 = blk.get("position", Vector3.ZERO)
		_builder.build_elevation_block(block_id, block_size, block_pos)

	for w in _config.get_wall_colliders():
		var wid: String = str(w.get("id", "wall"))
		var wpos: Vector3 = w.get("position", Vector3.ZERO)
		var wsz: Vector3 = w.get("size", Vector3.ONE)
		var is_gate: bool = (wid == "stage_north_gate_blocker")
		_builder.build_wall(wid, wsz, wpos, is_gate)
