# Tareas: Reconstrucción Minimalista de Stage 1 del Tutorial (Arena 4x4 y Reto de Movimiento y Salto)

- **Spec**: `specs/78-stage-01-minimal-rebuild/spec.md`
- **Plan**: `specs/78-stage-01-minimal-rebuild/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Ajuste de Presets Fake y Contratos
- [x] **T01**: Actualizar `game/tests/fakes/stage_definition_builder.gd` en `tutorial_stage(0)` para reflejar la geometría 4x4 m, eliminar escalones y adaptar el reto de salto, manteniendo `legacy_arena_stage()` para preservar compatibilidad con `ArenaLayoutConfig` y `test_arena_environment.gd`.

## Fase 2: Reconstrucción de la Escena Stage 01
- [x] **T02**: Reconstruir `game/levels/tutorial/stage_01_movement.tscn` configurando suelo de 4x4 m, eliminando markers de escalones, reposicionando spawns y puertas, y serializando la geometría nativa de Cyclops (`Block_Floor_Main` de 4x4, puente sur, muros y bordillos perimetrales).

## Fase 3: Pruebas Unitarias y Suites de Validación
- [x] **T03**: Actualizar `game/tests/unit/test_tutorial_stages.gd` con las nuevas cotas de 4x4 m y la apertura de puerta norte al saltar.
- [x] **T04**: Actualizar `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` para validar que el Stage 1 contiene la plataforma 4x4 de Cyclops y no contiene bloques de escalones.

## Fase 4: Verificación Integral y Cierre
- [x] **T05**: Ejecutar la suite completa mediante `.\test.cmd` garantizando 100% de tests en verde (360/360 tests pasando).
- [x] **T06**: Actualizar `docs/contexto_proyecto.md` y cerrar la Spec 78.
