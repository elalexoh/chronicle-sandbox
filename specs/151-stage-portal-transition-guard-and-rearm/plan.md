# Plan Técnico: Guardia de Transición y Rearmado de Portales entre Stages

- **Spec Asociada**: `specs/151-stage-portal-transition-guard-and-rearm/spec.md`
- **Fecha**: 2026-12-02

## 1. Archivos a Crear / Modificar
- `game/src/core/arena/tutorial_stage_director_core.gd`: añadir `_gate_rearm_pending: bool = false` y helpers `_is_inside_north_gate()` / `_is_inside_south_gate()`.
- `game/levels/tutorial/tutorial_level.gd`: añadir `_is_stage_transitioning: bool = false` en `_physics_process` y liberar al terminar `do_stage_swap()` + transición.
- `game/tests/unit/test_stage_portal_transition_guard.gd`: verificar RN-01 y RN-02.
- `docs/contexto_proyecto.md`: registrar Spec 151.
