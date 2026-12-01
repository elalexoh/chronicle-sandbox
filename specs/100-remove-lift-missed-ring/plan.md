# Plan Técnico: Eliminar Feedback Visual en Lift Missed (`100-remove-lift-missed-ring`)

## 1. Archivos Afectados
- `game/src/adapters/godot_combat_arena_adapter.gd`: Vaciar la implementación visual de `handle_lift_missed(_world_position: Vector3, _facing_rad: float) -> void` para que no cree `LiftReachPulse`, no agregue entradas a `_spell_bursts`, ni genere `_spawn_floating_text`.
- `game/tests/unit/test_lift_and_carry.gd`: Añadir test unitario que verifique que `GodotCombatArenaAdapter.handle_lift_missed(...)` no crea nodos `LiftReachPulse` ni textos flotantes en `_arena_root`.

## 2. Estrategia de Verificación
- Ejecutar `.\test.cmd` tras la edición y confirmar 0 fallos y 0 fugas de memoria.
