# Plan Técnico: Maqueta de Mazmorra PoC y Elementos Modulares de Puzzle

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/183-poc-dungeon-puzzle-mockup/spec.md)
- **Fecha**: 2026-12-07

---

## 1. Arquitectura y Diseño de Solución

Seguimos la **Arquitectura Hexagonal / Clean Core** del proyecto (`RefCounted` puro en `game/src/core/` + adaptadores `@tool` en `game/src/adapters/` + escenas de nivel en `game/levels/poc_dungeon/`):

1. **Núcleo Puro (`game/src/core/interaction/`):**
   - **`ElementalReceptorCore` (`RefCounted`):** Modela un receptor u obstáculo elemental con `receptor_id: String`, `position: Vector3`, `trigger_radius: float`, `required_element: String` (`"PYRA"`, `"CRIO"`, `"FULGOR"`, `"ANY"`), `is_obstacle: bool` y `is_activated: bool`. Expone `try_activate_by_spell(spell_pos: Vector3, element: String, spell_radius: float) -> bool`, normalizando nombres/aliases de elementos mediante `MagicSpellConfig`.
   - **`PuzzleGateGraphCore` (`RefCounted`):** Evaluador modular de compuertas lógicas (`AND` / `OR`) sobre $N$ condiciones registradas por ID (`WeightSwitch`, `CrystalPedestal`, `ElementalReceptor`). Cada salida (`output_id`, ej. `"north_gate"`, `"optional_chest"`) define `{ operator: "AND" | "OR", inputs: Array[String] }`. Se integra o coexiste limpiamente con `DungeonPuzzleCore` sin romper tests previos.
   - **`NacarFountainCore` (`RefCounted`):** Regla pura de recarga de Bolsa de Nácar (`refill_magicite(inventory: InventoryCore, element_item_id: String, target_count: int) -> int`) para garantizar disponibilidad de cargas en la maqueta sin combates.

2. **Capa de Adaptadores Godot (`game/src/adapters/interaction/` y `game/levels/poc_dungeon/`):**
   - **`GodotElementalReceptor` (`@tool`, `Node3D`):** Nodo colocable en cualquier stage `.tscn` con `@export` para `receptor_id`, `required_element`, `is_obstacle`, `trigger_radius`, `inactive_color` y `active_color`. En maqueta usa un `MeshInstance3D` / bloque simple identificado y opcionalmente un `StaticBody3D` cuando `is_obstacle = true` (deshabilitando colisión y ocultándose al activarse).
   - **`GodotNacarFountain` (`@tool`, `Node3D`):** Bloque identificado con `Area3D` de proximidad que recarga el elemento configurado en `InventoryCore`.
   - **`GodotPuzzleOrchestrator` (`Node`):** Orquestador agnóstico a la escena que escanea `GodotElementalReceptor`, `GodotNacarFountain`, `GodotPushableBox`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `CarryableEntityCore` (Llave/Barriles) y puertas/cofres en el stage activo; conecta `GodotMagicSystemOrchestrator.magic_impact_detonated` hacia `ElementalReceptorCore` y evalúa `PuzzleGateGraphCore` en `_physics_process`, incluyendo *anti-softlock* (respawn si `y < -5.0`).
   - **`PocDungeonLevel` (`@tool`, `game/levels/poc_dungeon/poc_dungeon_level.gd`):** Controlador de la mazmorra siguiendo `level-creation-and-parity`: `SubViewportContainer` + `MainCamera3D`, `GodotLevelGameplayBootstrap` (con `allow_magic = true`, `allow_party = true`), `GodotStageMapReader` + `GodotStageLoader` sobre `poc_dungeon.tres`, transiciones bidireccionales Norte/Sur entre `stage_01..04.tscn` y `HubReturnPortal`.

3. **Maqueta de Escenas Cyclops (`game/levels/poc_dungeon/`):**
   - `poc_dungeon_level.tscn` (escena principal del nivel).
   - `poc_dungeon.tres` (`StageSequence` con los 4 stages).
   - `stages/stage_01.tscn` a `stages/stage_04.tscn` (basados en `StageMapRoot` con `CyclopsBlock`, `PlayerSpawnMarker`, `GateMarker`, `BorderWalls` y los nodos modulares de puzzle).
   - Registro en `BootSelector` (`game/src/scenes/boot_selector.gd`) y `hub_level.tscn` / `hub_level.gd` (`Portal_poc_dungeon`).

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/interaction/elemental_receptor_core.gd` | Crear | Lógica pura de receptores y obstáculos elementales |
| `game/src/core/interaction/puzzle_gate_graph_core.gd` | Crear | Evaluador puro de compuertas lógicas `AND` / `OR` multi-nodo |
| `game/src/core/interaction/nacar_fountain_core.gd` | Crear | Lógica pura de recarga de Nácar en `InventoryCore` |
| `game/src/adapters/interaction/godot_elemental_receptor.gd` | Crear | Adaptador `@tool` visual/colisión en maqueta Cyclops |
| `game/src/adapters/interaction/godot_nacar_fountain.gd` | Crear | Adaptador `@tool` de fuente de Nácar en sala |
| `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` | Crear | Orquestador de puzzles, magia, cajas, carryables y anti-softlock |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Crear | Controlador `@tool` del nivel PoC (`GodotLevelGameplayBootstrap`) |
| `game/levels/poc_dungeon/poc_dungeon_level.tscn` | Crear | Escena raíz del nivel con `SubViewportContainer` y `FollowCamera` |
| `game/levels/poc_dungeon/poc_dungeon.tres` | Crear | `StageSequence` enlazando `stage_01..04.tscn` |
| `game/levels/poc_dungeon/stages/stage_01.tscn` .. `stage_04.tscn` | Crear | 4 stages Cyclops con los puzzles progresivos del spec |
| `game/src/scenes/boot_selector.gd` | Modificar | Añadir acceso directo a `poc_dungeon_level.tscn` |
| `game/levels/hub/hub_level.tscn` / `hub_level.gd` | Modificar | Añadir `Portal_poc_dungeon` en el Hub |
| `game/tests/unit/test_elemental_puzzles_and_graph.gd` | Crear | Tests unitarios de `ElementalReceptorCore`, `PuzzleGateGraphCore` y `NacarFountainCore` |
| `game/tests/unit/test_poc_dungeon_stages.gd` | Crear | Verificación de carga de `poc_dungeon.tres`, 4 stages y transiciones |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica $O(1)$ con los nuevos módulos |

---

## 3. Contratos, Modelos e Interfaces

- **`ElementalReceptorCore`**:
  - `func try_activate_by_spell(spell_pos: Vector3, element: String, spell_radius: float = 1.65) -> bool`
  - `func is_activated() -> bool`
  - `func reset() -> void`
- **`PuzzleGateGraphCore`**:
  - `func set_input_state(input_id: String, active: bool) -> void`
  - `func register_gate(output_id: String, operator_mode: String, input_ids: Array[String]) -> void` (`"AND"` / `"OR"`)
  - `func is_output_open(output_id: String) -> bool`
  - `func evaluate_all() -> Dictionary`
- **`NacarFountainCore`**:
  - `static func refill_element(inventory: InventoryCore, magicite_item_id: String, min_charges: int = 5) -> int`

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes requeridos:**
  - Uso de `InventoryCore` en memoria y dobles ligeros de `InteractionFeedbackPort` (en `game/tests/fakes/` si aplica) sin requerir `SceneTree`.
- **Casos de prueba unitarios (`.\test.cmd`):**
  - `test_elemental_puzzles_and_graph.gd`:
    - Activación de `ElementalReceptorCore` con elemento correcto (`Pyra` vs `Crio` rechazado).
    - Desactivación de obstáculo elemental (`is_obstacle = true`) al recibir `Pyra`.
    - Compuerta `AND` en `PuzzleGateGraphCore` (permanece cerrada con 1/2 entradas, abre con 2/2).
    - Compuerta `OR` en `PuzzleGateGraphCore` (abre con 1/2 entradas).
    - Recarga de `NacarFountainCore` hasta mínimo de cargas sin exceder el tope de `InventoryCore`.
  - `test_poc_dungeon_stages.gd`:
    - Carga de `poc_dungeon.tres` vía `GodotStageMapReader` verificando 4 stages válidos, spawns Norte/Sur y existencia de `poc_dungeon_level.tscn`.
- **Verificación manual / integración:**
  - Lanzar desde `BootSelector` → `PocDungeon` y recorrer manualmente `stage_01` → `stage_04` resolviendo los puzzles y probando el regreso al Hub.

---

## 5. Riesgos y Consideraciones Técnicas

- **Compatibilidad con `GodotStageMapReader`:** `GodotStageMapReader` duplica nodos de `CyclopsBlocks` / `Decor` al cargar un stage. Los marcadores y adaptadores interactivos (`GodotElementalReceptor`, `GodotPushableBox`, `GodotNacarFountain`, `GateMarker`, `PlayerSpawnMarker`) deben ubicarse correctamente para que `GodotStageLoader` / `GodotPuzzleOrchestrator` los instancie o descubra sin duplicarlos ni perder sus `@export`.
- **Salto métrico `2u`:** En `stage_03` y `stage_04`, las cajas (`1u`) y barriles apilados (`2u`) deben tener colisión superior plana estable para que el salto de `1.20 m` alcance la plataforma de `2u` cómodamente.
