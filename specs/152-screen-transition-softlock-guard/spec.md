# Especificación: Prevención de Softlock en Transiciones Rápidas entre Puertas

- **ID**: `152-screen-transition-softlock-guard`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Eliminar el softlock definitivo al cruzar rápidamente una puerta mientras la transición visual anterior (`DIAMOND_WIPE`) aún está en fase `FADING_IN`, exponiendo `is_transitioning()` y el retorno `bool` en `GodotScreenTransitionAdapter`, bloqueando nuevas evaluaciones de portal en `tutorial_level.gd` hasta que la transición quede en `IDLE` y añadiendo fallback directo si `transition_action()` devuelve `false`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (`GodotScreenTransitionAdapter`)**:
  - Exponer `is_transitioning() -> bool` (`_core != null and _core.state != ScreenTransitionCore.State.IDLE`).
  - `transition_action(action, preset) -> bool` debe devolver el `bool` de `_core.start_transition(...)` (nunca descartar silenciosamente el rechazo).
- **RN-02 (`tutorial_level.gd`)**:
  - En `_physics_process`, si `_is_stage_transitioning` o `(_screen_transition != null and _screen_transition.is_transitioning())`, omitir `evaluate_stage_progress()`.
  - Al llamar `_screen_transition.transition_action(do_stage_swap, ...)`, si devuelve `false`, ejecutar `do_stage_swap.call()` directamente como fallback para garantizar que `_is_stage_transitioning` y `enable_auto_physics_step(true)` siempre se restauren.
