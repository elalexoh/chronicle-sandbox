# Tareas: Modos de Cámara por Gatillos y Ocultación de HUD en Showroom

- **Spec**: `specs/94-showroom-camera-modes-and-hud-hide/spec.md`
- **Plan**: `specs/94-showroom-camera-modes-and-hud-hide/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core de Cámara Orbital
- [x] **T01**: Implementar `CameraMode` (`FREE`, `PROFILE_RIGHT`, `FRONT`, `PROFILE_LEFT`, `BACK`), `cycle_mode()`, `set_mode()`, `is_free_mode()` y bloqueo de órbita (con zoom activo) en `game/src/core/camera/orbit_inspection_camera_core.gd`.

## Fase 2: Integración en Showroom y HUD
- [x] **T02**: Integrar en `game/src/scenes/showroom/animation_showroom_level.gd` el ciclo con gatillos `LT/RT` y teclas `[`/`]`, el centrado y bloqueo horizontal del personaje en modos fijos, y `show_hud = false` para ocultar `ModelBadgePanel` y `AdaptiveFooterPanel`.

## Fase 3: Pruebas Unitarias, Revisión y Documentación
- [x] **T03**: Añadir pruebas unitarias en `game/tests/unit/test_orbit_inspection_camera.gd` y `game/tests/unit/test_animation_showroom.gd` cubriendo RN-01 a RN-05.
- [x] **T04**: Ejecutar `.\test.cmd`, validar `godot-code-review` y actualizar `docs/contexto_proyecto.md`.
