# Plan Técnico: Cinemática Sword-First de Combate y Escala de Espada

- **Spec Asociada**: `specs/128-sword-first-combat-kinematics-and-scale/spec.md`
- **Fecha**: 2026-11-29

## 1. Arquitectura y Diseño de Solución
1. **Escala de Espada**:
   - Actualizar `game/assets/resources/combat/executioner_sword_profile.tres` con `grip_local_scale = Vector3(0.0036, 0.0036, 0.0036)`.
   - Actualizar `blade_tip_length = 1.12` en `CharacterVisualConfig` y `WeaponGripProfile.blade_tip_local = Vector3(0.0, 0.35, 1.12)`.
2. **Cinemática Sword-First (`CombatMotionCurves` + `GodotCharacterVisualAdapter`)**:
   - En `CombatMotionCurves` (`game/src/core/combat_motion_curves.gd`): Añadir función pura `evaluate_sword_target_basis(state_name: String, normalized_t: float) -> Basis` que devuelve la orientación exacta deseada de la espada en espacio local de `CharacterRoot` para `ATTACK_1` (horizontal D->I), `ATTACK_2` (horizontal I->D), `ATTACK_3` (vertical sagital), `CHARGE_ATTACK` (horizontal 360°) y `JUMP_ATTACK` (descenso sagital).
   - En `GodotCharacterVisualAdapter`:
     - Detectar `mixamorig_RightForeArm` y `mixamorig_LeftForeArm` en `_mixamo_skeleton`, guardando sus cuaterniones de reposo.
     - Aplicar flexión/extensión de codo junto a hombro y columna (`Spine`/`Spine1`) durante el tajo.
     - Calcular `_align_sword_pivot_to_character_basis(target_basis: Basis)` compensando la rotación actual del hueso `mixamorig_RightHand` (`get_bone_global_pose`) para que `_sword_pivot` apunte exactamente según `target_basis` en espacio de `CharacterRoot`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/resources/combat/executioner_sword_profile.tres` | Modificar | Subir `grip_local_scale` a `0.0036` |
| `game/src/core/character_visual_config.gd` | Modificar | Ajustar `blade_tip_length` a `1.12` |
| `game/src/core/combat/weapon_grip_profile.gd` | Modificar | Ajustar `blade_tip_local` proporcionalmente |
| `game/src/core/combat_motion_curves.gd` | Modificar | Añadir `evaluate_sword_target_basis()` pura |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Codo Mixamo (`RightForeArm`) y alineación Sword-First de `_sword_pivot` |
| `game/tests/unit/test_sword_first_combat_kinematics.gd` | Crear | Pruebas unitarias de RN-01..RN-03 |
| `docs/contexto_proyecto.md` | Modificar | Registrar Spec 128 en Matriz Canónica e Historial |
