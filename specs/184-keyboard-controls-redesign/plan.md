# Plan Técnico: Auditoría y Rediseño de Controles de Teclado y Ratón (Opción A)

- **Spec Asociada**: `specs/184-keyboard-controls-redesign/spec.md`
- **Fecha**: 2026-12-07

## 1. Arquitectura y Diseño de Solución
El rediseño respeta la arquitectura hexagonal existente (`Core RefCounted` + `Adapters`) y mantiene **100% intacto** el mapeo de Gamepad (1:1 NDS):

1. **Capa Core (`game/src/core/input/`):**
   - `UiControlProfileCore`: Actualizar `KEY_ACTION_BINDINGS` y `validate_no_conflicts()` para adoptar la convención Action-RPG PC (`WASD` / `Flechas` navegación, `Enter` / `KP_Enter` / `Espacio` confirmar, `Esc` / `Backspace` cancelar, `Q` / `E` cambiar pestaña `TAB_PREV`/`TAB_NEXT`, `P` toggle pausa), eliminando teclas heredadas incómodas (`J`, `E` en confirmar; `B` en cancelar; `Tab` en `TAB_NEXT`).
   - `InputDeviceCore`: Actualizar `ACTION_PROMPTS[DEVICE_KEYBOARD]`, corregir `[Z/C]` -> `[Z/X]` en `format_forest_shortcuts` / `format_tutorial_shortcuts`, agregar helpers semánticos de prompts de interacción (`format_interaction_prompt`, `format_ui_footer_prompt`) y una instancia compartida `get_shared()` que reciba los eventos desde `GodotLevelGameplayBootstrap` y emita `device_changed`.
2. **Capa Adaptadores (`game/src/adapters/`):**
   - `GodotPlayerInputAdapter`:
     - Limpiar `_read_button_*` y `poll_frame()` para teclado y ratón:
       - `a` (Atacar/Hablar): `Clic Izq.` + `KEY_J` (alias secundario opcional); eliminar `KEY_K` y `KEY_ENTER` de ataque en gameplay.
       - `x` (Levantar/Lanzar): `KEY_F` + `Clic Der.`; eliminar `KEY_I`.
       - `y` (Target Ring / Magia): `KEY_SHIFT`; eliminar `KEY_U` y `KEY_Y`.
       - `l` (Ring Lock): `KEY_Q`; eliminar `KEY_TAB` para liberar `Tab` exclusivamente para telemetría/HUD.
       - `r` (Ciclar Magia): `KEY_E`.
       - `switch_party`: `KEY_C`; reemplaza a `KEY_N`.
       - `menu_confirm_down`: `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_SPACE` (en UI).
       - `menu_cancel_down`: `KEY_ESCAPE`, `KEY_BACKSPACE` (en UI).
     - Actualizar la cabecera de documentación del script.
   - **Mensajes de Interacción Dinámicos (Teclado/Ratón vs Gamepad):**
     - `GodotLevelGameplayBootstrap`: sincronizar `InputDeviceCore.get_shared().process_input_event(event)` en `handle_unhandled_input(...)`.
     - Interactuables 3D (`GodotNpcInteractable`, `GodotPuzzleOrchestrator`, `GodotPushableBox`, `ReturnCrystalPortal`): reemplazar textos hardcodeados por `InputDeviceCore.get_shared()` y refrescar al cambiar de dispositivo (`device_changed`).
     - Menús UI (`GodotClassicConfigMenuAdapter`, `GodotFFPauseMenuAdapter`, `GodotShopBlacksmithUI`) y niveles (`forest_level.gd`, `hub_town_prototype.gd`, `poc_sandbox.gd`): usar `InputDeviceCore` para mostrar exclusivamente los controles del dispositivo activo.
3. **Auditoría de Prompts / UI / Tests:**
   - Revisar cualquier test existente que simule teclas legacy eliminadas (`KEY_Y`, `KEY_U`, `KEY_I`, `KEY_K`, `KEY_N`, `KEY_B` en UI) y actualizarlos al nuevo contrato, añadiendo casos explícitos de cero conflictos y paridad de `InputDeviceCore`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/input/ui_control_profile_core.gd` | Modificar | Nuevo mapeo de teclado UI (`KEY_ACTION_BINDINGS`) y validación de cero conflictos |
| `game/src/core/input/input_device_core.gd` | Modificar | Sincronizar `ACTION_PROMPTS[DEVICE_KEYBOARD]` con el esquema Opción A |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Nuevo mapeo de gameplay teclado/ratón y `menu_confirm`/`menu_cancel` |
| `game/tests/unit/test_ui_input_blocking_and_resume_latch.gd` | Modificar | Actualizar simulación de `KEY_Y` -> `KEY_SHIFT` y validar latch con `KEY_SPACE` |
| `game/tests/unit/test_unified_ui_control_profile_and_all_levels_audit.gd` | Modificar | Añadir assertions de teclado para `UiControlProfileCore` y `InputDeviceCore` |
| `game/tests/unit/test_keyboard_controls_redesign.gd` | Crear | Suite dedicada para RN-01..RN-05 (gameplay, UI, prompts, gamepad intacto, sin colisión `Tab`) |
| `docs/contexto_proyecto.md` | Modificar | Registrar `test_keyboard_controls_redesign.gd` en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
- **No se rompen firmas públicas** de `PlayerInputPort`, `GodotPlayerInputAdapter`, `UiControlProfileCore` ni `InputDeviceCore`.
- `UiControlProfileCore.validate_no_conflicts()` valida que `confirm_keys` (`[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]`) y `cancel_keys` (`[KEY_ESCAPE, KEY_BACKSPACE]`) y `tab_keys` (`[KEY_Q, KEY_E]`) no tengan intersección ni colisión con `KEY_TAB`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `GodotPlayerInputAdapter` con `set_ignore_hardware_inputs(true)` y `set_simulated_key(...)` / `set_simulated_button(...)` / `set_simulated_axis(...)`.
  - `FakeMagicFeedback` para verificar canalización de magia con `KEY_SHIFT`.
- **Casos de prueba unitarios**:
  - Verificar que Gamepad (A/B/X/Y/LB/RB/D-Pad/Stick/Start) permanece 1:1 NDS sin regresiones.
  - Verificar nuevos bindings de gameplay (`WASD`, `Space`, `J`/`Clic Izq`, `F`/`Clic Der`, `Shift`, `Q`, `E`, `C`, `Z`/`X`, `Flechas`, `Esc`/`P`).
  - Verificar que teclas legacy (`U`, `Y`, `I`, `K`, `N`, `Tab` en `L`) ya no disparan acciones de gameplay.
  - Verificar `UiControlProfileCore` (`Enter`/`Space` confirman, `Esc`/`Backspace` cancelan, `Q`/`E` cambian pestaña, `validate_no_conflicts().ok == true`).
  - Verificar `InputDeviceCore.get_prompt(...)` en `DEVICE_KEYBOARD`.
- **Verificación manual / integración**:
  - Ejecución completa de `.\test.cmd` en modo headless.

## 5. Riesgos y Consideraciones Técnicas
- **Tests antiguos con teclas legacy:** Si algún otro test unitario simulaba `KEY_Y`, `KEY_U`, `KEY_I`, `KEY_K`, `KEY_N` o `KEY_B` para UI, fallará al correr `.\test.cmd` y deberá actualizarse en la fase de verificación.
- **Latch de `Espacio` al cerrar UI:** Ya cubierto por `_latch_held_actions()` en `GodotPlayerInputAdapter` porque `&"b"` lee `_read_button_b_down()` (`KEY_SPACE`). Se agregará un test específico para confirmar que confirmar un menú con `Espacio` no provoca un salto inmediato al reanudar.
