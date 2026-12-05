# Plan 111: Control Transversal de Sol y Colorimetría

## 1. Arquitectura y Archivos Afectados
- **Nuevo Core**: `game/src/core/environment/sun_and_colorimetry_controller_core.gd` (`class_name SunAndColorimetryControllerCore extends RefCounted`)
  - Usa `ForestColorimetryCore` para los 4 presets (`noon`, `afternoon`, `golden_hour`, `sunset`).
  - Métodos puros: `step_right_stick(axis_x: float, axis_y: float, delta: float) -> bool`, `step_keyboard_sun(yaw_dir: float, pitch_dir: float, delta: float) -> bool`, `cycle_preset(dir: int) -> Dictionary`, `apply_preset(index: int) -> Dictionary`, `get_sun_rotation_degrees() -> Vector3`.
- **Adaptador Transversal**: `game/src/adapters/level/godot_level_gameplay_bootstrap.gd`
  - Señal `colorimetry_preset_changed(preset_data: Dictionary)`.
  - Lectura de `allow_sun_control`, `allow_colorimetry_shortcuts`, `sun_light_node`, `world_environment_node` en `setup()`.
  - `step_frame(delta)`: si `_allow_sun_control` y not `is_ui_blocked()`, lee `JOY_AXIS_RIGHT_X` / `JOY_AXIS_RIGHT_Y` (y respaldo teclado `[`/`]` y `-`/`=`), actualiza `_sun_colorimetry_core` y rota `_sun_light`.
  - `handle_unhandled_input(event, input_device)`: si `_allow_colorimetry_shortcuts` y not `is_ui_blocked()`, `JOY_BUTTON_DPAD_UP` / `KEY_PAGEUP` -> `cycle_colorimetry_preset(1)`, `JOY_BUTTON_DPAD_DOWN` / `KEY_PAGEDOWN` -> `cycle_colorimetry_preset(-1)`.
- **Escena Diorama**: `game/levels/village_diorama/village_diorama_level.gd`
  - Activa `"allow_sun_control": true` y `"allow_colorimetry_shortcuts": true`.
  - Conecta `colorimetry_preset_changed` para actualizar `ground_color` y `grass_color`.
  - Delega `_process` y `_unhandled_input` al bootstrap.
- **Pruebas y Documentación**:
  - Nuevo `game/tests/unit/test_sun_and_colorimetry_controls.gd`.
  - Actualizar `docs/contexto_proyecto.md` (Matriz Canónica).
