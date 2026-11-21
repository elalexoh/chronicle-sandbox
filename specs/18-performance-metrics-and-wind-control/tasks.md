# Tareas: Módulo de Monitoreo de Rendimiento y Control de Viento

- **Spec**: `specs/18-performance-metrics-and-wind-control/spec.md`
- **Plan**: `specs/18-performance-metrics-and-wind-control/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Creación de Módulos Core y Pruebas Unitarias
- [x] **T01**: Crear `game/src/core/metrics/performance_monitor_core.gd` con muestreo y formateo de FPS, tiempo por cuadro (ms), RAM estática (MB) y VRAM (MB).
- [x] **T02**: Crear `game/src/core/environment/wind_controller_core.gd` con los 5 niveles de intensidad de viento (Calma 0.0, Brisa 0.15, Normal 0.40, Fuerte 0.80, Vendaval 1.50) y almacenamiento del vector `wind_direction`.
- [x] **T03**: Crear las pruebas unitarias en `game/tests/unit/test_performance_monitor.gd` y `game/tests/unit/test_wind_controller.gd` validando cálculo, formato, progresión cíclica y acotamiento de límites.

## Fase 2: Integración en los HUDs y Escenas
- [x] **T04**: Integrar en `game/levels/forest/forest_level.gd` el control de viento con la tecla `[V]`, la actualización global de `wind_strength` en `RenderingServer` y la visualización de métricas de rendimiento en el HUD (`[TAB]`).
- [x] **T05**: Integrar en `game/src/scenes/main.gd` (Mazmorra Tutorial) el `PerformanceMonitorCore` para desplegar la telemetría de FPS, Frame Time, RAM y VRAM en su HUD.

## Fase 3: Verificación y Cierre
- [x] **T06**: Ejecutar la suite completa mediante `.\test.cmd` y confirmar que el 100% de los tests (110+) pasen en verde sin regresiones.
- [x] **T07**: Actualizar `docs/contexto_proyecto.md` registrando la nueva especificación en el historial completado y marcar la especificación como `Completado`.
