# Tareas: Cinemática Sword-First de Combate y Escala de Espada

- **Spec**: `specs/128-sword-first-combat-kinematics-and-scale/spec.md`
- **Plan**: `specs/128-sword-first-combat-kinematics-and-scale/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Escala de Espada y Curvas Puras Sword-First
- [x] **T01**: Actualizar `grip_local_scale` en `game/assets/resources/combat/executioner_sword_profile.tres`, `blade_tip_length` en `character_visual_config.gd` y `blade_tip_local` en `weapon_grip_profile.gd` (RN-01).
- [x] **T02**: Implementar `evaluate_sword_target_basis(state_name: String, normalized_t: float) -> Basis` en `game/src/core/combat_motion_curves.gd` (RN-02).

## Fase 2: Cadena Codo/Hombro/Cuerpo y Alineación Sword-First en Adaptador
- [x] **T03**: Detectar e interpolar `mixamorig_RightForeArm` / `mixamorig_LeftForeArm` en `game/src/adapters/godot_character_visual_adapter.gd` (RN-03).
- [x] **T04**: Implementar `_align_sword_pivot_to_character_basis(target_basis: Basis)` y aplicarlo en `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK` y `JUMP_ATTACK` (RN-02, RN-03).

## Fase 3: Pruebas Unitarias y Documentación
- [x] **T05**: Crear `game/tests/unit/test_sword_first_combat_kinematics.gd` cubriendo RN-01..RN-03.
- [x] **T06**: Ejecutar `.\test.cmd` verificando 100% de tests en verde y actualizar `docs/contexto_proyecto.md`.
