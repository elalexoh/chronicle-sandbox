# Especificación: Módulo de Monitoreo de Rendimiento (FPS/RAM/VRAM) y Control de Viento

- **ID**: `18-performance-metrics-and-wind-control`
- **Estado**: Completado
- **Fecha**: 2026-11-12

## 1. Objetivo y Resumen
El objetivo de esta especificación es integrar dos capacidades esenciales de telemetría y control ambiental en el proyecto:
1. **Módulo de Monitoreo de Rendimiento**: Un componente desacoplado capaz de medir y reportar en tiempo real los FPS, el tiempo por cuadro en milisegundos (`ms`), el consumo de memoria RAM del proceso (`MB`) y el consumo de memoria de video VRAM (`MB`). Este módulo se incorporará en el HUD desplegable (`[TAB]`) tanto en la **Mazmorra Tutorial (`main.tscn`)** como en el **Nivel Bosque (`forest_level.tscn`)**.
2. **Control de Viento en Vivo**: Un sistema para regular la intensidad del viento en el Nivel Bosque mediante la tecla `[V]`, afectando en tiempo real a la hierba, flores y copas de árboles vía parámetros globales de shader (`global uniform float wind_strength`), dejando sentadas las bases desacopladas para controlar la dirección del viento en iteraciones futuras.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Módulo Core de Métricas de Rendimiento)**:
  - Debe residir en una clase pura `RefCounted` en `game/src/core/metrics/performance_monitor_core.gd`, sin acoplamiento a nodos UI.
  - Métricas a medir:
    - **FPS**: Tasa de cuadros por segundo obtenida vía `Engine.get_frames_per_second()`.
    - **Frame Time**: Tiempo por cuadro en milisegundos (`ms`), obtenido de `Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0`.
    - **RAM Estática**: Consumo de memoria principal en Megabytes (`MB`), calculado a partir de `OS.get_static_memory_usage() / (1024.0 * 1024.0)` o monitor equivalente.
    - **VRAM (Memoria de Video)**: Consumo de recursos gráficos (texturas y buffers) en Megabytes (`MB`), obtenido vía `Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)`.
  - Debe proveer el método `get_metrics_summary() -> Dictionary` y `format_metrics_line() -> String` con formato compacto:
    `FPS: 60 (16.6 ms) | RAM: 142.5 MB | VRAM: 85.1 MB`.

- **RN-02 (Módulo Core de Control de Viento)**:
  - Debe residir en una clase pura `RefCounted` en `game/src/core/environment/wind_controller_core.gd`.
  - Define niveles de intensidad discretos:
    - Nivel 0: **Calma** (`strength = 0.0`)
    - Nivel 1: **Brisa Suave** (`strength = 0.15`)
    - Nivel 2: **Normal (Default)** (`strength = 0.40`)
    - Nivel 3: **Viento Fuerte** (`strength = 0.80`)
    - Nivel 4: **Vendaval** (`strength = 1.50`)
  - Almacena el vector de dirección `wind_direction: Vector3` (por defecto `Vector3(0, 0, 1)`), con getters y setters preparados para la posterior funcionalidad de rotación de viento.
  - Provee `cycle_strength() -> Dictionary` para avanzar circularmente entre los niveles (0 -> 1 -> 2 -> 3 -> 4 -> 0).

- **RN-03 (Aplicación Visual del Viento en el Bosque)**:
  - En `game/levels/forest/forest_level.gd`, al presionar la tecla `[V]`, se invoca `cycle_strength()` y se actualiza inmediatamente el parámetro global en la GPU mediante:
    `RenderingServer.global_shader_parameter_set("wind_strength", new_strength)`
  - Esto actualiza instantáneamente todas las briznas de hierba multimesh, flores y hojas de árboles que leen `global uniform float wind_strength`.

- **RN-04 (Integración del Monitoreo en el HUD de Ambos Mapas)**:
  - **Nivel Bosque (`forest_level.gd`)**: El panel HUD (`[TAB]`) muestra las métricas de rendimiento (FPS, ms, RAM, VRAM), el estado del viento actual y la colorimetría activa.
  - **Mazmorra Tutorial (`main.gd`)**: El panel HUD (`[TAB]`) muestra las métricas de rendimiento (FPS, ms, RAM, VRAM) y la escala de resolución activa.
  - Ambos HUDs actualizan estas métricas de forma ligera y eficiente sin generar recolección de basura innecesaria.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Captura y Formateo de Métricas de Rendimiento
- **Dado** una instancia de `PerformanceMonitorCore`,
- **Cuando** se solicita `sample_metrics()`,
- **Entonces** retorna valores numéricos válidos y no negativos para FPS, Frame Time, RAM y VRAM,
- **Y** `format_metrics_line()` genera una cadena conteniendo etiquetas `FPS:`, `RAM:` y `VRAM:` con formato de unidades en `MB` y `ms`.

### Escenario 2: Ciclo de Intensidad de Viento en Core
- **Dado** que `WindControllerCore` inicia en su estado por defecto (Normal, 0.40),
- **Cuando** se llama a `cycle_strength()`,
- **Entonces** pasa a Viento Fuerte (`0.80`),
- **Y** sucesivas llamadas avanzan a Vendaval (`1.50`), Calma (`0.0`), Brisa Suave (`0.15`) y retornan a Normal (`0.40`).

### Escenario 3: Modulación en Vivo en el Bosque mediante Tecla [V]
- **Dado** que el jugador está en `forest_level.tscn`,
- **Cuando** presiona la tecla `[V]`,
- **Entonces** el valor del global shader parameter `wind_strength` en `RenderingServer` cambia al siguiente nivel,
- **Y** el texto del HUD refleja el nuevo nivel de viento.

### Escenario 4: Monitoreo en la Mazmorra Tutorial
- **Dado** que el jugador se encuentra en la Mazmorra Tutorial (`main.tscn`),
- **Cuando** el HUD de depuración está activo (`[TAB]`),
- **Entonces** se muestran los FPS, tiempo de cuadro, RAM y VRAM en tiempo real.

---

## 4. Casos Borde y Manejo de Errores
- **Modo Headless / Servidor**: En entornos de prueba headless donde no existe GPU real o ventana gráfica, `Performance.get_monitor` o `OS.get_static_memory_usage()` pueden devolver 0.0. Los métodos de formateo deben manejar estos valores sin lanzar divisiones por cero ni errores de tipado.
- **Valores extremos de Viento**: Si se asigna una fuerza de viento negativa o arbitrariamente alta por script, el Core debe acotar (*clamp*) entre 0.0 y 3.0 para evitar artefactos visuales extremos en los vértices de los shaders.

---

## 5. Fuera de Alcance (Out of Scope)
- Control en vivo de rotación del vector de viento por teclado (se dejan las bases en el Core, pero los controles de interfaz se abordarán en la siguiente iteración).
- Gráficos históricos de rendimiento (gráfica de líneas / profiler detallado).
