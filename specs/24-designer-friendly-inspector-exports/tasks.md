# Lista de Tareas: Arquitectura Amigable para Game Design y Exportación en el Inspector

- **ID**: `24-designer-friendly-inspector-exports`
- **Fase**: Desglose de Tareas (Fase 3 SDD)

- [x] **T01**: Incorporar la regla institucional *Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)* en `.agents/AGENTS.md` y `docs/contexto_proyecto.md`.
- [x] **T02**: Implementar modo `@tool`, enums y los 5 grupos de propiedades `@export` reactivas con setters en `game/levels/forest/forest_level.gd`.
- [x] **T03**: Implementar la lógica `_apply_active_settings()` y el selector `override_preset_colors` en `forest_level.gd` para soportar Live Preview en el editor.
- [x] **T04**: Añadir pruebas unitarias en `game/tests/unit/test_forest_level.gd` para validar las propiedades exportadas y el comportamiento de override.
- [x] **T05**: Ejecutar `.\test.cmd` para verificar que la suite completa pase al 100% en verde.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md` registrando la especificación 24 y cerrando la tarea.
