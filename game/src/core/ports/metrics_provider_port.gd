class_name MetricsProviderPort
extends RefCounted
## Puerto abstracto para lectura de métricas de rendimiento del motor.


func get_fps() -> int:
	return 0


func get_frame_time_ms() -> float:
	return 0.0


func get_ram_bytes() -> int:
	return 0


func get_vram_bytes() -> int:
	return 0
