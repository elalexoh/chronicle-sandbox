# Plan Técnico: Cinemática de Arco Completo de Brazo en Espacio del Personaje

- **Spec Asociada**: `specs/129-character-space-arm-arc-kinematics/spec.md`
- **Fecha**: 2026-11-29

## 1. Archivos a Modificar / Crear
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat_motion_curves.gd` | Modificar | Añadir `evaluate_arm_target_direction()` y `evaluate_torso_target_euler()` |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Pausar `_anim_player` en ataques procedurales y orientar `RightArm` analíticamente en espacio de `CharacterRoot` |
| `game/tests/unit/test_character_space_arm_arc.gd` | Crear | Validar RN-01..RN-03 |
| `docs/contexto_proyecto.md` | Modificar | Registrar Spec 129 |
