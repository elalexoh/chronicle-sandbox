# Tareas: Maqueta de Mazmorra PoC y Elementos Modulares de Puzzle

- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/183-poc-dungeon-puzzle-mockup/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/183-poc-dungeon-puzzle-mockup/plan.md)

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core Puro y Pruebas Unitarias Base
- [x] **T01**: Implementar `ElementalReceptorCore` (`game/src/core/interaction/elemental_receptor_core.gd`) para receptores y obstáculos elementales desacoplados.
- [x] **T02**: Implementar `PuzzleGateGraphCore` (`game/src/core/interaction/puzzle_gate_graph_core.gd`) para compuertas lógicas `AND` / `OR` sobre múltiples entradas y salidas.
- [x] **T03**: Implementar `NacarFountainCore` (`game/src/core/interaction/nacar_fountain_core.gd`) para recarga segura de cargas mágicas en `InventoryCore`.
- [x] **T04**: Crear pruebas unitarias en `game/tests/unit/test_elemental_puzzles_and_graph.gd` cubriendo `ElementalReceptorCore`, `PuzzleGateGraphCore` y `NacarFountainCore` y verificar con `.\test.cmd`.

## Fase 2: Adaptadores `@tool` Modulares (Maqueta Cyclops)
- [x] **T05**: Crear `GodotElementalReceptor` (`game/src/adapters/interaction/godot_elemental_receptor.gd`) con `@tool`, `@export`, bloque visual identificado y colisión desactivable para obstáculos.
- [x] **T06**: Crear `GodotNacarFountain` (`game/src/adapters/interaction/godot_nacar_fountain.gd`) con `@tool`, `@export` y área de recarga.
- [x] **T07**: Crear `GodotPuzzleOrchestrator` (`game/src/adapters/interaction/godot_puzzle_orchestrator.gd`) conectando `GodotMagicSystemOrchestrator`, cajas empujables, placas de peso, `CarryableEntityCore`, compuertas `AND`/`OR` y anti-softlock.

## Fase 3: Maqueta de Escenas `poc_dungeon` (4 Stages Cyclops) e Integración
- [x] **T08**: Crear `PocDungeonLevel` (`game/levels/poc_dungeon/poc_dungeon_level.gd` + `poc_dungeon_level.tscn`) bajo el estándar `level-creation-and-parity` (`GodotLevelGameplayBootstrap`, `SubViewportContainer`, `FollowCamera`, `HubReturnPortal`).
- [x] **T09**: Crear los 4 stages enlazados (`game/levels/poc_dungeon/stages/stage_01.tscn` .. `stage_04.tscn`) con bloques `CyclopsBlock`, `PlayerSpawnMarker`, `GateMarker`, `BorderWalls` y los puzzles definidos en `spec.md`, más `game/levels/poc_dungeon/poc_dungeon.tres`.
- [x] **T10**: Registrar acceso a `poc_dungeon_level.tscn` en `game/src/scenes/boot_selector.gd` y `Portal_poc_dungeon` en `game/levels/hub/hub_level.tscn` / `hub_level.gd`.

## Fase 4: Verificación Final y Documentación
- [x] **T11**: Crear `game/tests/unit/test_poc_dungeon_stages.gd` validando carga de `poc_dungeon.tres`, los 4 stages y transiciones.
- [x] **T12**: Ejecutar `.\test.cmd` completo en verde y actualizar la Matriz Canónica $O(1)$ en `docs/contexto_proyecto.md`.
