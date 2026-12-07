# Tareas: Ergonomía Final de Controles PC y Bloqueo Debug para Demo itch.io

- **Spec**: `specs/185-pc-controls-ergonomics-and-demo-lock/spec.md`
- **Plan**: `specs/185-pc-controls-ergonomics-and-demo-lock/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core (`PlayerSessionCore` e `InputDeviceCore`)
- [x] **T01**: Añadir `is_demo_mode()` y `set_demo_mode_override()` en `game/src/core/player/player_session_core.gd`.
- [x] **T02**: Actualizar `ACTION_PROMPTS[DEVICE_KEYBOARD]` y `format_gameplay_controls()` en `game/src/core/input/input_device_core.gd` (`E`, `Clic Der`, `Shift`, `Q / Rueda`).

## Fase 2: Adaptadores, Rueda del Ratón, NPCs y Modo Demo
- [x] **T03**: Actualizar `game/src/adapters/godot_player_input_adapter.gd` (`E` = X, `Clic Der` = Y, `Shift` = L, `Q` + `notify_mouse_wheel_event` = R), manteniendo Gamepad 1:1 NDS intacto.
- [x] **T04**: Conectar `notify_mouse_wheel_event()` y bloqueo completo de debug en `is_demo_mode()` dentro de `game/src/adapters/level/godot_level_gameplay_bootstrap.gd`, `poc_dungeon_level.gd` y `game/export_presets.cfg` (`custom_features="demo"`).
- [x] **T05**: Permitir interacción con NPCs y diálogos usando `E` (`GodotPlayerController` / `GodotDialogueFloatingUI`) y limpiar `ReturnCrystalPortal`.

## Fase 3: Pruebas y Documentación Canónica
- [x] **T06**: Actualizar tests existentes (`test_ui_input_blocking_and_resume_latch.gd`, `test_magic_target_ring.gd`, `test_unified_control_profiles_and_menus.gd`) y ampliar `test_keyboard_controls_redesign.gd` (esquema `E`/`Clic Der`/`Shift`/`Q`/Rueda, NPC con `E` y bloqueo debug en `demo_mode`).
- [x] **T07**: Ejecutar `.\test.cmd` completo en verde y actualizar la Sección 6 (Tabla Canónica de Controles) en `docs/contexto_proyecto.md`.
