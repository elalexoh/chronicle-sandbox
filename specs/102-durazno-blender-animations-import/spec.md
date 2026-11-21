# Especificación: Importación de Animaciones Híbridas de Durazno desde Blender a Godot

- **ID**: `102-durazno-blender-animations-import`
- **Estado**: Completado
- **Fecha**: 2026-11-20

## 1. Objetivo y Resumen
Exportar desde Blender las 13 animaciones procedurales creadas sobre el esqueleto de Durazno hacia `game/assets/models/characters/durazno/durazno_animations.fbx` y fusionarlas en el `AnimationPlayer` de `GodotCharacterVisualAdapter` (conservando `Durazno_Idle`, `Durazno_Walking` y `Durazno_Jump` actuales), manteniendo la estela de espada, el disco de giro 360° y la esfera blanca con líneas cinéticas en la mano.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Exportación `.glb` de Animaciones)**: Exportar desde Blender las 13 Actions (`Durazno_Run`, `Durazno_Attack_1`, `Durazno_Attack_2`, `Durazno_Attack_3`, `Durazno_Jump_Attack`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack`, `Durazno_Casting_Stance`, `Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death`) en `game/assets/models/characters/durazno/durazno_animations.fbx` (sin sobreescribir `Durazno_Idle` ni `Durazno_Walking`).
- **RN-02 (Fusión de Clips en `GodotCharacterVisualAdapter`)**: `CharacterVisualConfig` expone `durazno_animations_path` (`res://assets/models/characters/durazno/durazno_animations.fbx`) y `GodotCharacterVisualAdapter` importa esos clips en la librería principal del `AnimationPlayer` al construir un rig de Durazno.
- **RN-03 (Mapeo de Estados y Loop)**:
  - `_resolve_clip_name` prioriza `Durazno_Run` para `STATE_RUN`, `Durazno_Attack_1/2/3` para combos, `Durazno_Jump_Attack` para ataque aéreo, `Durazno_Charge_Stance` para `STATE_CHARGING`/`STATE_CHARGE_READY`, `Durazno_Charge_Attack` para `STATE_CHARGE_ATTACK`, y `Durazno_Casting_Stance` para `STATE_CASTING_STANCE`.
  - Clips cíclicos (`Durazno_Run`, `Durazno_Charge_Stance`, `Durazno_Casting_Stance`, `Durazno_Lift_Carry_Idle`) se configuran con `LOOP_LINEAR`.
  - Clips de ataque/reacción (`Durazno_Attack_*`, `Durazno_Jump_Attack`, `Durazno_Charge_Attack`, `Durazno_Cast_Release`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death`) se configuran con `LOOP_NONE`.
- **RN-04 (Preservación de VFX y Anclaje al Suelo)**:
  - Cuando Durazno reproduce clips nativos de combate/carga (`has_native_anim = true`), el sistema conserva la estela de espada (`_update_combo_sword_trail_and_arc`), el disco de giro (`_spin_disc_mesh`), la esfera blanca + líneas cinéticas en `_right_hand_socket` (`_apply_charge_stance_and_vfx`) y el seguimiento de la mano al hueso `mixamorig_RightHand` (`_sync_mixamo_hand_socket_to_skeleton(false)` cuando usa animación esquelética).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Carga y fusión de clips de `durazno_animations.fbx`
- **Dado** un `GodotCharacterVisualAdapter` configurado con el modelo de Durazno
- **Cuando** se construye el rig
- **Entonces** el `AnimationPlayer` contiene los clips `Durazno_Run`, `Durazno_Attack_1`, `Durazno_Attack_2`, `Durazno_Attack_3`, `Durazno_Jump_Attack`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack`, `Durazno_Casting_Stance`, `Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt` y `Durazno_Death`, además de `Durazno_Idle`, `Durazno_Walking` y `Durazno_Jump`.

### Escenario 2: Reproducción de combate/carga con VFX activos
- **Dado** Durazno en `STATE_CHARGING` o `STATE_ATTACK_1`
- **Cuando** se actualiza el estado visual
- **Entonces** `_resolve_clip_name` devuelve `Durazno_Charge_Stance` / `Durazno_Attack_1`, y los VFX (esfera + líneas en la mano durante carga, estela de espada durante ataque) siguen activos.

## 4. Casos Borde y Manejo de Errores
- Si `durazno_animations.fbx` no existe o falla su carga en modo headless sin caché, debe hacer fallback limpio sin lanzar errores ni romper `Durazno_Idle`/`Durazno_Walking`.

## 5. Fuera de Alcance (Out of Scope)
- Conectar `Durazno_Hurt`, `Durazno_Death` o `Durazno_Lift_*` a nuevos estados de `CharacterVisualCore` (se importan y dejan listos en el `AnimationPlayer` para su uso inmediato en Showroom y futuras specs de gameplay).
