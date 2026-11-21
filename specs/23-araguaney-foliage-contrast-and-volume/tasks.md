# Lista de Tareas: Calibración de Contraste, Saturación y Volumen del Follaje del Araguaney

- **ID**: `23-araguaney-foliage-contrast-and-volume`
- **Fase**: Desglose de Tareas (Fase 3 SDD)

- [x] **T01**: Actualizar `ForestColorimetryCore` (`game/src/core/forest/forest_colorimetry_core.gd`) con la paleta de oro botánico y sombras cálidas para `araguaney_leaves_color`.
- [x] **T02**: Actualizar `leaves_araguaney_mat.tres`, `leaf_araguaney_particle.tres` y `forest_level.tscn` con el nuevo tono base de oro y `light_steps = 4.0`.
- [x] **T03**: Actualizar `game/tests/unit/test_forest_colorimetry.gd` y `game/tests/unit/test_forest_level.gd` para reflejar la nueva escala cromática del Araguaney.
- [x] **T04**: Ejecutar `.\test.cmd` para verificar que el 100% de las pruebas pasen en verde.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md` registrando la especificación 23 y cerrando la tarea.
