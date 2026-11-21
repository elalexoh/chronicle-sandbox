# Plan Técnico: Corrección de Inversión de Espada y Orientación del After-Image en Golpes Verticales

- **Spec ID**: `specs/53-finisher-vertical-arc-and-wrist-inversion-fix`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Diseño Técnico

```mermaid
graph TD
    A["CombatMotionCurves.calculate_whip_curve(t3)"] --> B["_apply_combat_weapon_and_slash_pose"]
    B --> C["_right_arm_node.rotation.x: [-1.45, 0.22] rad (Overhead -> Front Chop)"]
    B --> D["_sword_pivot.rotation.x: [-0.15, 0.25] rad (Skyward -> Ground Pointing)"]
    B --> E["_sword_pivot.rotation.z: [+0.45, +0.75] rad (Socket Roll Compensation)"]
    B --> F["_slash_arc_mesh.rotation = Vector3(0, 0, deg_to_rad(-90.0)) (Top-to-Bottom Sagittal)"]
    C & D & E --> G["Vector de Espada: Z >= 0.0 (Sin inversión hacia atrás)"]
    F & G --> H["Paridad Visual 1:1 Hoja y After-Image"]
```

---

## 2. Archivos Afectados

1. **`game/src/adapters/godot_character_visual_adapter.gd`**:
   - En `STATE_ATTACK_3`:
     - Cambiar `_right_arm_node.rotation.x = clampf(lerpf(-1.45, 0.22, w3), -1.65, 0.22)`.
     - Cambiar `_sword_pivot.rotation.x = clampf(lerpf(-0.15, 0.25, w3), -0.25, 0.25)`.
     - Cambiar `_slash_arc_mesh.rotation = Vector3(0.0, 0.0, deg_to_rad(-90.0))`.
   - En `STATE_JUMP_ATTACK`:
     - Cambiar `_slash_arc_mesh.rotation = Vector3(0.0, 0.0, deg_to_rad(-90.0))`.
2. **`game/tests/unit/test_attack_3_vertical_chop_alignment.gd`**:
   - Actualizar la comprobación de la estela a $Z = -90^\circ$ y añadir verificación de que el vector de la espada nunca apunta hacia atrás ($Z \ge 0.0$).
3. **`game/tests/unit/test_jump_attack_slash_arc.gd`**:
   - Actualizar la rotación de estela a $Z = -90^\circ$.
4. **`game/tests/unit/test_combat_animation_sync.gd`**:
   - Actualizar el umbral de preparación de brazo en `test_procedural_overhead_chop_attack_3` para verificar `arm_x_prep < -0.8` (rango overhead anatómico).

---

## 3. Estrategia de Verificación

- Ejecutar `.\test.cmd` para asegurar que todas las pruebas pasen al 100% en verde.
