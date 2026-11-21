# Tareas de Implementación: Condicionamiento del Anillo de Carga a Debug Hitbox

- **Spec ID**: `specs/55-charge-indicator-hitbox-guard`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: En `game/src/adapters/godot_character_visual_adapter.gd`, condicionar el bloque `CharacterVisualConfig.STATE_CHARGING` con `if show_hitbox:`.
- [x] **T02**: Crear la suite de pruebas `game/tests/unit/test_charge_attack_hitbox_guard.gd` validando el comportamiento con `show_debug_hitbox = false` y `true`.
- [x] **T03**: Ejecutar `.\test.cmd` y confirmar que todos los tests pasen exitosamente.
- [x] **T04**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md`.
