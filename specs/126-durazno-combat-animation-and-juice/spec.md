# Especificación: Mejora de Animaciones de Combate y Game Feel (Juice) de Durazno

- **ID**: `126-durazno-combat-animation-and-juice`
- **Estado**: Completado
- **Fecha**: 2026-11-29

## 1. Objetivo y Resumen
Elevar la fluidez, expresividad y contundencia (*Game Feel / Juice*) del combate cuerpo a cuerpo de **Durazno** (y del controlador universal de personaje) corrigiendo las rigideces detectadas en la auditoría de animación Mixamo/procedural, añadiendo *squash & stretch* en ataques, *hitstop* con micro-shake y *hit flash* al conectar golpes, cancelación de *recovery* con salto en el *Finisher*, unificación de *Camera Shake* por trauma y *hooks* de audio con variación de pitch.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Corrección de `JUMP_ATTACK` y Recuperación en Rig Mixamo)**:
  - Durante `STATE_JUMP_ATTACK` sin clip nativo, el adaptador visual debe aplicar los overrides de rotación a los huesos de brazo del `Skeleton3D` Mixamo (`_apply_mixamo_arm_bone_overrides`) y renderizar la estela dinámica `SwordRibbonTrailMesh` durante la fase de descenso.
  - Al finalizar cualquier ataque hacia `STATE_IDLE` sin clip nativo, la interpolación inercial `_is_recovering` (`0.0833s`) debe ejecutarse también cuando existe `_right_hand_bone_attachment`, evitando el *snap* brusco de brazos y espada.
- **RN-02 (Torsión de Columna y Squash & Stretch Procedural en Ataques)**:
  - El override procedural de combate debe rotar también los huesos de columna (`mixamorig_Spine` / `mixamorig_Spine1`) acompañando `torso_rad` del `AttackPoseProfile` en lugar de depender únicamente de inclinar el bloque raíz, manteniendo compatibilidad 1:1 con los `.tres` existentes.
  - Los ataques (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`) deben aplicar *squash & stretch* en `VisualPivot.scale` (compresión breve en anticipación/wind-up y extensión/aplastamiento en impacto/finisher) con parámetros `@export` editables en el Inspector y guardas `is_inside_tree()`.
- **RN-03 (Cancelación de Recovery de `ATTACK_3` con Salto y Jump Buffer)**:
  - `MeleeCombatCore` debe permitir cancelar la fase final de *recovery* de `ATTACK_3` (`attack_3_jump_cancel_frame`, últimos `8-10` frames antes de `attack_3_total_frames`) mediante input de salto `[B]`.
  - Si `[B]` se pulsa dentro de una ventana de *jump buffer* (`6` frames) previa a `attack_3_jump_cancel_frame` o al aterrizar, el salto se ejecutará automáticamente en el primer frame válido.
- **RN-04 (Hitstop con Micro-Shake, Hit Flash y Camera Trauma en `hit_confirmed`)**:
  - El *hitstop* en `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK` y `JUMP_ATTACK` se activa únicamente al confirmar impacto contra un objetivo (`hit_confirmed`), excepto el *slam* al suelo de `ATTACK_3` y `JUMP_ATTACK` que conserva su onda de choque y pulso de cámara.
  - Durante `is_hitstopped == true`, el `VisualPivot` / modelo aplica un micro-shake lateral (`±0.025m`) sin avanzar el reloj de animación.
  - Al conectar un golpe, el objetivo (y opcionalmente destello breve en el arma/impacto) dispara `damage_flash` en shader (`retro_nds.gdshader` y `painterly_character.gdshader`) por `2-4` frames, y la cámara recibe un pulso de trauma unificado a través de `follow_camera` (eliminando `Tween`s ad-hoc sobre `cam.h_offset/v_offset`).
- **RN-05 (Hooks de Audio/SFX con Variación de Pitch)**:
  - `GodotCharacterVisualAdapter` / `GodotPlayerController` expondrán `@export` opcionales de `AudioStream` (`sfx_swing_light`, `sfx_swing_heavy`, `sfx_hit_impact`, `sfx_charge_ready`) y un rango de pitch (`0.92 - 1.08`).
  - Si no hay `AudioStream` asignado, los hooks serán no-op seguros sin errores ni warnings en runtime o headless.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Ataque Aéreo (`JUMP_ATTACK`) en Durazno Mixamo
- **Dado** que Durazno usa el rig Mixamo sin clip `Durazno_Jump_Attack` nativo
- **Cuando** entra en `STATE_JUMP_ATTACK` en el aire
- **Entonces** los huesos de brazo Mixamo aplican la pose de descenso y `SwordRibbonTrailMesh` muestra la estela de tajo.

### Escenario 2: Recuperación Suave tras Combo
- **Dado** que Durazno termina `ATTACK_1` con `_right_hand_bone_attachment` activo y sin pulsar `[A]`
- **Cuando** pasa a `STATE_IDLE`
- **Entonces** `_is_recovering` permanece activo durante `0.0833s` interpolando los huesos de brazo y columna suavemente hacia reposo.

### Escenario 3: Cancelación de `ATTACK_3` con Salto `[B]` y Buffer
- **Dado** que Durazno está en `STATE_ATTACK_3` en el frame `30` (`>= attack_3_jump_cancel_frame`) o pulsó `[B]` dentro de los últimos `6` frames previos
- **Cuando** `MeleeCombatCore` evalúa el tick
- **Entonces** libera el `attack_lock` y permite ejecutar el salto en ese mismo tick.

### Escenario 4: Hit-Confirm con Micro-Shake, Flash y Trauma de Cámara
- **Dado** que un ataque de Durazno impacta contra un objetivo válido
- **Cuando** se activa `hitstop_frames_remaining > 0`
- **Entonces** el `VisualPivot` vibra lateralmente durante el freeze, el shader del objetivo activa `damage_flash = 1.0` brevemente y `follow_camera` recibe el pulso de trauma unificado.

### Escenario 5: Swing al Aire sin Hitstop ni Trauma en `ATTACK_1/2`
- **Dado** que Durazno ejecuta `ATTACK_1` o `ATTACK_2` sin impactar ningún objetivo
- **Cuando** transcurre la ventana activa
- **Entonces** no se dispara hitstop ni trauma de cámara, manteniendo el combo ágil y limpio.

## 4. Casos Borde y Manejo de Errores
- **Ejecución Headless (`.\test.cmd`)**: Todos los `Tween` de *squash & stretch*, *damage_flash* y `AudioStreamPlayer` deben verificar `is_inside_tree()` y existencia de streams/materiales antes de ejecutarse.
- **Esqueletos sin `mixamorig_Spine`**: Si el modelo activo (ej. Kenney o fallback) no posee huesos de columna Mixamo, el override de columna debe omitirse silenciosamente sin errores.
- **Múltiples hits en el mismo frame**: El `Tween` de *squash & stretch* y *hit flash* debe matar cualquier tween previo activo (`kill()`) para no pelearse en golpes rápidos.

## 5. Fuera de Alcance (Out of Scope)
- Creación o re-exportación de nuevos archivos `.fbx` en Blender.
- Grabación o generación de archivos `.wav`/`.ogg` definitivos (solo hooks y reproducción segura si se asignan en Inspector).
