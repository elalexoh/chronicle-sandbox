# Especificación: Cinemática de Arco Completo de Brazo en Espacio del Personaje

- **ID**: `129-character-space-arm-arc-kinematics`
- **Estado**: Completado
- **Fecha**: 2026-11-29

## 1. Objetivo y Resumen
Garantizar que el brazo de Durazno (`mixamorig_RightArm`, `mixamorig_RightForeArm` y `Spine`) recorra visiblemente todo el arco horizontal (`ATTACK_1`, `ATTACK_2`, `CHARGE_ATTACK`) y vertical (`ATTACK_3`, `JUMP_ATTACK`) en sincronía con la espada, evitando que `Durazno_Idle` en `AnimationPlayer` sobrescriba las poses durante `_process()` y reemplazando los ángulos Euler locales por orientación analítica en espacio de `CharacterRoot`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Bloqueo de Sobrescritura de `AnimationPlayer` en Ataques Procedurales)**:
  - Cuando `is_attack_state and not _has_native_attack_anim(state_name)` en ataques terrestres, el adaptador fija la pose base de piernas/cadera de `Durazno_Idle` (`seek(0.0, true)`) y **pausa** `_anim_player.pause()` durante el ataque para impedir que `_process()` sobrescriba `RightArm`, `RightForeArm` y `Spine`.
- **RN-02 (Orientación Analítica de Brazo en Espacio de `CharacterRoot`)**:
  - `CombatMotionCurves.evaluate_arm_target_direction(state_name, normalized_t)` calcula el vector dirección objetivo del brazo en espacio del personaje (arco horizontal de `~150°` a altura de pecho en `ATTACK_1`/`2`, y arco vertical desde arriba de la cabeza hasta abajo en `ATTACK_3`).
  - `GodotCharacterVisualAdapter` orienta `mixamorig_RightArm` mediante cuaternión `Quaternion(cur_dir, desired_dir)` en espacio del padre del hueso, logrando recorrido completo sin bloqueo por ejes locales Mixamo.
- **RN-03 (Acompañamiento de Torso y Codo)**:
  - `Spine`/`Spine1` rotan siguiendo el ángulo de barrido (`yaw` en `ATTACK_1/2`, `pitch` en `ATTACK_3`), y `RightForeArm` flexiona en anticipación y se extiende en el impacto.

## 3. Criterios de Aceptación
- Con `AnimationPlayer` pausado en `ATTACK_1`, `mixamorig_RightArm` cambia su dirección global de derecha (`t=0.0`) a izquierda (`t=0.6`).
- En `ATTACK_3`, `mixamorig_RightArm` apunta hacia arriba en anticipación (`t=0.10`) y hacia adelante/abajo en impacto (`t=0.55`).
- `.\test.cmd` pasa al 100%.
