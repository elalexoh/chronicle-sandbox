class_name GodotMetricsProviderAdapter
extends MetricsProviderPort
## Adaptador de métricas que consulta los singletons de Godot Engine en runtime.


func get_fps() -> int:
	return int(Engine.get_frames_per_second())


func get_frame_time_ms() -> float:
	return Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0


func get_ram_bytes() -> int:
	return int(OS.get_static_memory_usage())


func get_vram_bytes() -> int:
	return int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
