# Tareas de Implementación: Alineación Sagital y Corrección de Ángulo del 3er Golpe (Finisher Vertical)

- **Spec ID**: `specs/52-finisher-attack-3-vertical-chop-alignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: Ajustar en `GodotCharacterVisualAdapter._apply_combat_weapon_and_slash_pose` (`STATE_ATTACK_3`) las rotaciones de `_right_arm_node`, `_sword_pivot` (compensación de $Z$), `_left_arm_node` (guardia atlética 1-mano) y moderación de `_character_root.rotation.x`.
- [x] **T02**: Crear la suite de pruebas `game/tests/unit/test_attack_3_vertical_chop_alignment.gd` y verificar con `.\test.cmd`.
- [x] **T03**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` con la especificación 52 completada.
