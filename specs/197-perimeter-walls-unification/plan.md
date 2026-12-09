# Plan Técnico: Unificación de Muros Perimetrales, Coordenadas Relativas y Toggle Visual

- **Spec Asociada**: `specs/197-perimeter-walls-unification/spec.md`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Diseño de Solución
1. **`StageMapRoot` (`@tool`)**:
   - Exponer `@export var show_walls_in_editor: bool = true` y método público `set_perimeter_walls_visible(visible_meshes: bool)`.
   - Eliminar el bloqueo `if not is_inside_tree() and not Engine.is_editor_hint(): return` en `_rebuild_perimeter_walls()` para permitir reconstrucción determinista cuando `GodotStageMapReader` instancia la escena en memoria.
   - Al reemplazar `PerimeterWalls` previo, usar `free()` si `not is_inside_tree()` y `queue_free()` si está en árbol.
   - Exponer helper estático `set_node_perimeter_walls_visible(root: Node, show_meshes: bool)` reutilizable por cualquier nivel/adaptador para alternar visibilidad de `MeshInstance3D` dentro de `PerimeterWalls` sin afectar `StaticBody3D`.
2. **`GodotStageMapReader`**:
   - Ejecutar `(root_instance as StageMapRoot).rebuild_perimeter_walls()` **antes** de resolver `decor_node` para asegurar que `Decor/PerimeterWalls` exista y entre en `_decor_cache`.
   - Si no existe `Decor` pero existe `LevelDecor`, o viceversa, unificar bajo `decor_node` garantizando que `PerimeterWalls` siempre forme parte de `_decor_cache`.
   - Estandarizar **todos** los marcadores y `CyclopsBlock` sueltos usando `StageMapRoot._get_relative_transform(node, root_instance)` (incluyendo rotación acumulada en XZ para `FloorAreaMarker`, `WallMarker`, `ElevationBlockMarker`, `GoalZoneMarker` y transformada completa para `CyclopsBlock` sueltos y marcadores puntuales).
3. **`PocDungeonLevel` y `TutorialLevel` + `GodotLevelGameplayBootstrap`**:
   - Eliminar `_ensure_perimeter_walls_visual` (`PocPerimeterWalls`) de `PocDungeonLevel`.
   - Conectar `debug_mode_changed` de `GodotLevelGameplayBootstrap` (activado por `Tab` / `Select`) para invocar `StageMapRoot.set_node_perimeter_walls_visible(_arena_root, enabled)` y aplicar el estado inicial (`false`, oculto por defecto) al cargar cada stage.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/stage_map/stage_map_root.gd` | Modificar | Reconstrucción off-tree segura, `show_walls_in_editor`, helper `set_node_perimeter_walls_visible` |
| `game/src/adapters/stage_map/godot_stage_map_reader.gd` | Modificar | Reconstruir muros antes de cachear `Decor`; unificar transformadas relativas a `StageMapRoot` para todos los marcadores y `CyclopsBlock` sueltos |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Eliminar `PocPerimeterWalls`; sincronizar visibilidad de `PerimeterWalls` con `debug_mode_changed` (`Tab`/`Select`) |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Ocultar mallas de `PerimeterWalls` por defecto in-game y sincronizar con toggle debug (`Tab`/`Select`) |
| `game/tests/integration/test_stage_map_reader.gd` | Modificar | Tests de paridad off-tree (`PerimeterWalls`), jerarquía anidada `Floors/Room_01` y toggle de visibilidad |
| `game/tests/unit/test_poc_dungeon_stages.gd` | Modificar | Aserción obligatoria de `PerimeterWalls` en todos los stages de `poc_dungeon.tres` |

## 3. Contratos, Modelos e Interfaces
- `StageMapRoot.set_node_perimeter_walls_visible(search_root: Node, visible_meshes: bool) -> void`:
  Busca nodos llamados `"PerimeterWalls"` en `search_root` y actualiza `mi.visible = visible_meshes` en todos sus `MeshInstance3D` descendientes sin tocar `StaticBody3D`.
- `GodotStageMapReader._extract_relative_yaw(rel_xform: Transform3D) -> float`:
  Calcula el yaw relativo acumulado (`rel_xform.basis.get_euler().y`) para `FloorAreaMarker`, `WallMarker` y `ElevationBlockMarker`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Pruebas de Integración (`test_stage_map_reader.gd`)**:
  - Verificar que `GodotStageMapReader.read_stage()` genera `Decor/PerimeterWalls` en escenas con polígono complejo en L sin `PerimeterWalls` pre-guardado.
  - Verificar que marcadores y `CyclopsBlock` dentro de `Floors/Room_01` desplazado se traducen a coordenadas relativas a `StageMapRoot`.
  - Verificar que `StageMapRoot.set_node_perimeter_walls_visible(..., false/true)` oculta/muestra los `MeshInstance3D` manteniendo activos los `StaticBody3D`.
- **Pruebas de Stages (`test_poc_dungeon_stages.gd`)**:
  - Validar que cada escena de `poc_dungeon.tres` produce `PerimeterWalls` vía `GodotStageMapReader` (fallando si falta).
- **Suite Completa**: Ejecutar `.\test.cmd`.

## 5. Riesgos y Consideraciones Técnicas
- Al clonar `CyclopsBlock` sueltos desde un subárbol desplazado (`Floors/Room_01/Block`) hacia `Decor`, se debe asignar `cloned_block.transform = StageMapRoot._get_relative_transform(loose_block, root_instance)` para preservar su posición/rotación global dentro del stage.
