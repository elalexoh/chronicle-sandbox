# Tareas: Presets de Colorimetría e Iluminación Cinemática para el Bosque

- **Spec**: `specs/17-forest-colorimetry-presets/spec.md`
- **Plan**: `specs/17-forest-colorimetry-presets/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Creación del Core y Pruebas Unitarias
- [x] **T01**: Crear `game/src/core/forest/forest_colorimetry_core.gd` como clase pura `RefCounted` con las tablas de los 4 presets de Painted Valley (Noon, Afternoon, Golden Hour, Sunset), parámetros de sol, ambiente, cielo, niebla y tintado de vegetación, y la función de interpolación determinista `blend_presets(elevation: float)`.
- [x] **T02**: Crear `game/tests/unit/test_forest_colorimetry.gd` cubriendo validación de presets, clamping de índices, e interpolación determinista de elevación solar sin dependencias de motor.

## Fase 2: Integración en la Escena del Bosque
- [x] **T03**: Configurar `WorldEnvironment` en `game/levels/forest/forest_level.tscn` con cielo procedural y niebla atmosférica listos para recibir actualizaciones dinámicas de color en tiempo de ejecución.
- [x] **T04**: Modificar `game/levels/forest/forest_level.gd` para instanciar `ForestColorimetryCore`, implementar el método `apply_preset(index: int)`, conectar los atajos de teclado (`7`, `8`, `9`, `0`, `G`), modular los shaders de vegetación (`ground_color`, `leaves_color`, `grass_color`) y reflejar el preset activo en el HUD (`[TAB]`).

## Fase 3: Verificación, Auditoría y Documentación
- [x] **T05**: Ejecutar la suite de pruebas automatizadas mediante `.\test.cmd` y confirmar que el 100% de los tests (104+) pasen en verde sin regresiones.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md` registrando la nueva especificación en el historial completado y marcar la especificación como `Completado`.
