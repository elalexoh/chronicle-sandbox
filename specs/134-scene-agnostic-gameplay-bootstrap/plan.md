# Plan Técnico: Gameplay Scene-Agnostic y Portales Editables

- **Spec Asociada**: `specs/134-scene-agnostic-gameplay-bootstrap/spec.md`
- **Fecha**: 2026-12-01

## 1. Arquitectura y Diseño de Solución
Se fortalece `GodotLevelGameplayBootstrap` como único punto de entrada para el ciclo de jugador/pausa/cámara/magia/party, y se migran los 6 niveles en orden de menor a mayor complejidad (`hub_town_prototype` -> `hub_level` -> `poc_sandbox` -> `tutorial_level` -> `forest_level` -> `main.gd`), verificando compatibilidad con los tests existentes de cada nivel (`test_central_hub_level`, `test_hub_town_prototype`, `test_forest_level`, `test_poc_sandbox`, `test_tutorial_level`, `test_tutorial_main_scene`, `test_universal_level_bootstrap`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Centralizar `KEY_P`, atajos de cámara `C`/`Z`/`DPAD`, `step_for_player`, `set_has_active_party` y `show_debug_hitbox`. |
| `game/src/adapters/level/return_crystal_portal.gd` | Modificar | Convertir a `@tool` con `@export_group`, `target_scene_path` editable y `GodotScreenTransitionAdapter`. |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Eliminar orchestrator huérfano y `cycle_camera_preset` duplicado. |
| `game/levels/hub/hub_level.gd` | Modificar | Delegar `_unhandled_input` y magia/menús completamente al bootstrap. |
| `game/levels/poc_sandbox/poc_sandbox.gd` | Modificar | Reemplazar menú/party/magia manual por `GodotLevelGameplayBootstrap`. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Reemplazar menú/party/magia manual por `GodotLevelGameplayBootstrap`. |
| `game/levels/forest/forest_level.gd` | Modificar | Reemplazar menú/party/magia manual por `GodotLevelGameplayBootstrap` conservando atajos de ambiente. |
| `game/src/scenes/main.gd` | Modificar | Reemplazar menú/party/magia manual por `GodotLevelGameplayBootstrap`. |
| `game/tests/unit/test_universal_level_bootstrap.gd` | Modificar | Añadir tests para atajos de cámara, `ReturnCrystalPortal` editable y paridad. |

## 3. Estrategia de Pruebas
- Ejecutar `.\test.cmd` tras cada grupo de migraciones para garantizar cero regresiones en los tests de nivel existentes.
