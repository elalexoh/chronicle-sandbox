# Tareas: Cinemática de Arco Completo de Brazo en Espacio del Personaje

- **Spec**: `specs/129-character-space-arm-arc-kinematics/spec.md`
- **Plan**: `specs/129-character-space-arm-arc-kinematics/plan.md`

## Tareas
- [x] **T01**: Añadir `evaluate_arm_target_direction()` y `evaluate_torso_target_euler()` en `game/src/core/combat_motion_curves.gd`.
- [x] **T02**: Pausar `_anim_player` durante ataques terrestres procedurales en `_apply_gltf_animation()` de `godot_character_visual_adapter.gd`.
- [x] **T03**: Implementar `_aim_mixamo_right_arm_in_character_space()` y conectarlo en `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK` y `JUMP_ATTACK`.
- [x] **T04**: Crear `game/tests/unit/test_character_space_arm_arc.gd`.
- [x] **T05**: Ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md`.
