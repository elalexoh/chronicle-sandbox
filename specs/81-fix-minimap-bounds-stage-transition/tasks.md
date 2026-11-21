# Tareas: Corrección de MinimapCore en Transición a Stage 2

- **Spec**: `specs/81-fix-minimap-bounds-stage-transition/spec.md`
- **Plan**: `specs/81-fix-minimap-bounds-stage-transition/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Corrección de MinimapCore y TutorialLevel
- [x] **T01**: En `game/src/core/ui/minimap_core.gd`, agregar el método alias `set_bounds(bounds: Rect2)`.
- [x] **T02**: En `game/levels/tutorial/tutorial_level.gd`, actualizar la llamada en `do_stage_swap` para usar `set_world_bounds()`.

## Fase 2: Pruebas Unitarias y Verificación
- [x] **T03**: En `game/tests/unit/test_minimap_core.gd`, verificar que `set_bounds` funciona idénticamente a `set_world_bounds`.
- [x] **T04**: En `game/tests/unit/test_tutorial_level.gd`, añadir prueba que valide la transición entre stages en `TutorialLevel` sin errores de llamada.
- [x] **T05**: Ejecutar `.\test.cmd` garantizando que toda la suite pase en verde y registrar la feature en `docs/contexto_proyecto.md`.
