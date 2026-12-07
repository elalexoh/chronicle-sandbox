# Tareas: Auditoría y Rediseño de Controles de Teclado y Ratón (Opción A)

- **Spec**: `specs/184-keyboard-controls-redesign/spec.md`
- **Plan**: `specs/184-keyboard-controls-redesign/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Contratos Core
- [x] **T01**: Actualizar `KEY_ACTION_BINDINGS` y `validate_no_conflicts()` en `game/src/core/input/ui_control_profile_core.gd` (Enter/Space confirmar, Esc/Backspace cancelar, Q/E pestañas, sin J/E/B/Tab).
- [x] **T02**: Actualizar `ACTION_PROMPTS[DEVICE_KEYBOARD]`, `format_*_shortcuts()` y añadir `get_shared()` + helpers de prompts dinámicos en `game/src/core/input/input_device_core.gd`.

## Fase 2: Adaptador de Entrada y Prompts Dinámicos
- [x] **T03**: Actualizar los bindings de teclado/ratón en `game/src/adapters/godot_player_input_adapter.gd` (gameplay y `menu_confirm`/`menu_cancel`), preservando intacto el esquema Gamepad 1:1 NDS.
- [x] **T04**: Conectar `InputDeviceCore.get_shared()` en `GodotLevelGameplayBootstrap` y migrar mensajes de interacción/footers a prompts dinámicos por dispositivo en interactuables 3D (`GodotNpcInteractable`, `GodotPuzzleOrchestrator`, `GodotPushableBox`, `ReturnCrystalPortal`), UIs (`GodotClassicConfigMenuAdapter`, `GodotFFPauseMenuAdapter`, `GodotShopBlacksmithUI`) y niveles (`forest_level.gd`, `hub_town_prototype.gd`, `poc_sandbox.gd`).

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Actualizar `game/tests/unit/test_ui_input_blocking_and_resume_latch.gd` (reemplazar `KEY_Y` por `KEY_SHIFT`) y `game/tests/unit/test_unified_ui_control_profile_and_all_levels_audit.gd` (validar nuevos bindings teclado en UI).
- [x] **T06**: Crear `game/tests/unit/test_keyboard_controls_redesign.gd` cubriendo RN-01..RN-05 (nuevo esquema, teclas legacy desactivadas, `Tab` libre, `Space` latch al cerrar UI, Gamepad intacto, prompts dinámicos Teclado vs Gamepad en `InputDeviceCore`, interactuables y UIs).
- [x] **T07**: Ejecutar `.\test.cmd` completo en verde (corrigiendo cualquier test antiguo que usara teclas legacy) y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
