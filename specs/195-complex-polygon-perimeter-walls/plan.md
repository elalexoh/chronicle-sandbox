# Plan Técnico: Muros Perimetrales Automáticos para Polígonos Complejos

- **Spec Asociada**: `specs/195-complex-polygon-perimeter-walls/spec.md`
- **Fecha**: 2026-12-08

## 1. Arquitectura y Diseño de Solución
1. **Core Puro (`game/src/core/stage/perimeter_wall_core.gd`)**:
   - `PerimeterWallCore extends RefCounted`:
     - `compute_perimeter_segments(floor_rects: Array[Rect2], gates: Array[Dictionary], wall_thickness: float = 0.6) -> Array[Dictionary]`
     - Algoritmo:
       1. Extraer y deduplicar coordenadas X y Z (tolerancia `0.02`).
       2. Evaluar grilla `cells[ix][iz]` comprobando si el centro de cada celda cae dentro de algún `Rect2` de `floor_rects`.
       3. Emitir aristas exteriores en los 4 bordes (`NORTH -Z`, `SOUTH +Z`, `WEST -X`, `EAST +X`) donde la celda vecina es `false`.
       4. Fusionar segmentos colineales contiguos.
       5. Recortar intervalos de `gates` cuya coordenada perpendicular esté a `<= 0.85m` de la arista.
       6. Devolver `{ "center": Vector3, "size": Vector3 }` por cada segmento de muro (desplazado hacia afuera `wall_thickness * 0.5`).
2. **Editor-First (`StageMapRoot` + `GodotStageMapReader` + `PocDungeonLevel`)**:
   - `StageMapRoot` (`@tool`):
     - Añade `@export_group("Muros Perimetrales")` (`auto_perimeter_walls`, `wall_height`, `wall_thickness`, `wall_color`, `refresh_perimeter_walls`).
     - Recolecta `Rect2` de suelo desde `CyclopsBlock`s de suelo (calculando su AABB en espacio local de `StageMapRoot` desde `mesh_vector_data` `"position"` + transform relativa) y `GateMarker`s, y construye/actualiza `Decor/PerimeterWalls` en `_enter_tree()`, `_ready()` y setters.
   - `GodotStageMapReader`:
     - Calcula posición de `CarryableMarker` relativa a `StageMapRoot`.
     - Incluye `CyclopsBlock`s que estén en raíz dentro del decor extraído si existieran (o los copia al decor) y calcula `FloorArea` / bounds desde la unión de suelos.
   - `PocDungeonLevel`:
     - En `_ensure_perimeter_walls_visual(def)`: si `_arena_root.find_child("PerimeterWalls", true, false) != null`, no genera los 4 muros rectangulares legados.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/stage/perimeter_wall_core.gd` | Crear | Algoritmo puro de unión de rectángulos, extracción de perímetro y recorte de puertas. |
| `game/src/adapters/stage_map/stage_map_root.gd` | Modificar | Generación `@tool` de `Decor/PerimeterWalls` visible en editor y runtime. |
| `game/src/adapters/stage_map/godot_stage_map_reader.gd` | Modificar | Posición relativa de `CarryableMarker` y soporte de `CyclopsBlock`s de raíz. |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Omitir muros rectangulares legados cuando `PerimeterWalls` ya existe. |
| `game/levels/poc_dungeon/stages/stage_05.tscn` | Modificar | Activar `auto_perimeter_walls` / limpiar nodos de raíz si aplica para probar el polígono complejo. |
| `game/tests/unit/test_perimeter_wall_core.gd` | Crear | Tests unitarios de unión L/T/compleja, cero cortes internos y apertura exacta de puertas. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `perimeter_wall_core.gd` y `test_perimeter_wall_core.gd` en la Matriz Canónica. |
