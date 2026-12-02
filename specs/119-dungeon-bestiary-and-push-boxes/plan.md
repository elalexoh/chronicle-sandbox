# Plan Técnico: Spec 119 - Dungeon Bestiary & Pushable Boxes

## 1. Arquitectura y Diseño (Clean Core + Adapters)

### 1.1 Subsistema A: Bestiario de Mazmorra
- **`game/src/core/enemy/enemy_bestiary_catalog.gd`** (`EnemyBestiaryCatalog extends RefCounted`):
  - Constantes de arquetipo: `ARCHETYPE_GOBLIN_MELEE`, `ARCHETYPE_GOBLIN_MAGE`, `ARCHETYPE_SHIELD_SKELETON`.
  - Métodos estáticos tipados:
    - `get_archetype_ids() -> Array[String]`
    - `has_archetype(archetype_id: String) -> bool`
    - `get_archetype_data(archetype_id: String) -> Dictionary`
    - `build_ai_config(archetype_id: String) -> EnemyAIConfig`
    - `create_ai_core(archetype_id: String, spawn_position: Vector3 = Vector3.ZERO, initial_facing_rad: float = 0.0) -> EnemyAICore`
    - `create_combat_target(archetype_id: String, target_id: String, spawn_position: Vector3 = Vector3.ZERO, respawn_seconds: float = 3.0) -> CombatTargetCore`
    - `get_loot_entries(archetype_id: String, cycle: int = 0) -> Array[Dictionary]`
- **`game/src/core/loot/loot_system_core.gd`**:
  - Actualizar `_build_loot_entries_for_source(source_id: String, cycle: int)` para consultar `EnemyBestiaryCatalog.has_archetype(source_id)` y delegar en `EnemyBestiaryCatalog.get_loot_entries(source_id, cycle)` cuando corresponda.
- **`game/src/adapters/godot_combat_arena_adapter.gd`**:
  - Extender `setup_targets_from_config` para leer `"archetype_id"` si está presente.
  - Añadir `spawn_bestiary_enemy(archetype_id: String, target_id: String, spawn_pos: Vector3, respawn_seconds: float = 3.0) -> Dictionary` y `step_bestiary_ai(delta: float, player_pos: Vector3, player_alive: bool) -> Array[Dictionary]`.
  - Soportar `SKELETON_WARRIOR` / `SKELETON_MINION` y `"base_tint"` en `_build_target_view` y `sync_visuals`.

### 1.2 Subsistema B: Cajas Empujables y `WeightSwitchMarker`
- **`game/src/core/interaction/pushable_box_core.gd`** (`PushableBoxCore extends RefCounted`):
  - Estado puro: `_box_id`, `_display_name`, `_spawn_position`, `_position`, `_ground_y`, `_half_extent`, `_push_speed_fx32`, `_push_contact_radius`, `_grid_snap_size`.
  - Lógica pura:
    - `quantize_direction_8way(dir_xz: Vector2) -> Vector2`
    - `try_push(player_pos: Vector3, player_move_dir: Vector3, delta: float, arena_config: ArenaLayoutConfig = null, other_boxes: Array[PushableBoxCore] = []) -> bool`
    - `reset_to_spawn() -> void`
- **`game/src/core/interaction/dungeon_puzzle_core.gd`**:
  - Extender `evaluate_puzzles(player_pos: Vector3, carryables: Array[CarryableEntityCore], feedback_port: InteractionFeedbackPort = null, pushable_boxes: Array[PushableBoxCore] = []) -> bool` para verificar si alguna caja empujable se encuentra sobre `_switch_position` dentro de `_config.weight_switch_radius`.
- **`game/src/adapters/interaction/godot_pushable_box.gd`** (`@tool class_name GodotPushableBox extends Node3D`):
  - Adaptador visual y de colisión editor-friendly (`@export_group`, setters reactivos, fallback procedural seguro en headless).
- **`game/src/adapters/godot_combat_arena_adapter.gd`**:
  - Registro, vista, simulación (`step_pushable_boxes`) y sincronización visual de `PushableBoxCore` + `GodotPushableBox` junto con `DungeonPuzzleCore`.

---

## 2. Estrategia de Pruebas (`game/tests/unit/test_bestiary_and_push_boxes.gd`)
- Usar Fakes existentes (`FakeInteractionFeedback`, `FakeLootFeedback`) y `ArenaLayoutConfig` / `StageDefinitionBuilder`.
- Verificar:
  1. Los 3 arquetipos en `EnemyBestiaryCatalog` (stats, XP, `EnemyAIConfig`, fallback seguro).
  2. Comportamiento diferenciado de `EnemyAICore` para `GOBLIN_MAGE` (proyectil a distancia) y `SHIELD_SKELETON` (menos knockback, mayor defensa).
  3. Generación de loot por arquetipo en `LootSystemCore`.
  4. Empuje de `PushableBoxCore` en 8 direcciones cuantizadas, bloqueo por muro y por otra caja, y manejo seguro de vectores cero.
  5. Activación de `DungeonPuzzleCore` (interruptor de peso y apertura de reja) al empujar una caja sobre `weight_switch_position`.
  6. Integración en `GodotCombatArenaAdapter` (spawn de bestiario con tintado y registro/empuje de cajas en modo headless sin fugas).
