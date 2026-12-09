# Tareas: Unificación de Muros Perimetrales, Coordenadas Relativas y Toggle Visual

- **Spec**: `specs/197-perimeter-walls-unification/spec.md`
- **Plan**: `specs/197-perimeter-walls-unification/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: `StageMapRoot` y Visibilidad de Muros
- [x] **T01**: Actualizar `game/src/adapters/stage_map/stage_map_root.gd` para permitir `_rebuild_perimeter_walls()` off-tree (invocado por `GodotStageMapReader`), liberar nodos previos con `free()` off-tree, agregar `@export var show_walls_in_editor: bool = true` y el helper `StageMapRoot.set_node_perimeter_walls_visible(search_root, visible_meshes)`.

## Fase 2: Estandarización en `GodotStageMapReader`
- [x] **T02**: Actualizar `game/src/adapters/stage_map/godot_stage_map_reader.gd` para reconstruir `PerimeterWalls` antes de capturar `decor_node` en `_decor_cache` y unificar todos los marcadores (`FloorAreaMarker`, `GateMarker`, `PlayerSpawnMarker`, `GoalZoneMarker`, `CombatTargetMarker`, `CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `MagicAltarMarker`, `WallMarker`, `ElevationBlockMarker`) y `CyclopsBlock` sueltos con transformadas relativas a `StageMapRoot`.

## Fase 3: Unificación en Niveles (`PocDungeonLevel` y `TutorialLevel`)
- [x] **T03**: Eliminar `PocPerimeterWalls` de `game/levels/poc_dungeon/poc_dungeon_level.gd`, ocultar `PerimeterWalls` por defecto al cargar stage y conectar `debug_mode_changed` (`Tab`/`Select`) a `StageMapRoot.set_node_perimeter_walls_visible`.
- [x] **T04**: Aplicar visibilidad por defecto oculta y toggle con `Tab`/`Select` para `PerimeterWalls` en `game/levels/tutorial/tutorial_level.gd`.

## Fase 4: Pruebas Automatizadas y Verificación
- [x] **T05**: Agregar pruebas en `game/tests/integration/test_stage_map_reader.gd` (paridad off-tree de polígonos complejos, jerarquía anidada `Floors/Room_01` y toggle de visibilidad manteniendo colisiones) y aserción obligatoria de `PerimeterWalls` en `game/tests/unit/test_poc_dungeon_stages.gd`.
- [x] **T06**: Ejecutar `.\test.cmd` completo y verificar 0 fallos.
