# Tareas: Sincronización de Collider de Salto y Recuperación de Aterrizaje

- **Spec**: `specs/93-jump-collider-and-landing-sync/spec.md`
- **Plan**: `specs/93-jump-collider-and-landing-sync/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Contratos en Core
- [x] **T01**: Implementar `compute_dynamic_collider_step(...)` en `game/src/core/locomotion/player_locomotion_core.gd` manteniendo `target_tuck` activo en todo el aire y calculando `y_compensation` exacta al aterrizar.

## Fase 2: Adaptador Godot y Sincronización de Aterrizaje
- [x] **T02**: Actualizar `_update_dynamic_jump_collider()` y `step_physics()` en `game/src/adapters/godot_player_controller.gd` para eliminar la restauración anticipada a `0.36 m`, usar `compute_dynamic_collider_step(...)`, aplicar la compensación vertical al aterrizar y exponer `snap_y_on_tuck_restore` en el Inspector.

## Fase 3: Pruebas Unitarias, Revisión y Documentación
- [x] **T03**: Crear `game/tests/unit/test_jump_collider_and_landing_sync.gd` cubriendo RN-01 a RN-04 (descenso sin disparo prematuro, aterrizaje en suelo y bloques, cancelación y `dynamic_jump_collider = false`).
- [x] **T04**: Ejecutar `.\test.cmd` completo, validar auditoría `godot-code-review` y actualizar `docs/contexto_proyecto.md` (Matriz Canónica e Historial).
