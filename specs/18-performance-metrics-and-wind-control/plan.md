# Plan Técnico: Módulo de Monitoreo de Rendimiento y Control de Viento

- **Spec Asociada**: `specs/18-performance-metrics-and-wind-control/spec.md`
- **Fecha**: 2026-11-12

---

## 1. Arquitectura y Diseño de Solución

1. **Capa Core de Métricas (`PerformanceMonitorCore`)**:
   - `game/src/core/metrics/performance_monitor_core.gd`: Clase `RefCounted` pura encargada del muestreo, cálculo y formateo de métricas del motor (`Engine`, `OS`, `Performance`).
   - Soporta inyección opcional de proveedores o fakes para pruebas unitarias deterministas y desacopladas en modo headless.
   - Provee conversión segura de bytes a Megabytes con redondeo a 1 decimal.

2. **Capa Core de Viento (`WindControllerCore`)**:
   - `game/src/core/environment/wind_controller_core.gd`: Clase `RefCounted` pura que encapsula los niveles discretos de viento (*Calma*, *Brisa Suave*, *Normal*, *Viento Fuerte*, *Vendaval*), el índice actual y el vector de dirección `wind_direction`.
   - Provee funciones para ciclar la intensidad (`cycle_strength()`), acotar valores extremos y almacenar la dirección del viento para la futura fase de rotación.

3. **Adaptador en el Nivel Bosque (`game/levels/forest/forest_level.gd`)**:
   - Conecta la tecla `[V]` a `WindControllerCore.cycle_strength()`.
   - Aplica el nuevo valor a la GPU mediante `RenderingServer.global_shader_parameter_set("wind_strength", strength)`.
   - Instancia `PerformanceMonitorCore` y refresca el HUD desplegable (`[TAB]`) periódicamente.

4. **Adaptador en la Mazmorra Tutorial (`game/src/scenes/main.gd`)**:
   - Instancia `PerformanceMonitorCore` y actualiza las métricas en su HUD en tiempo real cuando está visible.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/metrics/performance_monitor_core.gd` | **Crear** | Clase pura `RefCounted` para muestreo y formateo de FPS, frame time, RAM y VRAM. |
| `game/src/core/environment/wind_controller_core.gd` | **Crear** | Clase pura `RefCounted` para niveles de viento e interfaz de dirección. |
| `game/tests/unit/test_performance_monitor.gd` | **Crear** | Pruebas unitarias de cálculo, formateo y manejo de valores cero/límite de métricas. |
| `game/tests/unit/test_wind_controller.gd` | **Crear** | Pruebas unitarias de progresión cíclica de niveles, clamping y dirección de viento. |
| `game/levels/forest/forest_level.gd` | **Modificar** | Atajo `[V]`, aplicación de parámetro global `wind_strength` en `RenderingServer` e integración de métricas en HUD. |
| `game/src/scenes/main.gd` | **Modificar** | Integración del `PerformanceMonitorCore` en el HUD de la Mazmorra Tutorial. |

---

## 3. Contratos e Interfaces

### Estructura de Niveles de Viento (`WindLevel`)
```gdscript
{
    "id": "normal",
    "name": "Normal (0.40)",
    "strength": 0.40
}
```

### Métodos de `WindControllerCore`
- `get_level_count() -> int`
- `get_current_level_index() -> int`
- `get_current_level() -> Dictionary`
- `get_current_strength() -> float`
- `set_level_index(idx: int) -> void`
- `cycle_strength() -> Dictionary`
- `set_wind_direction(dir: Vector3) -> void`
- `get_wind_direction() -> Vector3`

### Métodos de `PerformanceMonitorCore`
- `sample_metrics() -> Dictionary` # { "fps": int, "frame_time_ms": float, "ram_mb": float, "vram_mb": float }
- `format_metrics_line() -> String` # "FPS: 60 (16.6 ms) | RAM: 142.5 MB | VRAM: 85.1 MB"

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **`test_performance_monitor.gd`**:
  - Verifica muestreo sin excepciones en entorno headless.
  - Verifica el formateo correcto de strings (etiquetas `FPS:`, `RAM:`, `VRAM:`, `MB`, `ms`).
  - Prueba conversiones matemáticas con valores conocidos.
- **`test_wind_controller.gd`**:
  - Verifica que inicie en el nivel por defecto (Normal, 0.40).
  - Verifica la secuencia circular exacta de `cycle_strength()` a través de los 5 niveles.
  - Verifica clamping seguro ante índices inválidos.
  - Verifica almacenamiento y normalización de `wind_direction`.

---

## 5. Rendimiento y Optimización
- El muestreo de métricas y actualización de texto en el HUD se realiza con un acumulador de tiempo (ej. cada 0.15s - 0.25s) para evitar generar miles de asignaciones de strings por segundo innecesarias en el bucle a 60 Hz.
