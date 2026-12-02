# Especificación: Cinemática Sword-First de Combate y Escala de Espada

- **ID**: `128-sword-first-combat-kinematics-and-scale`
- **Estado**: Completado
- **Fecha**: 2026-11-29

## 1. Objetivo y Resumen
Corregir la proporción visual de la espada de Durazno (`executioner_sword_profile.tres`) y reemplazar la orientación pasiva de la espada por una **cinemática Sword-First**: la trayectoria de la hoja define planos estrictamente horizontales (`ATTACK_1`, `ATTACK_2`, `CHARGE_ATTACK`) y verticales (`ATTACK_3`, `JUMP_ATTACK`) en el espacio del personaje, mientras el cuerpo (`Spine`/`Spine1`), hombro (`RightArm`), codo (`RightForeArm`) y muñeca (`RightHand` / `_sword_pivot`) se ajustan para seguir la espada de forma natural.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Escala Heroica de Espada y Estela Proporcional)**:
  - `executioner_sword_profile.tres` actualiza `grip_local_scale` a `Vector3(0.0036, 0.0036, 0.0036)` (~60% mayor que `0.0022`).
  - `blade_tip_length` / `blade_tip_local` se ajusta proporcionalmente (`1.12 m`) para que `SwordRibbonTrailMesh` cubra desde la base hasta la punta real de la hoja.
- **RN-02 (Planos Puros de Espada en Espacio del Personaje)**:
  - `ATTACK_1` y `ATTACK_2`: La hoja barre un arco horizontal limpio en el plano XZ frente a Durazno (`yaw` de `-72° -> +78°` en `ATTACK_1` y `+78° -> -78°` en `ATTACK_2`, con inclinación máxima `<= 8°`).
  - `ATTACK_3`: La hoja barre un arco vertical sagital limpio en el plano YZ (`pitch` de `-110°` sobre la cabeza hasta `+22°` al frente, `yaw ≈ 0°`).
  - `CHARGE_ATTACK`: La hoja se mantiene estrictamente horizontal (`pitch ≈ 0°`) apuntando radialmente hacia afuera durante el giro 360°.
  - `JUMP_ATTACK`: La hoja apunta en el plano sagital vertical durante el descenso.
- **RN-03 (Cadena Cuerpo -> Hombro -> Codo -> Muñeca siguiendo la Espada)**:
  - `GodotCharacterVisualAdapter` detecta también `mixamorig_RightForeArm` (codo) y `mixamorig_RightHand` (muñeca) en `_mixamo_skeleton`, aplicando flexión/extensión de codo y acompañamiento de torso/hombro.
  - La orientación final de `_sword_pivot` compensa la rotación global acumulada del hueso `mixamorig_RightHand` para garantizar que la hoja respete el plano objetivo en `CharacterRoot` sin desviaciones por el *rest pose* de Mixamo.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Escala de Espada y Punta de Estela
- **Dado** `executioner_sword_profile.tres` cargado en `GodotCharacterVisualAdapter`
- **Cuando** se instancia el arma en Durazno
- **Entonces** `grip_local_scale` es `(0.0036, 0.0036, 0.0036)` y `blade_tip_length` cubre la hoja ampliada.

### Escenario 2: Cortes Horizontales Limpios (`ATTACK_1` y `ATTACK_2`)
- **Dado** Durazno en `STATE_ATTACK_1` o `STATE_ATTACK_2` en el instante de impacto (`t ≈ 0.35`)
- **Cuando** se evalúa la dirección de la hoja en el espacio de `CharacterRoot`
- **Entonces** la componente vertical `Y` de la dirección de la hoja es mínima (`abs(dir.y) < 0.20`), manteniendo un barrido horizontal limpio.

### Escenario 3: Corte Vertical Limpio (`ATTACK_3`)
- **Dado** Durazno en `STATE_ATTACK_3`
- **Cuando** transcurre desde anticipación (`t ≈ 0.15`) hasta impacto (`t ≈ 0.45`)
- **Entonces** la hoja pasa de apuntar hacia arriba (`dir.y > 0.5`) a apuntar hacia adelante/abajo (`dir.z > 0.5`) con mínima desviación lateral (`abs(dir.x) < 0.20`).

## 4. Casos Borde y Manejo de Errores
- **Esqueletos sin `RightForeArm`**: Si el rig activo no posee antebrazo (ej. fallback procedural), el cálculo omite el codo silenciosamente y mantiene la alineación de `_sword_pivot`.
- **Tests existentes**: Mantener compatibilidad con `test_attack_3_vertical_chop_alignment.gd` y `test_combo_attack_pose_and_trail_sync.gd`.

## 5. Fuera de Alcance (Out of Scope)
- Modificar el archivo `.gltf` de la espada `1C.WEP.gltf` en Blender.
