# Especificación: Guardia de Transición y Rearmado de Portales entre Stages

- **ID**: `151-stage-portal-transition-guard-and-rearm`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Evitar que los portales Norte y Sur disparen múltiples transiciones consecutivas durante el fade-in de `DIAMOND_WIPE` o justo al aparecer en el spawn del nuevo Stage, eliminando los saltos o repeticiones de Stage al avanzar o regresar.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Rearmado de Portales en `TutorialStageDirectorCore`)**:
  - Al producirse un cambio de Stage (`changed == true`), se activa `_gate_rearm_pending = true`.
  - Mientras `_gate_rearm_pending` sea `true`, `evaluate_stage_progress()` **no** puede disparar otro cruce de portal Norte ni Sur hasta que el jugador se encuentre al menos un frame fuera de ambas zonas de activación (`NorthGate` y `SouthGate`), momento en el que `_gate_rearm_pending` pasa a `false`.
- **RN-02 (Bloqueo durante `DIAMOND_WIPE` en `tutorial_level.gd`)**:
  - Al detectar `transition.changed == true`, `tutorial_level.gd` activa `_is_stage_transitioning = true`, detiene al jugador (`cancel_active_actions_for_ui_pause()` + `enable_auto_physics_step(false)`) y omite `evaluate_stage_progress()` mientras `_is_stage_transitioning` sea `true`.
  - `_is_stage_transitioning` se libera únicamente cuando `do_stage_swap()` ha reubicado al jugador en `new_spawn` y la transición visual finaliza (o de forma inmediata si no hay `_screen_transition`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Múltiples frames dentro del portal durante transición no repiten ni saltan Stages
- **Dado** que el jugador cruza `SouthGate` del Stage 2 hacia el Stage 1,
- **Cuando** `evaluate_stage_progress()` se llama varios frames seguidos mientras `player_pos` sigue en `SouthGate`,
- **Entonces** solo la primera llamada devuelve `changed == true` (`new_stage = 1`); las siguientes devuelven `changed == false` hasta que el jugador salga del área del portal.
