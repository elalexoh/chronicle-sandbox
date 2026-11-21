# Plan Técnico: Realineación Sagital del After Image en Ataque Aéreo

- **Spec ID**: `specs/51-aerial-attack-slash-arc-realignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Módulos Afectados

- **`game/src/adapters/godot_character_visual_adapter.gd`**:
  - En `_apply_combat_weapon_and_slash_pose` bajo `STATE_JUMP_ATTACK`:
    - Reemplazar la rotación transversal $X = -90^\circ$ por la rotación sagital vertical $Z = 90^\circ$ (`Vector3(0.0, 0.0, deg_to_rad(90.0))`).
    - Adelantar la posición del arco hacia la trayectoria de la hoja: de `(0.0, 0.60, 0.30)` a `(0.0, 0.65, 0.45)`.
    - Asegurar que durante $tj < \text{hangtime\_ratio}$ el arco permanezca explícitamente invisible (`visible = false`).
    - Modular el desvanecimiento con una curva suave de arco activo durante la fase de descenso.
- **`game/tests/unit/test_jump_attack_slash_arc.gd`**:
  - Suite de pruebas unitarias que valida:
    1. En $tj < 0.18$ (hangtime), `_slash_arc_mesh.visible == false`.
    2. En $tj \ge 0.18$ (picada), `_slash_arc_mesh.visible == true`, rotación $Z \approx 90^\circ$, rotación $X \approx 0^\circ$ y posición $Z \ge 0.40\text{m}$.

---

## 2. Estrategia de Verificación y Clean CLI

- Ejecutar `.\test.cmd` para verificar la nueva suite y certificar 250+ tests en verde sin regresiones.
