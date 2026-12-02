# Tareas: Bloqueo de Controles en Menús/Diálogos e Input Latch al Reanudar

- **Spec**: `specs/145-ui-input-blocking-and-resume-latch/spec.md`
- **Plan**: `specs/145-ui-input-blocking-and-resume-latch/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Core
- [x] **T01**: Preparar rama Gitflow `feature/145-ui-input-blocking-and-resume-latch` (guardando cambios previos locales si es necesario con `git stash` para mantener el working tree limpio).
- [x] **T02**: Implementar `cancel_channeling()` en `game/src/core/magic/magic_caster_core.gd` para abortar la canalización `[Y]` sin lanzar el hechizo y notificar a `MagicFeedbackPort`.

## Fase 2: Implementación de Adaptadores y Orquestación
- [x] **T03**: Implementar bloqueo por tokens (`acquire_input_block` / `release_input_block` / `is_input_blocked`) e *input latch* de botones de acción y cámara en `game/src/adapters/godot_player_input_adapter.gd` (permitiendo movimiento D-Pad inmediato al reanudar).
- [x] **T04**: Implementar `cancel_active_actions_for_ui_pause()` en `game/src/adapters/godot_player_controller.gd`, `set_input_paused()` en `game/src/adapters/magic/godot_magic_system_orchestrator.gd` y `set_paused()` en `game/src/adapters/party/godot_party_orchestrator.gd`.
- [x] **T05**: Exponer señal de inicio de diálogo en `game/src/adapters/ui/godot_dialogue_floating_ui.gd` e implementar la gestión unificada de `_ui_block_sources` (`acquire_ui_block`, `release_ui_block`, `register_dialogue_ui`, `register_shop_ui`, `register_quest_journal_hud`) y bloqueo de atajos de cámara en `game/src/adapters/level/godot_level_gameplay_bootstrap.gd`.
- [x] **T06**: Conectar `register_dialogue_ui` y `register_shop_ui` (y `register_quest_journal_hud` donde aplique) en `game/levels/hub_town_prototype/hub_town_prototype.gd` y niveles que instancien UIs modales externas al bootstrap.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T07**: Crear `game/tests/unit/test_ui_input_blocking_and_resume_latch.gd` usando `set_ignore_hardware_inputs(true)` / inputs simulados y `FakeMagicFeedback` para verificar RN-01..RN-06 (bloqueo compuesto, *input latch* hasta soltar, movimiento inmediato al reanudar, cancelación de carga/canalización y bloqueo de atajos de cámara).
- [x] **T08**: Ejecutar `.\test.cmd` completo en verde, actualizar `docs/contexto_proyecto.md` (Matriz Canónica e historial con la spec `145`) y preparar el cierre de la rama `feature/145-ui-input-blocking-and-resume-latch`.
