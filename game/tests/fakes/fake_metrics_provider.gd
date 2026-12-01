class_name FakeMetricsProvider
extends MetricsProviderPort
## Double de prueba determinista para MetricsProviderPort.

var fps: int = 60
var frame_time_ms: float = 16.6
var ram_bytes: int = 104857600
var vram_bytes: int = 52428800


func get_fps() -> int:
	return fps


func get_frame_time_ms() -> float:
	return frame_time_ms


func get_ram_bytes() -> int:
	return ram_bytes


func get_vram_bytes() -> int:
	return vram_bytes
