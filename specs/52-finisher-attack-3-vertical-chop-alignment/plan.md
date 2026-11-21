# Plan Técnico: Alineación Sagital y Corrección de Ángulo del 3er Golpe (Finisher Vertical)

- **Spec ID**: `specs/52-finisher-attack-3-vertical-chop-alignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura y Enfoque

El problema radica en la acumulación de transformaciones entre el rig de Kenney (`_right_arm_node`), el socket de la mano (`_right_hand_socket` con roll de $-45^\circ$) y el pivote de la espada (`_sword_pivot`), sumado a una pose del brazo izquierdo y del torso que desequilibraban la anatomía del personaje.

```mermaid
graph TD
    A["CombatMotionCurves.calculate_whip_curve(t3)"] --> B["_apply_combat_weapon_and_slash_pose"]
    B --> C["_character_root.rotation.x (Clamped <= 0.12 rad)"]
    B --> D["_right_arm_node (Sagital descent + center convergence)"]
    B --> E["_sword_pivot (Z-rotation compensation +45° / Sagital vertical)"]
    B --> F["_left_arm_node (Athletic balance / 1-Hand stance)"]
    D & E --> G["Trayectoria Vertical Recta (X ≈ 0.0)"]
    G --> H["Alineación 1:1 con _slash_arc_mesh"]
```

---

## 2. Archivos Modificados y Creados

1. **`game/src/adapters/godot_character_visual_adapter.gd`**:
   - Ajustar las curvas y rotaciones angulares en `CharacterVisualConfig.STATE_ATTACK_3`:
     - Moderar la inclinación de `_character_root.rotation.x` a un máximo de $0.12\text{ rad}$ (aprox. $6.8^\circ$) para evitar que los pies se eleven.
     - En `_right_arm_node`, coordinar $X, Y, Z$ para bajar el brazo derecho desde la vertical superior hacia el centro sagital frontal del pecho.
     - En `_sword_pivot`, aplicar compensación en $Z$ (alcanzando $\approx +0.70\text{ rad}$) para contrarrestar el roll de $-45^\circ$ del socket de Kenney, logrando que el filo corte estrictamente vertical hacia abajo sin torsión diagonal.
     - En `_left_arm_node`, configurar una pose atlética de apoyo y balance con una sola mano (codo retrasado y flexionado), eliminando el agarre a dos manos ficticio.
2. **`game/tests/unit/test_attack_3_vertical_chop_alignment.gd`**:
   - Test unitario que valida:
     - La orientación y alineación sagital del brazo derecho y pivote de espada en $t_3 \in [0.0, 1.0]$.
     - La compensación positiva en $Z$ de `_sword_pivot` para contrarrestar el socket.
     - La moderación del pitch de `_character_root` ($\le 0.15\text{ rad}$).
     - La postura desacoplada del brazo izquierdo (no simétrica en espejo a dos manos).

---

## 3. Estrategia de Pruebas y Verificación

- Ejecución en modo headless con `.\test.cmd`.
- Garantizar que los 249 tests existentes sigan pasando al 100% y que los nuevos tests alcancen 250+.
