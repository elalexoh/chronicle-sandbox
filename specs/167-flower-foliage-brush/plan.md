# Plan 167: Pincel de Flores (MultiMeshFlowers) en TerrainFoliageManager

## 1. Arquitectura y Archivos Afectados
1. **Catálogo Core (`game/src/core/terrain/terrain_brush_config.gd`)**:
   - Agregar `"flowers"` a `FOLIAGE_PRESETS` y `get_foliage_preset_ids()` con:
     - `label = "Flores Forest"`
     - `spacing = 0.85`, `min_scale = 0.85`, `max_scale = 1.25`, `normal_align = 0.35`, `min_up_dot = 0.55`
     - `erase_on_road = false`
     - `mesh_resource_path = "res://assets/models/forest/forest_flower_multimesh.res"`
     - `material_path = "res://assets/materials/forest/flower.tres"`
     - `preview_color = Color(0.88, 0.72, 0.35, 1.0)`
2. **Adaptador de Follaje (`game/src/adapters/terrain/terrain_foliage_manager.gd`)**:
   - `_get_mesh_for_preset(preset_id)`: si el preset tiene `mesh_resource_path`, cargar el recurso (`MultiMesh.mesh` o `Mesh`) con caché en `_preset_meshes: Dictionary`.
   - `_get_material_for_preset(preset_id)`: si el preset tiene `material_path`, cargar el `Material` (`flower.tres`) y guardarlo en `_preset_materials[preset_id]` (registrando en `_custom_material_presets: Dictionary` para que `_sync_voronoi_to_materials()` no le inyecte uniforms de `grass_foliage_nds.gdshader`).
   - `erase_foliage_dab(hit_pos, radius, preset_filter = "", road_erase_only = false)`: filtrar los presets omitiendo aquellos con `erase_on_road == false` cuando `road_erase_only == true`.
3. **Plugin de Editor (`game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd`)**:
   - Al borrar follaje durante el pintado de caminos (`DIRT_ROAD`, `STONE_PATH`, `SAND_SHORE`), pasar `road_erase_only = true` a `erase_foliage_dab` (y omitir los chunks de presets `erase_on_road == false` al capturar `_stroke_before_foliage` para Undo/Redo).

## 2. Estrategia de Verificación
- `game/tests/unit/test_flower_foliage_brush.gd`:
  - Verificar que `TerrainBrushConfig` incluye `"flowers"` con `spacing == 0.85`, `erase_on_road == false` y rutas válidas.
  - Verificar que `TerrainFoliageManager` resuelve la malla desde `forest_flower_multimesh.res` y el material `flower.tres` (`flower.gdshader`) para `"flowers"`.
  - Verificar que `erase_foliage_dab(..., "", true)` (borrado de camino) **no** borra `"flowers"` pero sí borra `"green_grass"`, mientras que `erase_foliage_dab(..., "", false)` (borrador manual) borra ambos.
