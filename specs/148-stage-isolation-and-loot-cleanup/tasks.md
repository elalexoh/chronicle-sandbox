# Tareas: Aislamiento Completo entre Stages y Limpieza de Drops/Estado al Cambiar de Stage

- **Spec**: `specs/148-stage-isolation-and-loot-cleanup/spec.md`
- **Plan**: `specs/148-stage-isolation-and-loot-cleanup/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core y Adaptadores
- [x] **T01**: Añadir `clear_active_drops()` en `game/src/core/loot/loot_system_core.gd`.
- [x] **T02**: Invocar `_loot_system.clear_active_drops()` en `setup_targets_from_config()` de `game/src/adapters/godot_combat_arena_adapter.gd`.
- [x] **T03**: Corregir el orden `setup_targets_from_config()` -> `set_tutorial_stage_state()` y cancelar magia/acciones en `do_stage_swap()` de `game/levels/tutorial/tutorial_level.gd`.

## Fase 2: Pruebas y Cierre
- [x] **T04**: Crear `game/tests/unit/test_stage_isolation_and_loot_cleanup.gd` cubriendo RN-01..RN-03.
- [x] **T05**: Ejecutar `.\test.cmd` en verde, actualizar `docs/contexto_proyecto.md` y cerrar `feature/148-stage-isolation-and-loot-cleanup` con `.\gitflow.cmd feature finish`.
