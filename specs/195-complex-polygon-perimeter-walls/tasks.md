# Tareas: Muros Perimetrales Automáticos para Polígonos Complejos

- **Spec**: `specs/195-complex-polygon-perimeter-walls/spec.md`
- **Plan**: `specs/195-complex-polygon-perimeter-walls/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 0: Gitflow
- [x] **T00**: Iniciar rama `.\gitflow.cmd feature start 195-complex-polygon-perimeter-walls` desde `development`.

## Fase 1: Core Puro y Pruebas
- [x] **T01**: Implementar `game/src/core/stage/perimeter_wall_core.gd` (unión de rectángulos XZ, fusión colineal y recorte por puertas).
- [x] **T02**: Crear `game/tests/unit/test_perimeter_wall_core.gd` validando formas L/complejas, sin cortes internos y puertas desplazadas.

## Fase 2: Integración Editor-First y Runtime
- [x] **T03**: Integrar generación `@tool` de `Decor/PerimeterWalls` en `game/src/adapters/stage_map/stage_map_root.gd`.
- [x] **T04**: Actualizar `godot_stage_map_reader.gd` (posición relativa de `CarryableMarker` y `CyclopsBlock`s) y `poc_dungeon_level.gd` (respetar `PerimeterWalls`), y probar en `stage_05.tscn`.

## Fase 3: Verificación y Cierre
- [x] **T05**: Ejecutar `.\test.cmd`, actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 195-complex-polygon-perimeter-walls`.
