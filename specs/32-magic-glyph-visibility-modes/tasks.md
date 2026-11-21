# Tareas: Modos de Visibilidad y Anti-Oclusión del Glifo Mágico

- **Spec**: `specs/32-magic-glyph-visibility-modes/spec.md`
- **Plan**: `specs/32-magic-glyph-visibility-modes/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Shaders y Componentes Base
- [x] **T01**: Actualizar `game/src/shaders/forest/grass_billboard.gdshader` para incluir los uniformes de aplastamiento y vertex displacement radial.
- [x] **T02**: Actualizar `game/src/adapters/vfx/retro_vfx_sprite_3d.gd` para soportar control explícito de `no_depth_test` y `render_priority`.

## Fase 2: Adaptador de Magia y Modos de Visibilidad
- [x] **T03**: Implementar en `game/src/adapters/godot_magic_visual_adapter.gd` el enum `GlyphVisibilityMode`, la lógica de pulsación levitante y la conmutación de haz de luz y rayos X.
- [x] **T04**: Integrar en `game/levels/forest/forest_level.gd` la opción configurable en la pestaña [Opciones] del Menú START y la sincronización con los materiales de hierba.

## Fase 3: Pruebas Unitarias y Documentación
- [x] **T05**: Crear la suite de pruebas unitarias en `game/tests/unit/test_magic_glyph_visibility.gd` y verificar con `.\test.cmd`.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md` en la matriz canónica y el historial de specs completadas.
