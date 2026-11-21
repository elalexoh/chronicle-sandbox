# Hito 3: Mazmorra de Ruinas/Cristal

- **Milestone**: `Hito 3: Mazmorra de Ruinas/Cristal`
- **Objetivo**: Construir la primera mazmorra completa del Vertical Slice con salas conectadas, puzzles de peso/pedestales, transporte de llaves de cristal, cofres con drops físicos y 2–3 arquetipos de monstruos.

## [H3-F00] Base Ya Implementada (Puzzles, Lift & Carry, Loot, IA Base, Mapas y Minimapa)
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Sistemas núcleo de mazmorra, lectura de mapas editables, drops físicos e IA enemiga base ya implementados y verificados.
  - [x] `[H3-F00-T01]` `DungeonPuzzleCore`, `LiftAndCarryCore`, `CarryableEntityCore` y `LootSystemCore` / `InventoryCore` | `area:core` | Archivo: `game/src/core/lift_carry/dungeon_puzzle_core.gd` | Verificar: `test_lift_and_carry.gd`, `test_loot_and_inventory.gd`
  - [x] `[H3-F00-T02]` `StageMapRoot`, `GodotStageMapReader`, `StageChallengeEvaluatorCore`, `MinimapCore` y `EnemyAiCore` base | `area:core` | Archivo: `game/src/core/enemy/enemy_ai_core.gd` | Verificar: `test_stage_map_reader.gd`, `test_minimap_core.gd`, `test_enemy_ai_core.gd`

## [H3-F01] Puzzles de Peso, Pedestales Mágicos y Llaves de Cristal
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Ampliar `DungeonPuzzleCore` para soportar interruptores combinados, pedestales elementales y llaves de cristal transportables (*Lift & Carry*).
  - [ ] `[H3-F01-T01]` Extender `DungeonPuzzleCore` con compuertas multi-condición (peso + pedestal elemental + llave de cristal) | `area:core` | Archivo: `game/src/core/lift_carry/dungeon_puzzle_core.gd` | Verificar: `test_lift_and_carry.gd` en `.\test.cmd`
  - [ ] `[H3-F01-T02]` Integrar marcadores de llaves de cristal, pedestales y cofres en `GodotStageMapReader` para mapas editables | `area:adapters` | Archivo: `game/src/adapters/stage_map/godot_stage_map_reader.gd` | Verificar: `test_stage_map_reader.gd` en `.\test.cmd`

## [H3-F02] Arquetipos de Monstruos y Combate en Mazmorra
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Implementar 2–3 arquetipos de enemigos (ej. Goblin melee, Mago/Lanzador, Guardián pesado) usando `EnemyAiCore` con drops físicos al morir.
  - [ ] `[H3-F02-T01]` Definir perfiles de comportamiento para 3 arquetipos en `EnemyAiConfig` y `EnemyAiCore` (patrulla, aggro, ataque, stagger) | `area:core` | Archivo: `game/src/core/enemy/enemy_ai_core.gd` | Verificar: `test_enemy_ai_core.gd` en `.\test.cmd`
  - [ ] `[H3-F02-T02]` Conectar enemigos instanciables a `LootSystemCore` para soltar Magicite, Guiles y materiales de forja | `area:adapters` | Archivo: `game/src/adapters/godot_combat_arena_adapter.gd` | Verificar: `test_loot_and_inventory.gd` en `.\test.cmd`

## [H3-F03] Composición de Salas de la Mazmorra de Cristal
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Armar las salas de la mazmorra en `.tscn` siguiendo el estándar *Editor-First* (Cyclops + StageMapRoot) hasta la antesala del Jefe.
  - [ ] `[H3-F03-T01]` Crear escenas de salas de la Mazmorra de Cristal (Entrada, Sala de Puzzles, Sala de Combate, Antesala Jefe) | `area:scenes` | Archivo: `game/levels/crystal_dungeon/crystal_dungeon.tres` | Verificar: Nuevo test de validación de stages en `.\test.cmd`
  - [ ] `[H3-F03-T02]` Verificar paridad 1:1 de locomoción, combate, magia y minimapa NDS en todas las salas de la mazmorra | `area:scenes` | Archivo: `game/levels/crystal_dungeon/crystal_dungeon_level.gd` | Verificar: `test_minimap_core.gd` y `test_global_session_parity.gd`
