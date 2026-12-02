# Plan Técnico: Aislamiento Completo entre Stages y Limpieza de Drops/Estado al Cambiar de Stage

- **Spec Asociada**: `specs/148-stage-isolation-and-loot-cleanup/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
1. **`LootSystemCore` (`game/src/core/loot/loot_system_core.gd`)**:
   - Añadir `func clear_active_drops() -> void` que limpia `_active_drops.clear()`.
2. **`GodotCombatArenaAdapter` (`game/src/adapters/godot_combat_arena_adapter.gd`)**:
   - En `setup_targets_from_config()`, llamar `if _loot_system != null: _loot_system.clear_active_drops()`.
3. **`TutorialLevel` (`game/levels/tutorial/tutorial_level.gd`)**:
   - En `do_stage_swap()`, llamar `_combat_arena_adapter.setup_targets_from_config(_layout_config)` **antes** de `_combat_arena_adapter.set_tutorial_stage_state(...)`.
   - Llamar `_magic_caster_core.cancel_channeling()` y `player.cancel_active_actions_for_ui_pause()` en `do_stage_swap()`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/loot/loot_system_core.gd` | Modificar | Añadir `clear_active_drops()`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Limpiar `_loot_system.clear_active_drops()` en `setup_targets_from_config()`. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Ordenar `setup_targets_from_config` antes de `set_tutorial_stage_state` y cancelar magia/acciones al cambiar de Stage. |
| `game/tests/unit/test_stage_isolation_and_loot_cleanup.gd` | Crear | Verificar RN-01..RN-03. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la spec `148` en Matriz Canónica e historial. |
