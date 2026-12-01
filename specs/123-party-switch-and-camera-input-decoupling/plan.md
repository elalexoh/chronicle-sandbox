# Plan 123: Desacoplamiento de Controles en GodotPlayerInputAdapter

## Archivos Afectados
1. `game/src/adapters/godot_player_input_adapter.gd`:
   - Actualizar `cam_preset_next_down` para usar `JOY_BUTTON_DPAD_RIGHT` o `KEY_X` (reemplazando `KEY_C`).
   - Mantener `cam_preset_prev_down` en `JOY_BUTTON_DPAD_LEFT` o `KEY_Z`.
   - Actualizar `switch_party_down` para usar `KEY_C`, `JOY_BUTTON_RIGHT_STICK` (`R3`) o `JOY_BUTTON_LEFT_STICK` (`L3`), eliminando `JOY_BUTTON_DPAD_LEFT` / `JOY_BUTTON_DPAD_RIGHT`.
2. `game/tests/unit/test_dual_party_and_ally_ai.gd`:
   - Actualizar `test_input_adapter_maps_dpad_and_c_to_switch_party` para validar `KEY_C`, `JOY_BUTTON_RIGHT_STICK` (`R3`) y `JOY_BUTTON_LEFT_STICK` (`L3`), y verificar que `DPAD_LEFT`/`DPAD_RIGHT` ya no disparan `switch_party`.
3. `game/tests/unit/test_dpad_camera_shortcuts.gd`:
   - Actualizar `KEY_C` -> `KEY_X` para `cam_preset_next` y verificar que `KEY_X`/`KEY_Z` no disparan `switch_party`.
4. `docs/contexto_proyecto.md`:
   - Registrar el hito `123-party-switch-and-camera-input-decoupling` en la sección correspondiente.

## Estrategia de Verificación
- Ejecutar `.\test.cmd` en modo headless y confirmar 0 fallos.
