# Tareas: Atajos de Control D-Pad para Presets de Cámara y Desacoplamiento de Movimiento

- **Spec**: `specs/65-dpad-camera-preset-shortcuts/spec.md`
- **Plan**: `specs/65-dpad-camera-preset-shortcuts/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Preparación, Contratos y Dobles de Prueba

- [x] **T01**: Actualizar `PlayerInputPort` (`game/src/core/ports/player_input_port.gd`) y `FakePlayerInput` (`game/tests/fakes/fake_player_input.gd`) incorporando los contratos `is_camera_preset_next_just_pressed()` e `is_camera_preset_prev_just_pressed()`.
- [x] **T02**: Actualizar `InputDeviceCore` (`game/src/core/input/input_device_core.gd`) incorporando las leyendas adaptativas de cámara (`[D-Pad ◄/►] Cámara` / `[Z/C] Cámara`) en los formateadores de pie de página.

---

## Fase 2: Adaptador de Entrada y Desacoplamiento de Locomoción

- [x] **T03**: Modificar `GodotPlayerInputAdapter` (`game/src/adapters/godot_player_input_adapter.gd`) para delegar el movimiento en gamepad exclusivamente al stick analógico izquierdo, y registrar los flancos de pulsación de `JOY_BUTTON_DPAD_RIGHT`/`KEY_C` y `JOY_BUTTON_DPAD_LEFT`/`KEY_Z`.
- [x] **T04**: Implementar suite de pruebas unitarias en `game/tests/unit/test_dpad_camera_shortcuts.gd` validando desacoplamiento del D-Pad en movimiento, detección de atajos de cámara y preservación de navegación en menús con `.\test.cmd`.

---

## Fase 3: Integración en Escenas Jugables y Cierre

- [x] **T05**: Integrar el procesamiento de atajos de cámara en tiempo real en `game/levels/forest/forest_level.gd`, `game/levels/inicio/inicio_level.gd` y `game/src/scenes/main.gd`.
- [x] **T06**: Ejecutar suite completa de pruebas unitarias con `.\test.cmd` (mínimo 308 pruebas en verde), auditar Clean CLI y actualizar Matriz Canónica y registro de Spec 65 en `docs/contexto_proyecto.md`.
