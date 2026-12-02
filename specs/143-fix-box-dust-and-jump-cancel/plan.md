# Plan Técnico: Corrección de Polvo en Caja Empujable y `jump_velocity_fx32`

## 1. Archivos Afectados
- `game/src/core/interaction/pushable_box_core.gd`: Añadir `clear_moving() -> void`.
- `game/src/adapters/interaction/godot_push_box_orchestrator.gd`: Llamar `core.clear_moving()` cuando `not is_this_active`.
- `game/src/adapters/interaction/godot_pushable_box.gd`: Añadir `_land_dust_timer_sec` para que `trigger_land_feedback()` emita polvo temporalmente y `sync_from_core()` controle `_dust_particles.emitting = dust_particles_enabled and (_core.is_moving() or _land_dust_timer_sec > 0.0)`.
- `game/src/adapters/godot_player_controller.gd`: Cambiar `PlayerLocomotionConfig.fx32_per_frame_to_mps(_locomotion_config.jump_velocity_fx32)` por `_locomotion_config.jump_velocity`.
- `game/tests/unit/test_bestiary_and_push_boxes.gd`: Añadir test de limpieza de `_is_moving` y apagado de `_dust_particles.emitting`.
- `game/tests/unit/test_durazno_combat_juice_and_animations.gd`: Añadir test de `step_physics()` con *jump-cancel* sin error de `jump_velocity_fx32`.
