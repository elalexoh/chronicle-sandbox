# Tareas SDD: Colisión AABB Determinista y Apilamiento en Bordes (`196-aabb-throwable-box-stacking`)

- [x] **T1**: Añadir dimensiones AABB (`get_half_extent()`, `get_height()`), `mark_stacked_preserving_xz` y resolución AABB separada por ejes (`XZ` luego `Y`) en `CarryableEntityCore.step_thrown_physics` (`game/src/core/interaction/carryable_entity_core.gd`).
- [x] **T2**: Pasar `_carryables` y `_pushable_boxes` desde `LiftAndCarryCore.step_interaction` hacia `step_thrown_physics` (`game/src/core/interaction/lift_and_carry_core.gd`).
- [x] **T3**: Sincronizar `_pushable_boxes` hacia `_lift_carry_core` en `GodotPuzzleOrchestrator` y actualizar `_resolve_thrown_carryable_collisions` con exclusión de cuerpos de cajas y chequeo multi-punto en 5 esquinas para repisas/suelo estático (`game/src/adapters/interaction/godot_puzzle_orchestrator.gd`).
- [x] **T4**: Añadir pruebas unitarias de apilamiento en borde sin centrado, colisión lateral y colisión con `PushableBoxCore` en `game/tests/unit/test_lift_and_carry.gd`.
- [x] **T5**: Ejecutar `.\test.cmd` y verificar que todas las pruebas pasen sin regresiones.
