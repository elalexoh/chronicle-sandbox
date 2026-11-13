# Tareas: Mapas de Stage Editables en el Editor de Godot (`11-editable-stage-maps`)

- **Spec**: `specs/11-editable-stage-maps/spec.md`
- **Plan**: `specs/11-editable-stage-maps/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

> Regla de cada tarea: `.\test.cmd` en verde al cerrarla (salvo donde se indica que se adaptan tests en la misma tarea).

## Fase 1: Modelos Core, Contratos y Fakes
- [x] **T01**: Crear `core/stage/stage_box.gd` (`SHAPE_BOX`, `contains_xz`, `closest_point_xz`) y `core/stage/stage_geometry_math.gd` (`snap_box_yaw`, AABB de unión). Tests en `tests/unit/test_stage_definition.gd` (0°/90°/180°/37° con advertencia, contención y proyección).
- [x] **T02**: Crear `core/stage/stage_challenge_config.gd` (constantes de los 6 tipos, `params`, `goal_zones`) y `core/stage/stage_definition.gd` (campos de §3 del plan + `get_bounds_rect`).
- [x] **T03**: Crear `tests/fakes/stage_definition_builder.gd` (builder fluido) con un preset `tutorial_stage(idx)` que reproduce los datos actuales de los 5 Stages, para usarlo en los tests del Core.
- [x] **T04**: Crear `core/stage/stage_definition_validator.gd` con todos los casos borde de la spec (spawn ausente, sin suelos, sin `NorthGate`, `id` duplicados, `count` excesivo, requisitos ausentes, suelo sin muros cercanos). Tests en `test_stage_definition.gd`.

## Fase 2: Lógica Core Genérica
- [x] **T05**: Crear `core/stage/stage_challenge_evaluator_core.gd` (6 tipos de reto, progreso y `format_objective` con `{done}/{total}/{next}/{count}`). Tests en `tests/unit/test_stage_challenges.gd` (incluye Escenario 4 de la spec).
- [x] **T06**: Añadir flags `has_switch`/`has_pedestal` a `DungeonPuzzleCore` y `elemental_altar_enabled` + `set_altar()` a `MagicSpellConfig`/`MagicCasterCore`. Ampliar `test_lift_and_carry.gd` y `test_magic_target_ring.gd` con casos de elementos ausentes.
- [x] **T07**: Refactorizar `TutorialStageDirectorCore` para recibir `Array[StageDefinition]` y delegar en el evaluador; eliminar `STAGE_*`, spawns, umbrales y textos. Reescribir `test_tutorial_stages.gd` sobre el builder (mismos 4 escenarios de la spec `10`).
- [x] **T08**: Refactorizar `ArenaLayoutConfig`: eliminar sandbox de 4 cuartos y `configure_for_tutorial_stage`; añadir `apply_stage_definition`, suelos múltiples, límites por unión, `get_bounds_rect` y bloqueador de reja desde `NorthGate`. Tests del Escenario 3 ("L") en `test_stage_definition.gd`.
- [x] **T09**: Actualizar `ArenaBuilderPort` (`build_floor` con id/color, `build_wall`, `clear_level`), `FakeArenaBuilder` y `ArenaDirector` (N suelos, muros, `rebuild_level`, HUD con AABB). Reescribir `test_arena_environment.gd`.

## Fase 3: Marcadores Editables y Lector (Adapters)
- [x] **T10**: Crear `adapters/stage_map/stage_map_root.gd` y `markers/stage_marker_base.gd` (ayuda visual solo en editor, `owner = null`, color por tipo).
- [x] **T11**: Crear los marcadores de geometría y spawns: `floor_area`, `wall`, `elevation_block`, `gate`, `player_spawn`, `goal_zone`.
- [x] **T12**: Crear los marcadores de entidades: `combat_target` (con `model_kind`), `carryable`, `weight_switch`, `crystal_pedestal`, `magic_altar`.
- [x] **T13**: Crear `stage_sequence.gd` y `godot_stage_map_reader.gd` (escena → `StageDefinition` + `Decor`, conversión base/superficie → centro, rotación con `snap_box_yaw`, validador y `push_warning`/`push_error`).
- [x] **T14**: Crear `tests/integration/test_stage_map_reader.gd` con escenas mínimas construidas en memoria (Escenarios 1 y 2, casos borde de rotación, `id` duplicados y falta de spawn). Verificar que `run_tests.gd` descubre `tests/integration/`.

## Fase 4: Construcción en Escena e Integración
- [x] **T15**: `GodotArenaBuilderAdapter`: construir suelos (alfombra PSX teñida + colisión), muros (piedra PSX + `Wall_01.fbx`, bloqueador invisible) y bloques dentro de `LevelGeometry`; implementar `clear_level`.
- [x] **T16**: Crear `godot_stage_loader.gd` (insertar/limpiar `Decor` en `LevelDecor` con shader retro NDS y carga defensiva).
- [x] **T17**: `GodotCombatArenaAdapter`: eliminar construcción de salas, colores por Stage, visibilidad por Stage y `_tutorial_stage_override`; construir switch/pedestal/altar/reja solo si existen y en sus posiciones; modelo por `model_kind`; texto de reja en la posición de `NorthGate`.
- [x] **T18**: `main.gd`: cargar `tutorial_dungeon.tres` con el reader, crear el director con las definiciones, aplicar la definición en el arranque y en cada transición (layout, `rebuild_level`, loader, combat adapter, altar) y minimapa con `get_bounds_rect`.

## Fase 5: Contenido Editable (Migración de los 5 Stages)
- [x] **T19**: Crear props de `game/levels/props/`: `cliff_skirt`, `south_bridge`, `north_door_frame`, `stone_ramp` (con `StaticBody3D`), `goal_beacon`.
- [x] **T20**: Crear `stage_01_movement.tscn` y `stage_02_combat.tscn` con los valores actuales (suelo, muros, puertas, spawns, bloques/rampa/baliza, enemigos, retos y textos).
- [x] **T21**: Crear `stage_03_loot.tscn`, `stage_04_puzzles.tscn` y `stage_05_magic.tscn` con los valores actuales.
- [x] **T22**: Crear `levels/tutorial/tutorial_dungeon.tres` con los 5 mapas en orden.

## Fase 6: Pruebas de Paridad, Verificación y Cierre
- [x] **T23**: Ampliar `test_stage_map_reader.gd` con la paridad de los 5 mapas reales (RN-08 / Escenario 5: posiciones, stats, retos, títulos, umbrales `-4.35`/`4.65`, spawns) y el chequeo estático de "cero layout en código" (Escenario 6).
- [x] **T24**: Ejecutar `.\test.cmd` completo (0 fugas) y auditar con `godot-code-review` (aislamiento de `src/core/`, tipado estático, fakes, Clean CLI).
- [x] **T25**: Verificación manual en el editor y en juego (pasos de §4 del plan) junto al usuario.
- [x] **T26**: Actualizar `docs/contexto_proyecto.md` (spec `11` completada, módulo `Stage*` en el diagrama, guía breve "cómo editar un Stage") y marcar `spec.md` como Completado.
