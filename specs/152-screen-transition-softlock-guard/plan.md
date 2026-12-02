# Plan Técnico: Prevención de Softlock en Transiciones Rápidas

- **Spec Asociada**: `specs/152-screen-transition-softlock-guard/spec.md`
- **Fecha**: 2026-12-02

## 1. Archivos a Modificar / Crear
- `game/src/adapters/godot_screen_transition_adapter.gd`: `is_transitioning() -> bool` y `transition_action(...) -> bool`.
- `game/levels/tutorial/tutorial_level.gd`: guardar `is_transitioning()` antes de `evaluate_stage_progress()` y fallback si `transition_action()` devuelve `false`.
- `game/tests/unit/test_stage_portal_transition_guard.gd`: añadir tests de `is_transitioning()` / `transition_action()` y guardia en `tutorial_level.gd`.
- `docs/contexto_proyecto.md`: registrar Spec 152.
