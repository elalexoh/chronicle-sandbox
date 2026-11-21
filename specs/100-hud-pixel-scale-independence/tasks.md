# Tareas: Independencia de Escala del HUD respecto al Pixelado 3D

- **Spec**: `specs/100-hud-pixel-scale-independence/spec.md`
- **Plan**: `specs/100-hud-pixel-scale-independence/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Helper Compartido de Anfitrión UI
- [x] **T01**: Crear `game/src/adapters/ui/hud_viewport_host_helper.gd` con `resolve_hud_host`, `attach_hud_layer` y `detach_hud_layer` tipados estrictamente.

## Fase 2: Integración en Entidades 3D con HUD
- [x] **T02**: Actualizar `game/src/adapters/godot_player_controller.gd` para adjuntar `GodotPlayerHealthHud` vía `HudViewportHostHelper` y liberarlo en `_exit_tree()`.
- [x] **T03**: Actualizar `game/src/adapters/boss/godot_wyvern_boss.gd` para adjuntar `GodotBossHealthBar` y `_reset_debug_layer` vía `HudViewportHostHelper` y liberarlos en `_exit_tree()`.

## Fase 3: Pruebas Unitarias y Documentación
- [x] **T04**: Crear `game/tests/unit/test_hud_pixel_scale_independence.gd` cubriendo RN-01..RN-04 y registrarlo en `game/tests/run_tests.gd`.
- [x] **T05**: Ejecutar `.\test.cmd` completo en verde, auditar con `godot-code-review`, actualizar `docs/contexto_proyecto.md` y marcar `spec.md` como Completado.
