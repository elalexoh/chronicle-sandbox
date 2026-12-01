class_name PerformanceMonitorCore
extends RefCounted

## Módulo desacoplado de telemetría y métricas de rendimiento (FPS, tiempo de cuadro, RAM y VRAM).
## Diseñado como clase pura RefCounted para permitir ejecución y tests en modo headless.

const BYTES_PER_MB: float = 1024.0 * 1024.0

## Toma una muestra de las métricas reales del motor en el momento actual.
func sample_metrics() -> Dictionary:
	var fps: int = int(Engine.get_frames_per_second())
	var frame_time_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var ram_bytes: int = int(OS.get_static_memory_usage())
	var vram_bytes: int = int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))

	return {
		"fps": fps,
		"frame_time_ms": maxf(frame_time_ms, 0.0),
		"ram_mb": bytes_to_mb(ram_bytes),
		"vram_mb": bytes_to_mb(vram_bytes),
		"ram_bytes": ram_bytes,
		"vram_bytes": vram_bytes
	}

## Permite muestrear métricas inyectadas manualmente (útil para pruebas unitarias deterministas).
func sample_with_values(p_fps: int, p_frame_time_ms: float, p_ram_bytes: int, p_vram_bytes: int) -> Dictionary:
	return {
		"fps": maxi(p_fps, 0),
		"frame_time_ms": maxf(p_frame_time_ms, 0.0),
		"ram_mb": bytes_to_mb(p_ram_bytes),
		"vram_mb": bytes_to_mb(p_vram_bytes),
		"ram_bytes": p_ram_bytes,
		"vram_bytes": p_vram_bytes
	}

## Convierte bytes a Megabytes con un decimal de precisión.
func bytes_to_mb(bytes: int) -> float:
	if bytes <= 0:
		return 0.0
	var mb: float = float(bytes) / BYTES_PER_MB
	return roundf(mb * 10.0) / 10.0

## Retorna una cadena formateada para presentar en la interfaz de usuario.
func format_metrics_line(metrics: Dictionary = {}) -> String:
	var data: Dictionary = metrics
	if data.is_empty():
		data = sample_metrics()

	var fps: int = int(data.get("fps", 0))
	var frame_ms: float = float(data.get("frame_time_ms", 0.0))
	var ram_mb: float = float(data.get("ram_mb", 0.0))
	var vram_mb: float = float(data.get("vram_mb", 0.0))

	return "FPS: %d (%.1f ms) | RAM: %.1f MB | VRAM: %.1f MB" % [fps, frame_ms, ram_mb, vram_mb]


## Alias para compatibilidad con vistas y adaptadores de telemetría de escenarios.
func format_telemetry_line(metrics: Dictionary = {}) -> String:
	return format_metrics_line(metrics)
