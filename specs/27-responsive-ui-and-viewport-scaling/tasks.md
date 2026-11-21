# Tareas de Implementación: Sistema Global de UI Responsive

- [x] **T01**: Configurar en `game/project.godot` la resolución virtual base (`1280x720`), redimensionabilidad (`window/size/resizable=true`), modo de estiramiento `stretch/mode = "canvas_items"` y aspecto `stretch/aspect = "expand"`.
- [x] **T02**: Refactorizar la interfaz de `game/src/scenes/sandbox_transitions.gd` utilizando `HFlowContainer` para los botones de presets, anclaje responsivo `PRESET_TOP_WIDE` o centrado flexible y `AUTOWRAP_WORD_SMART` en labels informativos.
- [x] **T03**: Refactorizar el HUD superior de `game/levels/forest/forest_level.gd` y el banner de `game/src/scenes/main.gd` para utilizar anclajes dinámicos `PRESET_TOP_WIDE` con márgenes elásticos en lugar de coordenadas fijas de píxeles.
- [x] **T04**: Implementar la suite de pruebas unitarias `game/tests/unit/test_responsive_ui.gd` y verificar con `.\test.cmd`.
- [x] **T05**: Actualizar documentación en `docs/contexto_proyecto.md` y cerrar la especificación.
