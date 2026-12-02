# Plan Técnico: Perfil Unificado de Controles de UI y Auditoría Global de Niveles

- **Spec Asociada**: `specs/146-unified-ui-control-profile-and-audit/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución

1. **SSOT en Core Puro (`UiControlProfileCore`)**:
   - Se crea `game/src/core/input/ui_control_profile_core.gd` (`RefCounted`) con el mapeo único de acciones de UI (`UiAction`: `NAV_UP`, `NAV_DOWN`, `NAV_LEFT`, `NAV_RIGHT`, `CONFIRM`, `CANCEL`, `TAB_PREV`, `TAB_NEXT`, `START_TOGGLE`).
   - `JOY_CONFIRM = JOY_BUTTON_A`, `JOY_CANCEL = JOY_BUTTON_B`.
   - Expone `resolve_joypad_button_action(button_index: JoyButton) -> UiAction`, `resolve_key_action(keycode: Key) -> UiAction` y `validate_no_conflicts() -> Dictionary` (`{"ok": bool, "conflicts": Array[String]}`).
2. **Unificación en Adaptadores UI**:
   - `GodotDialogueFloatingUI`: cambia `JOY_BUTTON_B -> confirm` / `JOY_BUTTON_A -> end_dialogue` por `UiControlProfileCore.resolve_joypad_button_action(...)` (`JOY_BUTTON_A -> confirm()`, `JOY_BUTTON_B -> end_dialogue()`).
   - `GodotShopBlacksmithUI`: usa `UiControlProfileCore` (`JOY_BUTTON_A -> _confirm_selection()`, `JOY_BUTTON_B -> close()`, `LB/RB` para cambiar miembro).
   - `GodotFfPauseMenuAdapter`: delega resolución de mando/teclado a `UiControlProfileCore`.
   - `GodotQuestJournalHud`: añade soporte `JOY_BUTTON_B` (cancelar/cerrar cuando `_journal_open` es `true`) usando `UiControlProfileCore`.
3. **Prueba de Auditoría Global (`test_unified_ui_control_profile_and_all_levels_audit.gd`)**:
   - Valida `UiControlProfileCore.validate_no_conflicts()`.
   - Verifica comportamiento de `JOY_BUTTON_A` (confirmar) y `JOY_BUTTON_B` (cancelar) en los 4 adaptadores UI.
   - Instancia cada uno de los 7 niveles jugables (`hub_level.tscn`, `hub_town_prototype.tscn`, `tutorial_level.tscn`, `forest_level.tscn`, `poc_sandbox.tscn`, `animation_showroom_level.tscn`, `main.tscn`) y verifica que su `GodotLevelGameplayBootstrap`, `GodotPauseMenuHost` y UIs modales asociadas obedecen el perfil unificado sin conflictos.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/input/ui_control_profile_core.gd` | Crear | SSOT de botones/teclas de UI y validador `validate_no_conflicts()`. |
| `game/src/adapters/ui/godot_dialogue_floating_ui.gd` | Modificar | Usar `UiControlProfileCore` (`JOY_BUTTON_A` confirma, `JOY_BUTTON_B` cancela). |
| `game/src/adapters/ui/godot_shop_blacksmith_ui.gd` | Modificar | Usar `UiControlProfileCore` (`JOY_BUTTON_A` confirma, `JOY_BUTTON_B` cierra). |
| `game/src/adapters/ui/godot_ff_pause_menu_adapter.gd` | Modificar | Delegar resolución de mando/teclado a `UiControlProfileCore`. |
| `game/src/adapters/ui/godot_quest_journal_hud.gd` | Modificar | Añadir cierre con `JOY_BUTTON_B` vía `UiControlProfileCore`. |
| `game/tests/unit/test_unified_ui_control_profile_and_all_levels_audit.gd` | Crear | Auditoría de conflictos, adaptadores UI y todos los niveles jugables. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `UiControlProfileCore` y spec `146` en Matriz Canónica e historial. |

## 3. Estrategia de Pruebas
- Ejecutar `.\test.cmd` completo y verificar `0` fallos y `0` `Parse Error` / `SCRIPT ERROR`.
