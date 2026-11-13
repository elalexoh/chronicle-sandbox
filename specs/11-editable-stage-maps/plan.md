# Plan Técnico: Mapas de Stage Editables en el Editor de Godot (`11-editable-stage-maps`)

- **Spec Asociada**: `specs/11-editable-stage-maps/spec.md`
- **Fecha**: 2026-11-08

## 1. Arquitectura y Diseño de Solución

### 1.1 Flujo de datos

```mermaid
flowchart LR
    TSCN["stage_0N_*.tscn (StageMapRoot + marcadores @tool)"] --> RDR["GodotStageMapReader (adapter)"]
    SEQ["tutorial_dungeon.tres (StageSequence)"] --> RDR
    RDR -->|"StageDefinition (RefCounted puro)"| VAL["StageDefinitionValidator (core)"]
    RDR -->|"Nodo Decor duplicado"| LOAD["GodotStageLoader (adapter)"]
    VAL --> ALC["ArenaLayoutConfig.apply_stage_definition"]
    VAL --> TSD["TutorialStageDirectorCore (lista de StageDefinition)"]
    TSD --> EVAL["StageChallengeEvaluatorCore (por challenge_type)"]
    ALC --> AD["ArenaDirector.rebuild_level"] --> GAB["GodotArenaBuilderAdapter (suelos, muros, bloques)"]
    ALC --> GCA["GodotCombatArenaAdapter (enemigos, objetos, puzzles, altar, reja)"]
```

1. **Edición (editor de Godot)**: cada Stage es una escena con raíz `StageMapRoot` (`@tool`) e hijos marcadores tipados (`@tool`, `extends Node3D`) con `@export` editables en el Inspector. En el editor cada marcador dibuja una ayuda visual (caja/cilindro translúcido con color por tipo) creada solo si `Engine.is_editor_hint()` (RN-09). El nodo hijo **`Decor`** acepta cualquier nodo de Godot libre (modelos CC0, luces, `StaticBody3D` decorativos como la rampa del Stage 1).
2. **Lectura (adapter)**: `GodotStageMapReader` instancia la `PackedScene`, recorre los marcadores, convierte transform + exports a una `StageDefinition` pura y extrae el subárbol `Decor` para que el loader lo inserte en la arena. Luego libera la instancia.
3. **Validación (core)**: `StageDefinitionValidator` corrige y reporta los casos borde de la spec (spawn ausente, `id` duplicados, `N` excesivo, requisitos de reto ausentes) devolviendo una lista de advertencias que el adapter imprime con `push_warning`.
4. **Consumo (core)**: `ArenaLayoutConfig` y `TutorialStageDirectorCore` dejan de tener datos de nivel y solo leen `StageDefinition`. La evaluación de retos pasa a `StageChallengeEvaluatorCore`, genérico por `challenge_type`.
5. **Construcción (adapters)**: se consolida la geometría en un solo lugar: `GodotArenaBuilderAdapter` construye suelos, muros y bloques (hoy los bloques se construyen dos veces: en el builder y en `_build_single_tutorial_stage_room`). `GodotCombatArenaAdapter` queda solo con las entidades dinámicas.

### 1.2 Convenciones de los marcadores
- **Ejes**: Norte = `-Z`, Sur = `+Z` (la cámara es fija); las puertas no rotan.
- **Origen de cajas**: `FloorArea` se ubica por el **centro de su superficie superior** (y = altura del suelo) con `thickness` (por defecto `0.5`); `Wall` y `ElevationBlock` se ubican por el **centro de su base**. El reader convierte a centro geométrico, que es lo que usa el Core.
- **Rotación**: el reader toma `rotation.y`, la redondea al múltiplo de `90°` más cercano con `StageGeometryMath.snap_box_yaw()` (core) e intercambia X/Z si corresponde; si el ángulo original no era múltiplo de 90°, emite advertencia (RN-04). Rotaciones en X/Z de la geometría se ignoran con advertencia.
- **Extensibilidad para rampas**: toda pieza de geometría es un `StageBox` con `shape: String = SHAPE_BOX`. Una spec futura añade `SHAPE_RAMP` (+ campos de pendiente) sin cambiar el formato. Mientras tanto, una rampa visual con física de Godot puede vivir en `Decor` (así se migra la rampa actual del Stage 1, ver §5).

### 1.3 Retos genéricos (`StageChallengeEvaluatorCore`)
| `challenge_type` | Parámetros (`StageChallengeConfig.params`) | Equivalencia actual |
|---|---|---|
| `REACH_ZONE` | zonas `GoalZone` (rectángulo XZ + `require_jump`) | Stage 1: zona `z <= -1.6` (`require_jump=false`) y zona `z <= 1.2` (`require_jump=true`) |
| `DEFEAT_ENEMIES` | `count` (`0` = todos los elegibles) | Stage 2: `count = 2` |
| `OPEN_CHEST_AND_LOOT` | `chest_id` (vacío = primer objetivo de tipo `CHEST`) | Stage 3 |
| `SOLVE_PUZZLES` | `require_switch`, `require_pedestal` | Stage 4: ambos `true` |
| `CAST_ON_ALTAR` | — | Stage 5 |
| `NONE` | — | Puerta abierta desde el inicio |

Los textos del objetivo viven en el mapa: `objective_text` (pendiente), `objective_progress_text` (progreso parcial: saltó / abrió el cofre), `completed_text` (opcional; si está vacío se usa el genérico actual). Admiten los marcadores `{done}`, `{total}`, `{next}` y `{count}`.

### 1.4 Puertas y transiciones
- `NorthGate` / `SouthGate`: `gap_width` (`3.5` por defecto, umbral `abs(x - gate.x) <= gap_width/2`) y `trigger_margin` (Norte: cruza si `z <= gate.z + 0.45`; Sur: si `z >= gate.z - 0.55`). Con los marcadores en `z = -4.8` y `z = 5.2` se reproducen los umbrales actuales `-4.35` y `4.65`.
- `NorthGate` genera además el bloqueador sólido de la reja (`blocker_size`, por defecto `(3.2, 2.4, 0.45)`) y la vista de la reja de Kenney (hoy `dungeon_gate_position`).
- `PlayerSpawn` con `spawn_kind` = `ENTRY` (entrada desde el Sur, `(0,0,3.8)`) o `RETURN` (al volver desde el Norte, `(0,0,-3.2)`). Si falta `RETURN`, se usa `ENTRY`.

### 1.5 Límites de forma libre
`ArenaLayoutConfig` guarda la lista de rectángulos de suelo (`StageBox` de los `FloorArea`):
- `is_within_bounds(p, margin)`: `true` si `p` está dentro de **algún** rectángulo **sin reducir** (evita costuras bloqueantes entre suelos adyacentes de una "L").
- `clamp_to_bounds(p, margin)`: si `p` está dentro de algún rectángulo, se devuelve tal cual (con `y >= 0`); si no, se proyecta al punto más cercano del rectángulo más cercano reducido en `margin`.
- `get_bounds_rect()`: AABB de la unión (para el minimapa del HUD, que hoy usa `/6.0` y `/5.0` fijos).
- El perímetro real lo cierran los `Wall` del mapa mediante `resolve_wall_collisions` (sin cambios de algoritmo).

## 2. Archivos a Crear / Modificar

### Core (`game/src/core/stage/`, puro `RefCounted`)
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `stage_box.gd` | Crear | Pieza de geometría: `id`, `shape` (`SHAPE_BOX`), `center`, `size`; helpers `contains_xz`, `closest_point_xz`. |
| `stage_challenge_config.gd` | Crear | `challenge_type` + `params` + constantes de tipos. |
| `stage_definition.gd` | Crear | Datos puros de un Stage (ver §3). |
| `stage_definition_validator.gd` | Crear | Normaliza y devuelve advertencias (casos borde de la spec). |
| `stage_geometry_math.gd` | Crear | `snap_box_yaw(size, yaw_rad) -> Dictionary {size, snapped, was_exact}`; unión de rectángulos y AABB. |
| `stage_challenge_evaluator_core.gd` | Crear | Estado y evaluación de un reto genérico + texto del objetivo con marcadores. |

### Core existente
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `core/arena/arena_layout_config.gd` | Modificar | Eliminar `_init` con el sandbox de 4 cuartos, `_activity_rooms`, `_build_room_wall_colliders`, `configure_for_tutorial_stage` y `_build_tutorial_stage_wall_colliders`. Añadir `apply_stage_definition(def, north_gate_open)`, suelos múltiples y límites por unión (§1.5). Conserva `resolve_wall_collisions`, `set_north_gate_open`, parámetros de cámara y cápsula. |
| `core/arena/tutorial_stage_director_core.gd` | Modificar | Recibe `Array[StageDefinition]`; elimina constantes `STAGE_*`, `SOUTH_SPAWN_POS`, umbrales y textos; delega en un `StageChallengeEvaluatorCore` por Stage; transiciones con los datos de las puertas del Stage. |
| `core/arena/arena_director.gd` | Modificar | `build_arena()` construye N suelos y los muros vía el puerto; nuevo `rebuild_level()` que reconstruye la geometría sin recrear al jugador. HUD de depuración usa el AABB de la unión. |
| `core/ports/arena_builder_port.gd` | Modificar | `build_floor(id, size, position, color)`, `build_wall(id, size, position, is_gate_blocker)`, `clear_level()` (no toca al jugador). |
| `core/interaction/dungeon_puzzle_core.gd` | Modificar | Flags `has_switch` / `has_pedestal` (por defecto `true`); un elemento ausente nunca se activa. |
| `core/magic/magic_spell_config.gd` | Modificar | `elemental_altar_enabled: bool` (sin altar en el mapa = sin recarga ni impacto). |
| `core/magic/magic_caster_core.gd` | Modificar | Respetar `elemental_altar_enabled`; setter `set_altar(enabled, position)` para cambiar de Stage. |

### Adapters (`game/src/adapters/stage_map/`)
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `stage_map_root.gd` | Crear | `@tool class_name StageMapRoot`: `stage_title`, textos de objetivo, `challenge_type` (`@export_enum`), parámetros del reto, `floor_color`. |
| `markers/stage_marker_base.gd` | Crear | Base `@tool`: dibuja la ayuda visual en el editor (`Engine.is_editor_hint()`), color por tipo; nunca en juego. |
| `markers/floor_area_marker.gd` | Crear | `size_xz`, `thickness`, `color`. |
| `markers/wall_marker.gd` | Crear | `size` (alto/bajo). |
| `markers/elevation_block_marker.gd` | Crear | `size`. |
| `markers/combat_target_marker.gd` | Crear | `target_id`, `display_name`, `max_hp`, `defense`, `is_immortal`, `is_stationary`, `respawn_seconds`, `model_kind` (`AUTO`, `ORC`, `ORC_LARGE`, `DUMMY`, `CHEST`). |
| `markers/carryable_marker.gd` | Crear | `entity_id`, `display_name`, `kind` (`BARREL`, `CRYSTAL_KEY`). |
| `markers/weight_switch_marker.gd`, `crystal_pedestal_marker.gd`, `magic_altar_marker.gd` | Crear | Marcadores de puzzle/altar. |
| `markers/gate_marker.gd` | Crear | `side` (`NORTH`/`SOUTH`), `gap_width`, `trigger_margin`, `blocker_size`. |
| `markers/player_spawn_marker.gd` | Crear | `spawn_kind` (`ENTRY`/`RETURN`). |
| `markers/goal_zone_marker.gd` | Crear | `size_xz`, `require_jump`. |
| `stage_sequence.gd` | Crear | `Resource` con `@export var stages: Array[PackedScene]`. |
| `godot_stage_map_reader.gd` | Crear | Escena → `StageDefinition` + subárbol `Decor`; usa `StageGeometryMath` y `StageDefinitionValidator`; `push_warning`/`push_error` para casos borde. |
| `godot_stage_loader.gd` | Crear | Inserta/limpia el `Decor` del Stage activo en un nodo `LevelDecor` bajo la arena, aplicando el shader retro NDS. |

### Adapters / escenas existentes
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `adapters/godot_arena_builder_adapter.gd` | Modificar | Construye suelos (alfombra con `TEX_Ground` teñida + colisión), muros (piedra PSX + `Wall_01.fbx`, bloqueador invisible de reja) y bloques (ladrillo azulado) dentro de un nodo `LevelGeometry`. |
| `adapters/godot_combat_arena_adapter.gd` | Modificar | Eliminar `_build_activity_rooms`, `_build_single_tutorial_stage_room`, `_apply_tutorial_stage_visibility`, `_room_sign_labels`, colores por Stage y `_tutorial_stage_override`. Construir switch/pedestal/altar/reja **solo si existen** en la definición y en sus posiciones; modelo de objetivo según `model_kind`; texto flotante de la reja en la posición de `NorthGate`. |
| `scenes/main.gd` | Modificar | Carga `tutorial_dungeon.tres` con el reader, crea el director con las definiciones, aplica la definición en cada transición (`apply_stage_definition` + `rebuild_level` + loader + combat adapter + altar), minimapa con `get_bounds_rect()`. |

### Contenido editable (`game/levels/`)
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `levels/tutorial/stage_01_movement.tscn` … `stage_05_magic.tscn` | Crear | Los 5 Stages migrados 1:1 (posiciones, stats, textos y retos actuales). |
| `levels/tutorial/tutorial_dungeon.tres` | Crear | `StageSequence` con los 5 mapas en orden. |
| `levels/props/cliff_skirt.tscn`, `south_bridge.tscn`, `north_door_frame.tscn`, `stone_ramp.tscn`, `goal_beacon.tscn` | Crear | Decoración reutilizable que hoy se crea por código (faldón, puente Sur, marco + pilares de la puerta Norte, rampa con `StaticBody3D`, baliza dorada). |

### Pruebas
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `tests/fakes/stage_definition_builder.gd` | Crear | *Builder* fluido de `StageDefinition` para tests sin `.tscn`. |
| `tests/fakes/fake_arena_builder.gd` | Modificar | Registrar varios suelos, muros y llamadas a `clear_level`. |
| `tests/unit/test_stage_definition.gd` | Crear | Validador, `snap_box_yaw`, límites por unión. |
| `tests/unit/test_stage_challenges.gd` | Crear | Los 6 tipos de reto y los textos con marcadores. |
| `tests/unit/test_tutorial_stages.gd` | Modificar | Reescrito sobre definiciones del builder (mismos 4 escenarios de la spec `10`). |
| `tests/unit/test_arena_environment.gd` | Modificar | Elimina aserciones del sandbox (`20x20`, 20 muros); usa definiciones del builder. |
| `tests/integration/test_stage_map_reader.gd` | Crear | Carga los 5 `.tscn` reales en headless y verifica paridad (RN-08) y casos borde con escenas mínimas creadas en memoria. |
| `tests/run_tests.gd` | Modificar | Incluir `tests/integration/` si el runner no la descubre. |

## 3. Contratos, Modelos e Interfaces

```gdscript
class_name StageBox extends RefCounted
const SHAPE_BOX: String = "BOX"   ## Futuro: "RAMP"
var id: String
var shape: String = SHAPE_BOX
var center: Vector3
var size: Vector3
func contains_xz(p: Vector3, margin: float = 0.0) -> bool
func closest_point_xz(p: Vector3, margin: float = 0.0) -> Vector3

class_name StageChallengeConfig extends RefCounted
const TYPE_NONE / TYPE_REACH_ZONE / TYPE_DEFEAT_ENEMIES / TYPE_OPEN_CHEST_AND_LOOT / TYPE_SOLVE_PUZZLES / TYPE_CAST_ON_ALTAR: String
var challenge_type: String = TYPE_NONE
var params: Dictionary = {}       ## count, chest_id, require_switch, require_pedestal
var goal_zones: Array[Dictionary] = []   ## {center: Vector3, size_xz: Vector2, require_jump: bool}

class_name StageDefinition extends RefCounted
var stage_id: String
var title: String
var objective_text: String
var objective_progress_text: String
var completed_text: String
var floor_color: Color
var floors: Array[StageBox]
var walls: Array[StageBox]
var elevation_blocks: Array[StageBox]
var combat_target_spawns: Array[Dictionary]   ## mismo formato de claves que hoy + "model_kind"
var carryable_spawns: Array[Dictionary]       ## mismo formato de claves que hoy
var has_weight_switch: bool; var weight_switch_position: Vector3
var has_crystal_pedestal: bool; var crystal_pedestal_position: Vector3
var has_magic_altar: bool; var magic_altar_position: Vector3
var has_north_gate: bool; var north_gate: Dictionary   ## {position, gap_width, trigger_margin, blocker_size}
var has_south_gate: bool; var south_gate: Dictionary
var entry_spawn: Vector3
var return_spawn: Vector3
var challenge: StageChallengeConfig
func get_bounds_rect() -> Rect2

class_name StageDefinitionValidator extends RefCounted
func validate(def: StageDefinition, is_last_stage: bool) -> PackedStringArray   ## corrige in-place y devuelve advertencias

class_name StageChallengeEvaluatorCore extends RefCounted
func _init(config: StageChallengeConfig) -> void
func evaluate(player_pos: Vector3, is_on_floor: bool, targets: Array[CombatTargetCore],
	inventory: InventoryCore, puzzle: DungeonPuzzleCore, caster: MagicCasterCore) -> bool
func is_completed() -> bool
func get_progress() -> Dictionary   ## {done, total, partial}
func format_objective(def: StageDefinition, stage_idx: int, stage_count: int) -> String

## TutorialStageDirectorCore (nuevo contrato)
func _init(stages: Array[StageDefinition], starting_stage: int = 0) -> void
func get_stage_count() -> int
func get_current_definition() -> StageDefinition
## Se conservan: get_current_stage, is_stage_completed, is_current_stage_completed, is_north_gate_open,
## can_return_south, get_stage_title, get_stage_objective_text, evaluate_stage_progress (misma firma y diccionario de retorno)

## ArenaLayoutConfig (nuevo)
func apply_stage_definition(def: StageDefinition, north_gate_open: bool = false) -> void
func get_floors() -> Array[StageBox]
func get_bounds_rect() -> Rect2

## GodotStageMapReader
func read_sequence(seq: StageSequence) -> Array[StageDefinition]
func read_stage(scene: PackedScene, is_last: bool) -> StageDefinition
func take_decor(stage_idx: int) -> Node3D   ## copia del Decor para el loader
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `StageDefinitionBuilder` (nuevo): construye definiciones en memoria (`with_floor`, `with_wall`, `with_target`, `with_challenge`, `with_north_gate`, …) para probar el Core sin escenas.
  - `FakeArenaBuilder` (actualizado): registra suelos, muros, bloques y `clear_level`.
  - Reutilizados: `FakeClock`, `FakePlayerInput`, `CombatTargetCore`, `InventoryCore`, `DungeonPuzzleCore`, `MagicCasterCore` reales.
- **Casos de prueba unitarios** (`.\test.cmd`):
  - `test_stage_definition.gd`: `snap_box_yaw` (0°/90°/180°/37° → advertencia), validador (sin spawn → centro del primer suelo; sin suelos → suelo por defecto + error; `id` duplicados → sufijo `_2`; `DEFEAT_ENEMIES` con `count` mayor → limitado; `SOLVE_PUZZLES` sin baldosa → requisito ignorado; sin `NorthGate` en el último Stage → sin advertencia), límites por unión en "L" (Escenario 3: paso por la costura sin bloqueo, punto exterior proyectado).
  - `test_stage_challenges.gd`: cada `challenge_type` (Escenario 4), `REACH_ZONE` con y sin `require_jump`, textos con `{done}/{total}/{next}`.
  - `test_tutorial_stages.gd`: los 4 escenarios de la spec `10` sobre definiciones construidas (bloqueo de la reja cerrada, transición Norte → Stage 2 con `entry_spawn`, regreso Sur con `return_spawn`, Stage conservado como completado).
  - `test_arena_environment.gd`: el director construye N suelos/muros/bloques, `rebuild_level` no recrea al jugador, clamp del spawn fuera de la unión, HUD.
  - `test_lift_and_carry.gd` / `test_magic_target_ring.gd`: ajustar a los flags `has_switch`/`has_pedestal` y `elemental_altar_enabled` (con casos de altar desactivado).
- **Integración headless** (`tests/integration/test_stage_map_reader.gd`):
  - Escenario 5 / RN-08: leer los 5 mapas reales y comparar con los valores actuales (posiciones, HP, defensa, respawn, retos, títulos, umbrales Norte/Sur resultantes `-4.35`/`4.65`, spawns `(0,0,3.8)`/`(0,0,-3.2)`).
  - Escenarios 1 y 2: escena mínima creada en memoria con un `CombatTargetMarker` movido/editado → la definición refleja posición y stats.
  - Escenario 6: chequeo estático que lee el texto de `arena_layout_config.gd`, `tutorial_stage_director_core.gd` y `godot_combat_arena_adapter.gd` y falla si aparecen `configure_for_tutorial_stage`, `_activity_rooms`, `STAGE_1_MOVEMENT`, `stage_colors` o `SOUTH_SPAWN_POS`.
  - Todo `Node` instanciado se libera al terminar (`free()`), sin fugas.
- **Verificación manual**:
  1. Abrir `stage_02_combat.tscn` en el editor, mover `goblin_left` y cambiar su HP; ejecutar el juego y comprobarlo en el Stage 2.
  2. Recorrer la mazmorra completa (Stages 1 → 5 y regreso al Sur) y comprobar paridad visual y de gameplay con la versión `10`.
  3. Crear un Stage de prueba en "L" (sin añadirlo a la secuencia final) para validar la forma libre y los muros.

## 5. Riesgos y Consideraciones Técnicas
- **Rampa del Stage 1**: hoy es un `StaticBody3D` inclinado `-18°` creado por código. Para no adelantar la spec de rampas, se migra como prop `stone_ramp.tscn` dentro de `Decor` (física de Godot vía `move_and_slide`, sin participar en `resolve_wall_collisions`). Cuando exista `SHAPE_RAMP` se convertirá en marcador.
- **Cambio de comportamiento menor del altar**: hoy el altar existe (oculto) en los 5 Stages y recarga *Magicite* en el centro. Con mapas, solo existe donde haya `MagicAltar` (Stage 5). Igual pasa con la baldosa/pedestal ocultos fuera del Stage 4. Se considera corrección de un efecto colateral, no regresión.
- **`@tool` en marcadores**: los scripts se ejecutan en el editor; toda lógica de juego queda protegida por `Engine.is_editor_hint()` y las ayudas visuales nunca se guardan en la escena (se crean como hijos internos no propios: `owner = null`).
- **Carga de `.tscn` en headless**: el reader no debe depender de la caché `.godot/imported/`; los props de `Decor` usan carga defensiva y fallback geométrico como el resto de adapters. Si la integración headless resulta frágil con modelos FBX, los tests de paridad leen solo los marcadores (ignorando `Decor`).
- **Costuras entre suelos**: resueltas con la regla de §1.5 (contención sin margen + proyección con margen); el cierre perimetral depende de que el diseñador coloque muros. El validador advierte si un suelo no tiene ningún muro a menos de `1 m` de un borde (heurística, solo advertencia).
- **Tamaño del cambio**: `godot_combat_arena_adapter.gd` (~1800 líneas) pierde la construcción de salas; conviene hacerlo en tareas pequeñas con `.\test.cmd` en verde tras cada una.
- **Roadmap**: la Aldea, la Mazmorra final y el Jefe reutilizarán `StageMapRoot` y los marcadores; nuevos tipos de reto o formas se añaden ampliando las constantes sin romper los mapas existentes.
