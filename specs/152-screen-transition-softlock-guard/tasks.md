# Tareas: Prevención de Softlock en Transiciones Rápidas

- **Spec**: `specs/152-screen-transition-softlock-guard/spec.md`
- **Plan**: `specs/152-screen-transition-softlock-guard/plan.md`

## Tareas
- [x] **T01**: Exponer `is_transitioning() -> bool` y `transition_action(...) -> bool` en `game/src/adapters/godot_screen_transition_adapter.gd`.
- [x] **T02**: Bloquear `evaluate_stage_progress()` mientras `is_transitioning()` sea `true` y añadir fallback en `game/levels/tutorial/tutorial_level.gd`.
- [x] **T03**: Ampliar `game/tests/unit/test_stage_portal_transition_guard.gd` y ejecutar `.\test.cmd`.
- [x] **T04**: Actualizar `docs/contexto_proyecto.md` y cerrar `feature/152-screen-transition-softlock-guard`.
