# Spec 119: Dungeon Bestiary & Pushable Boxes (`specs/119-dungeon-bestiary-and-push-boxes`)

## 1. Resumen y Objetivo
Completar los dos subsistemas de mazmorra pendientes en la ruta crítica del Vertical Slice (PoC) según [auditoria_vertical_slice.md](../../docs/auditoria_vertical_slice.md):
1. **Bestiario de Mazmorra (3 Arquetipos sobre `EnemyAICore`)**: Catálogo puro `EnemyBestiaryCatalog` con 3 arquetipos jugables (`GOBLIN_MELEE`, `GOBLIN_MAGE`, `SHIELD_SKELETON`) con estadísticas, recompensa de XP, tabla de loot diferenciada y presets de IA (`EnemyAIConfig`), integrados en `GodotCombatArenaAdapter` reutilizando modelos 3D CC0 existentes con tintado visual.
2. **Cajas Empujables para `WeightSwitchMarker`**: Mecánica pura `PushableBoxCore` en 8 direcciones cuantizadas con movimiento `FX32` a 60 Hz, extensión de `DungeonPuzzleCore` para activar interruptores de peso (`WeightSwitchMarker`) al empujar cajas sobre ellos, y adaptador `GodotPushableBox` + integración en `GodotCombatArenaAdapter`.

---

## 2. Requerimientos Funcionales

### RF-01: Catálogo de Bestiario (`EnemyBestiaryCatalog`)
- **Ubicación**: `game/src/core/enemy/enemy_bestiary_catalog.gd` (`class_name EnemyBestiaryCatalog extends RefCounted`).
- Debe definir al menos 3 arquetipos distintos:
  1. **`GOBLIN_MELEE` ("Goblin Guerrero")**: Combatiente cuerpo a cuerpo ágil (`max_hp: 60`, `defense: 2`, `xp_reward: 25`), sin ataque a distancia (`ranged_attack_max_dist: 0.0`).
  2. **`GOBLIN_MAGE` ("Goblin Mago")**: Lanzador a distancia frágil (`max_hp: 45`, `defense: 1`, `xp_reward: 35`), con `ranged_attack_max_dist: 8.5`, `ranged_cooldown_sec: 2.8`, `ranged_damage: 14`, proyectil rápido y tintado púrpura/azul.
  3. **`SHIELD_SKELETON` ("Esqueleto Escudero")**: Tanque con defensa alta y resistencia a *knockback* (`max_hp: 95`, `defense: 6`, `xp_reward: 45`, `knockback_multiplier: 0.45`), ataque frontal pesado y barrido radial (`TAIL_SWEEP`).
- Cada arquetipo debe exponer:
  - Estadísticas base (`max_hp`, `defense`, `xp_reward`, `knockback_multiplier`).
  - Configuración de IA (`EnemyAIConfig`) y fábrica `create_ai_core(...)` / `create_combat_target(...)`.
  - Tabla de botín (`get_loot_entries(archetype_id, cycle)`) compatible con `LootSystemCore`.
  - Metadatos visuales para adaptadores (`model_kind`, `tint_color`, `scale`).

### RF-02: Integración de Bestiario en Loot y Adaptador
- `LootSystemCore` debe soportar generación de drops a partir de un `archetype_id` del bestiario sin romper las fuentes existentes (`treasure_chest`, `goblin_left`, etc.).
- `GodotCombatArenaAdapter` debe:
  - Soportar `"archetype_id"` opcional en `setup_targets_from_config(...)` y un método `spawn_bestiary_enemy(...)`.
  - Reutilizar los modelos `.glb` existentes (`character-orc.glb`, `kaykit_skeleton_warrior.glb`) aplicando el tintado visual (`base_tint`) del arquetipo sin crear nuevos modelos 3D.
  - Preservar el `base_tint` cuando termina el parpadeo de daño en `sync_visuals(...)`.

### RF-03: Cajas Empujables (`PushableBoxCore`) y `DungeonPuzzleCore`
- **Ubicación**: `game/src/core/interaction/pushable_box_core.gd` (`class_name PushableBoxCore extends RefCounted`).
- Una caja empujable:
  - Se empuja por el suelo en **8 direcciones cuantizadas** (`45°`) con velocidad `FX32` determinista a 60 Hz.
  - Valida proximidad del jugador (`push_contact_radius`), nivel de suelo (`absf(y_diff) <= 0.6`) y alineación del vector de movimiento hacia la caja (`dot >= 0.45`).
  - Respeta colisiones de muros (`ArenaLayoutConfig.resolve_wall_collisions`) y evita solapamiento con otras cajas empujables.
  - Soporta modo continuo `FX32` o ajuste opcional a grilla (`grid_snap_size`).
- `DungeonPuzzleCore.evaluate_puzzles(...)` debe aceptar un arreglo opcional `pushable_boxes: Array[PushableBoxCore] = []` y activar `_switch_pressed = true` (y por tanto abrir la reja `_gate_open`) cuando una caja quede dentro de `weight_switch_radius` de `_switch_position`.

### RF-04: Adaptador Visual de Cajas Empujables (`GodotPushableBox` & `GodotCombatArenaAdapter`)
- `GodotPushableBox` (`game/src/adapters/interaction/godot_pushable_box.gd`) con `@tool` y propiedades `@export` organizadas (`@export_group`) para uso *Editor-First*, reutilizando geometría procedural/props existentes con fallback seguro en modo headless.
- `GodotCombatArenaAdapter` debe permitir registrar cajas (`register_pushable_box`), avanzar su física (`step_pushable_boxes`) y sincronizar su vista 3D y estado de puzzle en tiempo real.

---

## 3. Casos Borde y Criterios de Aceptación
1. **Cero dependencias de `SceneTree` en `src/core/`**: `EnemyBestiaryCatalog` y `PushableBoxCore` extienden `RefCounted` y pasan `godot-code-review`.
2. **Arquetipos inválidos**: Si se consulta un `archetype_id` desconocido, `EnemyBestiaryCatalog` hace fallback seguro a `GOBLIN_MELEE` sin crashear.
3. **Vectores nulos en empuje**: Empujar con `player_move_dir == Vector3.ZERO` o desde posición idéntica a la caja no produce `NaN` ni mueve la caja.
4. **Múltiples cajas y muros**: Empujar una caja contra un muro de `ArenaLayoutConfig` o contra otra caja detiene su avance limpiamente.
5. **Compatibilidad retroactiva**: Todos los tests existentes (`481/481`) siguen pasando sin regresiones.
6. **Pruebas unitarias nuevas**: `game/tests/unit/test_bestiary_and_push_boxes.gd` cubre arquetipos, IA, loot, empuje en 8 direcciones, colisión con muros/cajas, activación de `DungeonPuzzleCore` y vista en `GodotCombatArenaAdapter` con `.\test.cmd` en verde.
