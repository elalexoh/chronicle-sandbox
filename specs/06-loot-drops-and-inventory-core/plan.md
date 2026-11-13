# Plan Técnico: Drops Físicos en el Suelo, Cofres y Sistema de Inventario Base (`06-loot-drops-and-inventory-core`)

- **Spec Asociada**: `specs/06-loot-drops-and-inventory-core/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
Siguiendo las skills `action-rpg-combat-and-physics`, `godot-headless-and-gdscript` y `nds-retro-3d-and-shaders`, el sistema de botín e inventario se diseña con aislamiento total en `game/src/core/loot/` (`100% RefCounted`), comunicándose con los adaptadores visuales mediante `LootFeedbackPort`.

### 1.1 Módulos de Dominio Puro (`game/src/core/loot/`)
1. **`LootDropConfig` (`RefCounted`)**:
   - Define constantes de categorías (`CATEGORY_GIL`, `CATEGORY_MAGICITE`, `CATEGORY_CONSUMABLE`, `CATEGORY_MATERIAL`), IDs estándar (`gil`, `magicite_fire`, `magicite_blizzard`, `magicite_thunder`, `magicite_cure`, `magicite_clear`, `item_potion`, `mat_bronze_shard`, `mat_crystal_ore`) y parámetros físicos `FX32` a `60 Hz`:
     - `initial_up_fx32 = 1638` (`~24.0 m/s` de impulso inicial o `~0.40` u/frame), `radial_speed_fx32 = 340`, `gravity_fx32 = 96` (`60 Hz`), `bounce_restitution = 0.48`, `horizontal_bounce_damping = 0.58`, `max_bounces = 2`.
     - `magnet_radius = 1.75` m, `pickup_radius = 0.65` m, `magnet_speed_mps = 7.5` m/s.
     - `max_magicite_capacity = 10`, `max_item_stack = 99`, `max_gil_balance = 999999`.

2. **`InventoryCore` (`RefCounted`)**:
   - Gestiona el estado del inventario del jugador:
     - `_gil_balance: int = 0`
     - `_magicite_counts: Dictionary` (`item_id -> count`) y cálculo de `get_total_magicite_count() -> int`.
     - `_item_counts: Dictionary` (`item_id -> count`) para consumibles y materiales.
     - Métodos puros:
       - `can_add_item(category: String, item_id: String, amount: int) -> bool`
       - `add_item(category: String, item_id: String, amount: int) -> bool`
       - `get_gil() -> int`
       - `get_magicite_count(item_id: String) -> int`
       - `get_total_magicite_count() -> int`
       - `get_item_count(item_id: String) -> int`
       - `format_hud_summary() -> String`: Resumen compacto de una línea para el HUD (`Gil: 50 | Magicite: 2/10 [Fire:1, Cure:1] | Items: Potion:1, Bronze:1`).

3. **`LootDropEntityCore` (`RefCounted`)**:
   - Representa una instancia física de botín en el escenario:
     - Propiedades: `drop_id: int`, `category: String`, `item_id: String`, `display_name: String`, `amount: int`, `position: Vector3`, `ground_y: float`, `velocity: Vector3`, `bounce_count: int`, `is_pickup_ready: bool`, `is_collected: bool`, `spin_angle_rad: float`.
     - `step_drop(delta: float, config: LootDropConfig, arena_config: ArenaLayoutConfig = null) -> void`: Avanza la parábola vertical y radial a `60 Hz`, resuelve rebotes contra `ground_y`, activa `is_pickup_ready = true` tras el primer rebote y mantiene la rotación del objeto en el suelo.

4. **`LootSystemCore` (`RefCounted`) y `LootFeedbackPort` (`RefCounted`)**:
   - Mantiene la lista activa de `LootDropEntityCore` en la arena y un contador determinista `_rng_counter: int` para generar tablas de botín reproducibles al derrotar enemigos o abrir cofres:
     - `spawn_loot_burst_for_source(source_id: String, origin_pos: Vector3, ground_y: float = 0.0) -> Array[LootDropEntityCore]`
     - `step_loot_and_pickups(player_pos: Vector3, inventory: InventoryCore, delta: float, arena_config: ArenaLayoutConfig = null) -> int`:
       - Avanza la física de cada drop activo.
       - Si un drop tiene `is_pickup_ready == true` y `inventory.can_add_item(...)` es verdadero:
         - Si la distancia horizontal al jugador es `<= magnet_radius`, acerca el drop hacia `player_pos` a `magnet_speed_mps`.
         - Si la distancia al jugador es `<= pickup_radius`, agrega el ítem a `inventory`, marca `is_collected = true`, lo retira de la lista activa y emite `LootFeedbackPort.on_loot_collected(drop_id, category, item_id, display_name, amount, world_pos)`.

### 1.2 Integración con el Test Arena y Adaptadores Godot 4
1. **Cofre de Tesoro en `ArenaLayoutConfig`**:
   - Se añade un objetivo interactivo `treasure_chest_center` en `Vector3(0.0, 0.0, -1.1)` (`10 HP`, `defense: 0`, `is_immortal: false`, `respawn_seconds: 5.0`) que al ser golpeado con `[A]` se abre, dispara su lluvia de botín (`3` ítems garantizados: Esfera de Magicite + Mineral de Cristal + `50 Gil`) y se reinicia tras `5.0s`.
2. **`GodotCombatArenaAdapter` (`game/src/adapters/godot_combat_arena_adapter.gd`)**:
   - Conecta `on_target_defeated` con `LootSystemCore.spawn_loot_burst_for_source(...)`.
   - Renderiza los modelos 3D Low-Poly de cada drop activo en el suelo (Esfera brillante azul/roja/amarilla/verde para *Magicite*, Moneda dorada para *Guiles*, Frasco verde para *Poción*, Prisma cristalino para *Material*) junto con su *Blob Shadow* proyectada en `ground_y` que cambia de escala con la altura del rebote.
   - Renderiza el Cofre de Tesoro en madera y oro para `treasure_chest_center`.
   - Emite popups flotantes retro en verde/cian (`+25 Gil`, `+1 Fire Magicite`, `+1 Crystal Ore`) cuando `on_loot_collected` se dispara.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/loot/loot_drop_config.gd` | Crear | Categorías de ítems, constantes físicas `FX32` de rebote, radios de imán/recolección y topes de inventario. |
| `game/src/core/loot/loot_feedback_port.gd` | Crear | Puerto abstracto para notificar creación y recolección de drops físicos. |
| `game/src/core/loot/inventory_core.gd` | Crear | Gestión pura de Guiles, Bolsa de Magicite (tope 10) y pilas de Pociones/Materiales (tope 99). |
| `game/src/core/loot/loot_drop_entity_core.gd` | Crear | Física determinista a `60 Hz` de parábola, rebote contra `ground_y` y estado `is_pickup_ready`. |
| `game/src/core/loot/loot_system_core.gd` | Crear | Generador de tablas de botín por fuente, simulación de imán y transferencia automática a `InventoryCore`. |
| `game/src/core/arena/arena_layout_config.gd` | Modificar | Añadir el Cofre de Tesoro (`treasure_chest_center`) a los objetivos interactivos del *Test Arena*. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Renderizar el Cofre 3D, las mallas Low-Poly de cada drop con su *Blob Shadow* y los popups de recolección. |
| `game/src/scenes/main.gd` | Modificar | Instanciar `InventoryCore` y `LootSystemCore`, procesarlos a `60 Hz` y mostrar el resumen de inventario en el HUD. |
| `game/tests/fakes/fake_loot_feedback.gd` | Crear | Doble de prueba (`FakeLootFeedback`) que captura spawns y recolecciones de botín. |
| `game/tests/unit/test_loot_and_inventory.gd` | Crear | Suite de pruebas unitarias para `RN-01` a `RN-05` y casos borde. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar arquitectura y marcar `06-loot-drops-and-inventory-core` como Completado al cerrar. |

## 3. Contratos, Modelos e Interfaces

### `InventoryCore` (`game/src/core/loot/inventory_core.gd`)
```gdscript
class_name InventoryCore
extends RefCounted

func _init(config: LootDropConfig = null) -> void
func can_add_item(category: String, item_id: String, amount: int) -> bool
func add_item(category: String, item_id: String, amount: int) -> bool
func get_gil() -> int
func get_magicite_count(item_id: String) -> int
func get_total_magicite_count() -> int
func get_max_magicite_capacity() -> int
func get_item_count(item_id: String) -> int
func format_hud_summary() -> String
```

### `LootSystemCore` (`game/src/core/loot/loot_system_core.gd`)
```gdscript
class_name LootSystemCore
extends RefCounted

func _init(config: LootDropConfig = null, feedback_port: LootFeedbackPort = null) -> void
func spawn_drop(
	category: String,
	item_id: String,
	display_name: String,
	amount: int,
	origin_pos: Vector3,
	launch_angle_rad: float,
	ground_y: float = 0.0
) -> LootDropEntityCore
func spawn_loot_burst_for_source(
	source_id: String,
	origin_pos: Vector3,
	ground_y: float = 0.0
) -> Array[LootDropEntityCore]
func step_loot_and_pickups(
	player_pos: Vector3,
	inventory: InventoryCore,
	delta: float,
	arena_config: ArenaLayoutConfig = null
) -> int
func get_active_drops() -> Array[LootDropEntityCore]
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeLootFeedback`: Captura eventos `on_loot_spawned` y `on_loot_collected` sin nodos 3D.
- **Casos de prueba unitarios (`game/tests/unit/test_loot_and_inventory.gd`)**:
  1. `test_loot_drop_parabola_bounces_on_ground_and_becomes_pickup_ready` (`RN-02`).
  2. `test_magnet_pulls_ready_drop_and_transfers_to_inventory_automatically` (`RN-03`).
  3. `test_magicite_bag_capacity_limit_leaves_excess_magicite_on_ground_while_picking_up_gil` (`RN-01`, `RN-03`).
  4. `test_defeating_goblin_or_opening_chest_spawns_radial_loot_burst` (`RN-04`).
  5. `test_inventory_rejects_invalid_amounts_and_respects_99_stack_cap` (Casos borde).
  6. `test_combat_arena_adapter_renders_chest_and_loot_meshes_safely_in_headless` (`RN-05`).
- **Verificación CLI**: Ejecución de `.\test.cmd` con `0` fallos.

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad con `test_melee_combat.gd`**: Al añadir el Cofre de Tesoro en `ArenaLayoutConfig`, debemos verificar si algún test existente asume exactamente `3` objetivos o ajustar/separar el método o aserción para no romper tests previos.
