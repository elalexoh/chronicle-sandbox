# Lista de Tareas: Especies de Árboles con Colorimetría Propia y Preset Araguaney

- **ID**: `22-forest-species-colorimetry-araguaney`
- **Fase**: Desglose de Tareas (Fase 3 SDD)

- [x] **T01**: Extender `ForestColorimetryCore` con los colores de Araguaney (`araguaney_leaves_color`) en todos los presets y en `blend_preset()`.
- [x] **T02**: Crear las pruebas unitarias en `game/tests/unit/test_forest_colorimetry.gd` para validar `araguaney_leaves_color` y su interpolación.
- [x] **T03**: Crear los recursos de material `leaves_araguaney_mat.tres` y `leaf_araguaney_particle.tres` en `game/assets/materials/forest/`.
- [x] **T04**: Actualizar `ForestLevel` (`game/levels/forest/forest_level.gd`) para cargar y modular `_leaves_araguaney_mat` y `_leaf_araguaney_particle_mat` en `apply_preset()`.
- [x] **T05**: Actualizar la escena `game/levels/forest/forest_level.tscn` asignando `leaves_araguaney_mat.tres` a `tree3` y `tree7`, y unificando `tree5` y `tree6` con `leaves_mat.tres`.
- [x] **T06**: Actualizar `game/tests/unit/test_forest_level.gd` para validar la respuesta coordinada de ambas especies a los presets lumínicos.
- [x] **T07**: Ejecutar `.\test.cmd` para verificar que toda la suite de pruebas pase al 100% en verde.
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` registrando la nueva especificación y cerrando la tarea.
