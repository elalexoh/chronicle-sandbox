# Tareas: Corrección de Comportamiento de Puerta y Reto en Stage 1

- **Spec**: `specs/80-stage-01-challenge-and-gate-fix/spec.md`
- **Plan**: `specs/80-stage-01-challenge-and-gate-fix/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Erradicación del Interruptor Fantasma
- [x] **T01**: En `game/src/adapters/godot_combat_arena_adapter.gd`, modificar la inicialización de `_puzzle_core` para pasar `layout_config.has_weight_switch()` y `layout_config.has_crystal_pedestal()`, impidiendo que se active un interruptor fantasma en `(0, 0, 0)`.

## Fase 2: Sincronización Reactiva de Puerta y Ajuste de Reto
- [x] **T02**: En `game/levels/tutorial/tutorial_level.gd`, sincronizar en tiempo real el estado de `is_north_gate_open()` hacia `_layout_config` y `_combat_arena_adapter` dentro de `_step_tutorial_stage_progression()`.
- [x] **T03**: En `game/levels/tutorial/stage_01_movement.tscn`, retirar el beacon redundante `north_door_beacon` y configurar `jump_advance_zone` a 4x4m cubriendo toda la arena.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Implementar pruebas en `game/tests/unit/test_tutorial_stages.gd` que validen la ausencia de interruptor fantasma en el centro y la apertura permanente tras saltar.
- [x] **T05**: Ejecutar `.\test.cmd` garantizando 360/360 tests en verde y actualizar `docs/contexto_proyecto.md`.
