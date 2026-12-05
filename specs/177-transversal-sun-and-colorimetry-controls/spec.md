# Spec 111: Control Transversal de Sol (Joystick Derecho) y Colorimetría (D-Pad Arriba/Abajo)

## 1. Resumen Ejecutivo
Implementar en la arquitectura transversal del juego (`SunAndColorimetryControllerCore` + `GodotLevelGameplayBootstrap`) dos controles interactivos en tiempo real, deshabilitados por defecto en los mapas normales y habilitados específicamente en `VillageDioramaLevel`:
1. **Movimiento del Sol en el Firmamento (Joystick Derecho / Respaldo Teclado)**:
   - `JOY_AXIS_RIGHT_X` rota el azimut (*yaw*, 360°) de `DirectionalLight3D`.
   - `JOY_AXIS_RIGHT_Y` ajusta la altura/inclinación (*pitch*, entre `-85°` y `-5°`) de `DirectionalLight3D`.
   - Zona muerta `0.2`.
2. **Cambio de Colorimetría (D-Pad Arriba/Abajo / Respaldo Teclado)**:
   - `JOY_BUTTON_DPAD_UP` / `KEY_PAGEUP` avanza al siguiente preset de `ForestColorimetryCore` (`Noon -> Afternoon -> Golden Hour -> Sunset`).
   - `JOY_BUTTON_DPAD_DOWN` / `KEY_PAGEDOWN` retrocede al preset anterior.
   - Al cambiar de preset, aplica colores de luz solar, ambiente, niebla, cielo procedural y notifica a la escena para actualizar `ground_color` y `grass_color`, **preservando la rotación manual del sol** si ya fue movido con el joystick derecho.

## 2. Requerimientos Funcionales
- **RF-01 (Core puro)**: `SunAndColorimetryControllerCore` (`RefCounted`) encapsula el estado del ángulo solar (`yaw_deg`, `pitch_deg`, `has_manual_sun_override`), zona muerta `0.2`, clamping de pitch `[-85, -5]`, wrap de yaw `[-180, 180]` y ciclado de presets vía `ForestColorimetryCore`.
- **RF-02 (Transversalidad con opt-in)**: `GodotLevelGameplayBootstrap` expone las banderas `allow_sun_control: bool = false` y `allow_colorimetry_shortcuts: bool = false` en `setup(..., cfg)`. Si son `false`, ningún mapa existente ve alterado su comportamiento.
- **RF-03 (Habilitación en Diorama)**: `VillageDioramaLevel` activa ambas banderas en `_setup_bootstrap()`, delega `_process` -> `step_frame(delta)` y `_unhandled_input` -> `handle_unhandled_input(event, _input_device)`, y conecta `colorimetry_preset_changed` para sincronizar `ground_color` y `grass_color` en vivo.

## 3. Criterios de Aceptación
1. `SunAndColorimetryControllerCore` aplica zona muerta `0.2`, mueve `yaw_deg` y `pitch_deg` (clamped `[-85, -5]`), y cicla los 4 presets de `ForestColorimetryCore` preservando `has_manual_sun_override`.
2. En un mapa con `allow_sun_control = false` y `allow_colorimetry_shortcuts = false`, `GodotLevelGameplayBootstrap` ignora D-Pad Arriba/Abajo y joystick derecho.
3. En `VillageDioramaLevel`, D-Pad Arriba/Abajo y `PageUp`/`PageDown` cambian el preset de colorimetría actualizando `DirectionalLight3D`, `WorldEnvironment`, `ground_color` y `grass_color`.
4. `.\test.cmd` pasa todas las pruebas unitarias nuevas y existentes de la escena.
