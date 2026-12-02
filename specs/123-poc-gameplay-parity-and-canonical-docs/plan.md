# Plan Técnico: Cierre de Brechas PoC (Specs 113–120) y Matriz Canónica

- **Spec Asociada**: `specs/123-poc-gameplay-parity-and-canonical-docs/spec.md`
- **Fecha**: 2026-11-26

## 1. Arquitectura y Diseño de Solución

### 1.1 Correcciones en `Core` (`RefCounted`)
- **`game/src/core/ui/start_menu_core.gd`**:
  - En `TAB_EQUIPMENT` (`activate_current_selection`) y `_use_consumable_at_cursor()`, resolver `var target_stats: ClavatStatsCore = _get_inspected_stats()` (con fallback a `_stats`) para equipar y curar al personaje actualmente inspeccionado en `PartyRosterCore`.
  - Permitir cambiar personaje con Izquierda/Derecha también en `TAB_EQUIPMENT` / `TAB_INVENTORY` cuando hay `PartyRosterCore`.
- **`game/src/core/rpg/clavat_stats_core.gd`**:
  - En `get_bonus_melee_damage()` y `get_bonus_magic_damage()`, calcular la ganancia respecto al stat base inicial de Nivel 1 (`BASE_ATK` / `BASE_MAG`) en lugar de restar `_progression.get_base_atk()` / `_progression.get_base_mag()`, preservando así el crecimiento por nivel.
- **`game/src/core/interaction/pushable_box_core.gd` & `lift_and_carry_core.gd`**:
  - En `PushableBoxCore.try_push()`, cuando `_grid_snap_size > 0.0`, acumular el desplazamiento continuo en `_push_accum: Vector3` y emitir movimiento en pasos discretos de `_grid_snap_size` una vez alcanzado el umbral (en lugar de perder el delta de `0.031 m` por frame con `snappedf`).
  - Añadir registro opcional de cajas empujables (`set_pushable_boxes` / parámetro en `step_interaction`) en `LiftAndCarryCore` para pasarlas a `puzzle_core.evaluate_puzzles(player_pos, _carryables, _feedback_port, _pushable_boxes)`.

### 1.2 Integración Real en `poc_sandbox.gd` (Specs 115–119)
- **Zona 2 (`GodotPushableBox`)**: Instanciar `GodotPushableBox` sobre `Zone2_Puzzles/PushBoxSpot` (si existe el marcador), registrarla en `_combat_arena_adapter` / `_lift_carry_core` / `_dungeon_puzzle_core` y avanzar su física cuando el jugador la empuja.
- **Zona 3 (`EnemyBestiaryCatalog` + `side_goblins`)**: Spawnear enemigos usando arquetipos de `EnemyBestiaryCatalog` (`goblin_melee`, `goblin_mage`) en Zona 3, conectar su derrota a `_quest_journal.record_enemy_killed("goblin", 1)`, y añadir nodos/elecciones en `quest_giver` para aceptar y entregar `side_goblins`.
- **Resolución conflicto D-Pad**: Eliminar `JOY_BUTTON_DPAD_LEFT`/`RIGHT` -> `cycle_camera_preset` en `poc_sandbox.gd` para que `GodotPartyOrchestrator` controle el cambio de líder sin colisiones.

### 1.3 Limpieza en UIs y Documentación Canónica
- **`game/src/adapters/ui/godot_ff_pause_menu_adapter.gd`**: Reemplazar los 2 ítems hardcodeados en `_render_inventory_screen()` por iteración dinámica sobre `LootDropConfig` + `_inventory_core.get_item_count(id)`.
- **`game/src/adapters/ui/godot_shop_blacksmith_ui.gd`**: Obtener nombres de personajes desde `PartyRosterCore` / `PlayerSessionCore` y nombres de armas/niveles desde el catálogo.
- **`game/src/adapters/npc/godot_npc_interactable.gd`**: Alinear el texto del prompt (`[E / B]`) con `JOY_BUTTON_B`.
- **`docs/contexto_proyecto.md`**: Corregir rutas rotas de la Matriz Canónica $O(1)$ (`interaction/*`, `character_visual_config.gd`, `test_stage_definition.gd`, `test_stage_challenges.gd`) y actualizar el diagrama Mermaid al flujo real actual (`BootSelector` → `CentralHubLevel` / `TutorialLevel` / `ForestLevel` / `PocSandbox`, `GodotLevelGameplayBootstrap` y Specs 113–120).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Equipar y usar consumibles sobre `_get_inspected_stats()` |
| `game/src/core/rpg/clavat_stats_core.gd` | Modificar | Sumar ganancia ATK/MAG de `ProgressionCore` en `get_bonus_*_damage()` |
| `game/src/core/interaction/pushable_box_core.gd` | Modificar | Acumulador continuo para `_grid_snap_size > 0` |
| `game/src/core/interaction/lift_and_carry_core.gd` | Modificar | Pasar `pushable_boxes` a `puzzle_core.evaluate_puzzles()` |
| `game/levels/poc_sandbox/poc_sandbox.gd` | Modificar | Conectar `GodotPushableBox`, `EnemyBestiaryCatalog`, `side_goblins` y quitar conflicto D-Pad |
| `game/src/adapters/ui/godot_ff_pause_menu_adapter.gd` | Modificar | Renderizado dinámico de inventario desde `InventoryCore` |
| `game/src/adapters/ui/godot_shop_blacksmith_ui.gd` | Modificar | Nombres dinámicos desde `PartyRosterCore` / catálogo |
| `game/src/adapters/npc/godot_npc_interactable.gd` | Modificar | Alinear prompt `[E / B]` con `JOY_BUTTON_B` |
| `docs/contexto_proyecto.md` | Modificar | Corregir Matriz Canónica $O(1)$ y diagrama Mermaid |
| `game/tests/unit/test_poc_gameplay_parity.gd` | Crear | Pruebas unitarias de `RN-01`..`RN-05` |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: `FakePlayerInput` y `FakeCharacterVisual` para probar `StartMenuCore` multi-personaje, `ClavatStatsCore` subida de nivel, `PushableBoxCore` con `grid_snap_size > 0` y `poc_sandbox` (`side_goblins` + `GodotPushableBox` + `EnemyBestiaryCatalog`).
- **Suite completa**: `.\test.cmd` en verde (`0` fallidos, `0` `Parse Error`, `0` `SCRIPT ERROR`).
