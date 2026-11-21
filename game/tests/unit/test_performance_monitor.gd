extends GutTestLite

## Pruebas unitarias para PerformanceMonitorCore.
## Valida muestreo seguro en modo headless, conversiones matemáticas de bytes a MB y formateo de texto.

func test_sample_metrics_headless_safe() -> void:
	var monitor := PerformanceMonitorCore.new()
	var sample := monitor.sample_metrics()

	assert_true(sample.has("fps"), "Debe contener campo 'fps'")
	assert_true(sample.has("frame_time_ms"), "Debe contener campo 'frame_time_ms'")
	assert_true(sample.has("ram_mb"), "Debe contener campo 'ram_mb'")
	assert_true(sample.has("vram_mb"), "Debe contener campo 'vram_mb'")

	assert_true(int(sample["fps"]) >= 0, "FPS debe ser no negativo")
	assert_true(float(sample["frame_time_ms"]) >= 0.0, "Frame time debe ser no negativo")
	assert_true(float(sample["ram_mb"]) >= 0.0, "RAM debe ser no negativa")
	assert_true(float(sample["vram_mb"]) >= 0.0, "VRAM debe ser no negativa")


func test_bytes_to_mb_conversion() -> void:
	var monitor := PerformanceMonitorCore.new()

	assert_eq(monitor.bytes_to_mb(0), 0.0, "0 bytes debe ser 0.0 MB")
	assert_eq(monitor.bytes_to_mb(-1024), 0.0, "Bytes negativos deben retornar 0.0 MB")

	# 1024 * 1024 = 1 MB exacto
	assert_eq(monitor.bytes_to_mb(1048576), 1.0, "1048576 bytes debe ser 1.0 MB")

	# 150 * 1024 * 1024 = 150 MB exactos
	assert_eq(monitor.bytes_to_mb(157286400), 150.0, "157286400 bytes debe ser 150.0 MB")


func test_format_metrics_line() -> void:
	var monitor := PerformanceMonitorCore.new()
	var mock_sample := monitor.sample_with_values(60, 16.66, 157286400, 83886080) # 150 MB y 80 MB

	var formatted := monitor.format_metrics_line(mock_sample)
	assert_true(formatted.contains("FPS: 60"), "Debe incluir 'FPS: 60'")
	assert_true(formatted.contains("16.7 ms") or formatted.contains("16.6 ms"), "Debe incluir tiempo en ms")
	assert_true(formatted.contains("RAM: 150.0 MB"), "Debe incluir 'RAM: 150.0 MB'")
	assert_true(formatted.contains("VRAM: 80.0 MB"), "Debe incluir 'VRAM: 80.0 MB'")
