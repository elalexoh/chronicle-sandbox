# Tareas de Implementación: Realineación Sagital del After Image en Ataque Aéreo

- **Spec ID**: `specs/51-aerial-attack-slash-arc-realignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: Reorientar en `GodotCharacterVisualAdapter.apply_animation_state` (`STATE_JUMP_ATTACK`) el arco `_slash_arc_mesh` al plano sagital vertical ($Z = 90^\circ$, $X = 0^\circ$), adelantar su posición a $(0.0, 0.65, 0.45)$ y asegurar visibilidad nula durante hangtime.
- [x] **T02**: Crear la suite de pruebas `test_jump_attack_slash_arc.gd` y verificar con `.\test.cmd`.
- [x] **T03**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` registrando la especificación 51 completada.
