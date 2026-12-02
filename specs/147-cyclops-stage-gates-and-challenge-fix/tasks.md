# Tareas: Corrección de Puertas/Criterios en Stages y Puerta Cyclops (Muro Bloqueado / Marco Abierto)

- **Spec**: `specs/147-cyclops-stage-gates-and-challenge-fix/spec.md`
- **Plan**: `specs/147-cyclops-stage-gates-and-challenge-fix/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core
- [x] **T01**: Actualizar `_setup_evaluators()` en `game/src/core/arena/tutorial_stage_director_core.gd` para inicializar `_completed_stages` con `ev.is_completed()`.

## Fase 2: Adaptadores y Geometría Cyclops
- [x] **T02**: Reemplazar `gate.glb` por marco abierto Cyclops en `game/src/adapters/stage_map/markers/gate_marker.gd`.
- [x] **T03**: Eliminar `gate.glb`, construir `OpenFrame` + `ClosedWall` Cyclops y aislar `_tutorial_gate_controlled` en `game/src/adapters/godot_combat_arena_adapter.gd`.

## Fase 3: Pruebas y Cierre
- [x] **T04**: Crear `game/tests/unit/test_cyclops_stage_gates_and_challenges.gd` cubriendo RN-01..RN-04.
- [x] **T05**: Ejecutar `.\test.cmd` en verde, actualizar `docs/contexto_proyecto.md` y cerrar `feature/147-cyclops-stage-gates-and-challenge-fix` con `.\gitflow.cmd feature finish`.
