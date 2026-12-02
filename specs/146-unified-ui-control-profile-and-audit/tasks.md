# Tareas: Perfil Unificado de Controles de UI y Auditoría Global de Niveles

- **Spec**: `specs/146-unified-ui-control-profile-and-audit/spec.md`
- **Plan**: `specs/146-unified-ui-control-profile-and-audit/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core SSOT
- [x] **T01**: Crear `game/src/core/input/ui_control_profile_core.gd` con `UiAction`, resolución de mando/teclado y `validate_no_conflicts()`.

## Fase 2: Unificación de Adaptadores UI
- [x] **T02**: Actualizar `godot_dialogue_floating_ui.gd`, `godot_shop_blacksmith_ui.gd`, `godot_ff_pause_menu_adapter.gd` y `godot_quest_journal_hud.gd` para usar `UiControlProfileCore` (`JOY_BUTTON_A` confirma, `JOY_BUTTON_B` cancela).

## Fase 3: Auditoría Global y Cierre
- [x] **T03**: Crear `game/tests/unit/test_unified_ui_control_profile_and_all_levels_audit.gd` auditando `validate_no_conflicts()`, todos los adaptadores UI y los 7 niveles jugables.
- [x] **T04**: Ejecutar `.\test.cmd` en verde, actualizar `docs/contexto_proyecto.md` y cerrar `feature/146-unified-ui-control-profile-and-audit` con `.\gitflow.cmd feature finish`.
