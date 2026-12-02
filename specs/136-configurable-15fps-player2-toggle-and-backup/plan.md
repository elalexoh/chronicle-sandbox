# Plan Técnico: 15 FPS Stepped Configurable, Toggle de Player 2 y Backup de Durazno

- **Spec Asociada**: `specs/136-configurable-15fps-player2-toggle-and-backup/spec.md`
- **Fecha**: 2026-12-01

## 1. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `archive/backup_durazno/*` | Crear (copia) | Backup íntegro de `game/assets/models/characters/durazno/`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Habilitar `seek` stepped en runtime cuando `animation_fps <= 15.5`. |
| `game/src/core/player/player_session_core.gd` | Modificar | Añadir `_ally_enabled: bool = false`, getters/setters y sync con `StartMenuCore`. |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Añadir `_ally_enabled: bool = false`, `is_ally_enabled()`, `set_ally_enabled()`. |
| `game/src/adapters/ui/godot_pause_menu_host.gd` | Modificar | Añadir fila `"Aliado IA (Player 2)"` al menú de Opciones. |
| `game/src/adapters/party/godot_party_orchestrator.gd` | Modificar | Implementar `set_ally_enabled(bool)` y aplicarlo en `setup()`. |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Propagar `is_ally_enabled()` a `_party_orchestrator` en `apply_player_preferences()`. |
| `game/tests/unit/test_15fps_and_player2_toggle.gd` | Crear | Tests de 15 FPS vs 60 FPS, toggle de Player 2 por defecto/runtime y backup. |
