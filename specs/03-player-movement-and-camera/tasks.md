# Tareas: Movimiento 3D y Cámara con Setup 1:1 de FFCC: Ring of Fates (NDS)

- **Spec**: `specs/03-player-movement-and-camera/spec.md`
- **Plan**: `specs/03-player-movement-and-camera/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear el puerto `game/src/core/ports/player_input_port.gd` (esquema NDS: D-Pad + `A/B/X/Y/L/R`) y su doble de prueba `game/tests/fakes/fake_player_input.gd`.
- [x] **T02**: Crear `game/src/core/locomotion/player_locomotion_config.gd` (con conversores `FX32` de NitroSDK y cuantizador de 8 direcciones) y `game/src/core/camera/follow_camera_core.gd`.

## Fase 2: Implementación Core y Adaptadores Godot 4
- [x] **T03**: Implementar `game/src/core/locomotion/player_locomotion_core.gd` (movimiento en 8 direcciones, bloqueo con botón `Y`, salto con botón `B` y gravedad).
- [x] **T04**: Implementar `game/src/adapters/godot_player_input_adapter.gd` y `game/src/adapters/godot_player_controller.gd`, e integrarlos con `FollowCameraCore` en `godot_arena_builder_adapter.gd` y `main.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear las suites unitarias `game/tests/unit/test_player_locomotion.gd` y `game/tests/unit/test_follow_camera.gd` validando `RN-01` a `RN-06`.
- [x] **T06**: Ejecutar `.\test.cmd` en modo headless y actualizar `docs/contexto_proyecto.md` y el estado de `spec.md`.
