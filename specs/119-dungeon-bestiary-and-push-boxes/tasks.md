# Tasks: Spec 119 - Dungeon Bestiary & Pushable Boxes

- [x] T01: Leer contexto del proyecto, auditoría, módulos existentes (`EnemyAICore`, `DungeonPuzzleCore`, `GodotCombatArenaAdapter`) y definir `spec.md` / `plan.md` / `tasks.md`.
- [x] T02: Implementar `EnemyBestiaryCatalog` en `game/src/core/enemy/enemy_bestiary_catalog.gd` (3 arquetipos: `GOBLIN_MELEE`, `GOBLIN_MAGE`, `SHIELD_SKELETON`, stats, XP, loot, `EnemyAIConfig`).
- [x] T03: Conectar `LootSystemCore` (`game/src/core/loot/loot_system_core.gd`) con tablas de loot de arquetipos del bestiario.
- [x] T04: Implementar `PushableBoxCore` en `game/src/core/interaction/pushable_box_core.gd` (empuje 8-dir FX32 a 60 Hz, colisiones con muros y otras cajas).
- [x] T05: Extender `DungeonPuzzleCore` (`game/src/core/interaction/dungeon_puzzle_core.gd`) para evaluar `pushable_boxes` sobre el interruptor de peso.
- [x] T06: Crear adaptador `GodotPushableBox` (`game/src/adapters/interaction/godot_pushable_box.gd`) con `@tool` y `@export` editor-friendly.
- [x] T07: Integrar bestiario (spawn + tintado visual + step AI) y cajas empujables en `GodotCombatArenaAdapter` (`game/src/adapters/godot_combat_arena_adapter.gd`).
- [x] T08: Crear suite de pruebas unitarias `game/tests/unit/test_bestiary_and_push_boxes.gd` con fakes y ejecutar `.\test.cmd` hasta obtener 0 fallos.
- [x] T09: Actualizar Matriz Canónica e historial en `docs/contexto_proyecto.md` y reportar a `@coordinator`.
