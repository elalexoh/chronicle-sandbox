# Tareas: Precisión del 3er Golpe y Pasos Dinámicos del Combo

- **Spec**: `specs/103-combo-step-precision-and-footwork/spec.md`
- **Plan**: `specs/103-combo-step-precision-and-footwork/plan.md`
- **Estado**: En Progreso

## Lista de Tareas
- [x] **T01**: Recalibrar `attack_1/2/3_step_frames` y `attack_1/2/3_step_fx32` (`~0.25 / 0.45 / 0.75 m`) y añadir `anti_overshoot_stop_range` / `anti_overshoot_cone_dot` en `game/src/core/combat/melee_combat_config.gd`.
- [x] **T02**: Implementar `should_brake_step_for_targets()` y parámetro `brake_for_target` en `get_step_forward_velocity()` dentro de `game/src/core/combat/melee_combat_core.gd`.
- [x] **T03**: Exponer `get_living_target_positions() -> Array[Vector3]` en `game/src/adapters/godot_combat_arena_adapter.gd` y conectar el frenado anti-overshoot + `@export` en `game/src/adapters/godot_player_controller.gd`.
- [x] **T04**: Animar los pasos reales hacia adelante en Blender para `Durazno_Attack_1`, `Durazno_Attack_2` y `Durazno_Attack_3` (verificando con `look` y alturas de pies) y re-exportar `game/assets/models/characters/durazno/durazno_animations.fbx`.
- [x] **T05**: Crear `game/tests/unit/test_combo_step_precision.gd` con pruebas unitarias de distancias y frenado anti-overshoot.
- [x] **T06**: Ejecutar `.\test.cmd` completo para validar que toda la suite pase (sin regresiones) y actualizar `docs/contexto_proyecto.md`.
