# Plan Técnico: Zona Oculta con Muro Falso Fracturado y Cofre

- **Spec Asociada**: `specs/209-hidden-zone-fractured-wall/spec.md`
- **Fecha**: 2026-12-13

## 1. Arquitectura y Diseño de Solución

La solución sigue estrictamente la arquitectura **Clean Core (`RefCounted`) + Adaptadores `@tool` Editor-First + Scene-Agnostic**:

1. **Dominio Puro (`FracturedWallCore` en `game/src/core/interaction/fractured_wall_core.gd`)**:
   - Modela la máquina de estados del muro fracturado (`INTACT`, `CRACKED`, `COLLAPSED`), conteo de golpes (`max_hits` normalizado a mínimo `1`, por defecto `2`), deduplicación por `swing_id` (`_last_swing_id`), y evaluación espacial de impacto melee (distancia horizontal respecto a la caja AABB del muro, diferencia vertical y arco frontal del jugador o ataque giratorio `is_spin`).
   - Devuelve un diccionario estructurado de resultado (`hit`, `collapsed`, `remaining_hits`, `hitstop_frames`, `shake_intensity`, `shake_duration`) para que el adaptador ejecute el feedback sin lógica de negocio en la vista.

2. **Dominio Puro (`TreasureChestCore` en `game/src/core/interaction/treasure_chest_core.gd`)**:
   - Modela un cofre reutilizable e independiente de puzzles: estado `is_opened`, ítem de recompensa (`reward_category`, `reward_item_id`, por defecto `LootDropConfig.CATEGORY_CONSUMABLE` / `LootDropConfig.ITEM_POTION`), cantidad (`reward_amount = 1`), y método `try_open(inventory: InventoryCore) -> Dictionary` que añade la recompensa al inventario y previene doble saqueo.

3. **Adaptadores `@tool` y Prefabs Reutilizables (`game/src/adapters/interaction/` y `game/src/scenes/props/`)**:
   - **`GodotFracturedWall` (`godot_fractured_wall.gd` + `fractured_wall.tscn`)**:
     - Nodo `@tool` (`Node3D`) con `StaticBody3D` + `CollisionShape3D` (bloquea paso y cámara/proyectiles si aplica) y `MeshInstance3D` con material retro NDS (`StandardMaterial3D` `SHADING_MODE_PER_VERTEX` + `TEXTURE_FILTER_NEAREST` y tinte/marca visual de fractura configurable por `@export`).
     - En runtime (`_physics_process`), busca al jugador en grupo `"player"` (o `GodotPlayerController`), consulta `_combat_core.is_hitbox_active()`, `_combat_core.get_swing_id()`, `_combat_config` y delega a `FracturedWallCore.try_melee_hit(...)`.
     - Ante golpe válido: aplica `combat_core.apply_attacker_hitstop(hitstop_frames)` al jugador, llama `trigger_shake(intensity, duration)` en `"follow_camera"`, ejecuta micro-shake/flash local en el mesh del muro, y al colapsar desactiva la colisión, oculta el muro (`visible = false`) y emite señal `wall_collapsed(wall_id)` (dejando hook listo para futuros fragmentos 3D).
   - **`GodotTreasureChest` (`godot_treasure_chest.gd` + `treasure_chest_potion.tscn`)**:
     - Nodo `@tool` (`Node3D`) que instancia `res://assets/models/props/chest_ffcc.glb`, muestra prompt dinámico `Label3D` (`InputDeviceCore.get_shared().format_action_prompt("interact", "ABRIR")`), responde a `E` / `JOY_BUTTON_Y` cuando el jugador está dentro de `interact_radius`, llama a `TreasureChestCore.try_open(...)` sobre el `InventoryCore` activo (`PlayerSessionCore` / nivel) y ejecuta squash-pop + `sfx_loot_pickup`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/interaction/fractured_wall_core.gd` | Crear | Lógica pura `RefCounted` de muro destructible (2 golpes, `swing_id`, colapso, AABB melee). |
| `game/src/core/interaction/treasure_chest_core.gd` | Crear | Lógica pura `RefCounted` de cofre reutilizable con recompensa configurable (poción por defecto). |
| `game/src/adapters/interaction/godot_fractured_wall.gd` | Crear | Adaptador `@tool` Editor-First para el muro fracturado con `@export` y feedback (hitstop + micro-shake + colapso). |
| `game/src/scenes/props/fractured_wall.tscn` | Crear | Prefab reutilizable del muro fracturado listo para instanciar en `stage_05.tscn`. |
| `game/src/adapters/interaction/godot_treasure_chest.gd` | Crear | Adaptador `@tool` Editor-First para cofre reutilizable con poción (`chest_ffcc.glb`). |
| `game/src/scenes/props/treasure_chest_potion.tscn` | Crear | Prefab reutilizable de cofre con `ITEM_POTION` para colocar detrás del muro oculto. |
| `game/tests/unit/test_fractured_wall_and_chest.gd` | Crear | Suite de pruebas unitarias headless para `FracturedWallCore` y `TreasureChestCore`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica $O(1)$ con los nuevos módulos y tests. |

## 3. Contratos, Modelos e Interfaces

### `FracturedWallCore` (`RefCounted`)
- `func _init(wall_id: String = "fractured_wall", max_hits: int = 2, half_extents: Vector3 = Vector3(1.0, 1.25, 0.35)) -> void`
- `func try_melee_hit(swing_id: int, attacker_pos: Vector3, attacker_facing_rad: float, melee_reach: float, arc_dot_threshold: float, wall_pos: Vector3, is_spin: bool = false) -> Dictionary`
- `func apply_hit(swing_id: int) -> Dictionary`
- `func get_remaining_hits() -> int`, `func get_max_hits() -> int`, `func is_collapsed() -> bool`, `func reset() -> void`

### `TreasureChestCore` (`RefCounted`)
- `func _init(chest_id: String = "hidden_chest", reward_category: String = LootDropConfig.CATEGORY_CONSUMABLE, reward_item_id: String = LootDropConfig.ITEM_POTION, reward_amount: int = 1) -> void`
- `func try_open(inventory: InventoryCore) -> Dictionary` (`opened`, `already_opened`, `added_amount`, `item_id`, `inventory_full`)
- `func is_opened() -> bool`, `func reset() -> void`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Aislamiento de Tests**: `FracturedWallCore` y `TreasureChestCore` son 100% `RefCounted` sin `SceneTree`. Para `TreasureChestCore`, se usa directamente `InventoryCore` puro en memoria.
- **Casos de prueba unitarios (`test_fractured_wall_and_chest.gd`)**:
  - `RN-01`: Muro inicia con `max_hits = 2`, primer golpe reduce a `1` y `collapsed = false`.
  - `RN-02`: Mismo `swing_id` repetido no vuelve a dañar al muro.
  - `RN-03`/`RN-04`: Segundo golpe con nuevo `swing_id` reduce a `0`, retorna `collapsed = true` con parámetros de `hitstop_frames` y `shake_intensity > 0`.
  - Caso borde: Golpes posteriores tras `collapsed = true` son ignorados (`hit = false`).
  - Caso borde: `max_hits <= 0` se normaliza a `1`.
  - Evaluación espacial AABB melee: golpe fuera de alcance o de espaldas sin `is_spin` falla; golpe dentro de alcance o con `is_spin` acierta.
  - `RN-07`: `TreasureChestCore` añade `ITEM_POTION` (`1`) a `InventoryCore`, bloquea doble apertura (`already_opened = true`) y maneja inventario lleno sin marcar abierto si `added_amount == 0`.
- **Verificación headless**: Ejecutar `.\test.cmd` tras completar la implementación.

## 5. Riesgos y Consideraciones Técnicas
- **Resolución de `InventoryCore` en tiempo de ejecución**: `GodotTreasureChest` debe obtener el `InventoryCore` activo de forma agnóstica a la escena (buscando en `PlayerSessionCore` o en el nodo de nivel/arena si existe), sin acoplarse a `poc_dungeon_level.gd`. Revisaremos `PlayerSessionCore` durante `sdd-implement` para enlazar exactamente con el inventario persistente de la sesión.
- **Integración manual en `stage_05.tscn`**: Ambos prefabs se entregarán listos en `game/src/scenes/props/` para arrastrar e instanciar en `stage_05.tscn` sin tocar código.
