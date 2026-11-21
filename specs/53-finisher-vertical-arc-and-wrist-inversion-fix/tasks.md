# Tareas de Implementación: Corrección de Inversión de Espada y Orientación del After-Image en Golpes Verticales

- **Spec ID**: `specs/53-finisher-vertical-arc-and-wrist-inversion-fix`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: En `godot_character_visual_adapter.gd`, corregir en `STATE_ATTACK_3` y `STATE_JUMP_ATTACK` la rotación de `_slash_arc_mesh` a $\text{deg\_to\_rad}(-90.0)$, y calibrar `_right_arm_node.rotation.x` en $[-1.35, 0.22]$ y `_sword_pivot.rotation.x` en $[-0.05, 0.25]$ para eliminar la inversión hacia atrás de la muñeca.
- [x] **T02**: Actualizar las suites de pruebas unitarias (`test_attack_3_vertical_chop_alignment.gd`, `test_jump_attack_slash_arc.gd`, `test_sword_slash_trail.gd`) y verificar con `.\test.cmd`.
- [x] **T03**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` registrando la especificación 53 completada.
