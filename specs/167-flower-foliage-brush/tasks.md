# Tasks 167: Pincel de Flores (MultiMeshFlowers) en TerrainFoliageManager

- [x] **T1**: Agregar el preset `"flowers"` en `game/src/core/terrain/terrain_brush_config.gd` (`FOLIAGE_PRESETS` y `get_foliage_preset_ids()`) con `spacing = 0.85`, `erase_on_road = false`, `mesh_resource_path = "res://assets/models/forest/forest_flower_multimesh.res"` y `material_path = "res://assets/materials/forest/flower.tres"`.
- [x] **T2**: Actualizar `game/src/adapters/terrain/terrain_foliage_manager.gd` para soportar `mesh_resource_path` (`MultiMesh.mesh` o `Mesh`), `material_path` (material custom sin sobreescritura Voronoi) y el parámetro `road_erase_only` en `erase_foliage_dab()`.
- [x] **T3**: Actualizar `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` para pasar `road_erase_only = true` al pintar caminos y omitir presets `erase_on_road == false` en el undo/redo de caminos.
- [x] **T4**: Crear `game/tests/unit/test_flower_foliage_brush.gd`, actualizar `docs/contexto_proyecto.md` y ejecutar `.\test.cmd`.
