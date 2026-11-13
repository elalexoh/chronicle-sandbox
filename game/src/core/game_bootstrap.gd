class_name GameBootstrap
extends RefCounted
## Clase pura de dominio (Core) encargada del estado de arranque y ciclo de sesión.
## No depende de SceneTree ni de nodos de Godot, cumpliendo RN-01 y RN-02.

var _clock: ClockPort
var _is_initialized: bool = false
var _boot_timestamp_msec: int = 0
var _tick_count: int = 0


func _init(clock: ClockPort) -> void:
	_clock = clock


func initialize() -> bool:
	if _clock == null:
		return false
	if _is_initialized:
		return true
	_boot_timestamp_msec = _clock.now_msec()
	_tick_count = 0
	_is_initialized = true
	return true


func step() -> int:
	if not _is_initialized or _clock == null:
		return -1
	_tick_count += 1
	return _tick_count


func is_initialized() -> bool:
	return _is_initialized


func get_boot_timestamp_msec() -> int:
	return _boot_timestamp_msec


func get_uptime_msec() -> int:
	if not _is_initialized or _clock == null:
		return 0
	var current_msec: int = _clock.now_msec()
	if current_msec < _boot_timestamp_msec:
		return 0
	return current_msec - _boot_timestamp_msec


func get_tick_count() -> int:
	return _tick_count
