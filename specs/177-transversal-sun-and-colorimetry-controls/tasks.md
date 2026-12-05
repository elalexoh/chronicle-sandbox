# Tasks 111: Control Transversal de Sol y Colorimetría

- [x] **T1**: Levantar requerimientos, verificar bindings libres en `GodotLevelGameplayBootstrap` y crear `spec.md`, `plan.md` y `tasks.md`.
- [x] **T2**: Implementar `game/src/core/environment/sun_and_colorimetry_controller_core.gd` con lógica pura de joystick derecho (deadzone, yaw/pitch) y ciclado de presets de `ForestColorimetryCore`.
- [x] **T3**: Integrar `allow_sun_control` y `allow_colorimetry_shortcuts` en `game/src/adapters/level/godot_level_gameplay_bootstrap.gd`.
- [x] **T4**: Habilitar ambos controles y conectar `colorimetry_preset_changed` en `game/levels/village_diorama/village_diorama_level.gd`.
- [x] **T5**: Crear `game/tests/unit/test_sun_and_colorimetry_controls.gd`, actualizar `docs/contexto_proyecto.md` y verificar con `.\test.cmd`.
