# Spec 167: Pincel de Flores (MultiMeshFlowers) en TerrainFoliageManager

## 1. Problema
El diseñador necesita pintar flores en el terreno usando el plugin `Pincel Cyclops` con el mismo asset visual que `MultiMeshFlowers` de `forest_level` (`res://assets/models/forest/forest_flower_multimesh.res` + `res://assets/materials/forest/flower.tres`), aprovechando toda la lógica de los pinceles de follaje (espaciado, alineación a normal, chunks, persistencia y borrador manual).

## 2. Requerimientos Funcionales
1. **Nuevo Preset de Follaje `flowers` ("Flores Forest")**:
   - Registrado en `TerrainBrushConfig.FOLIAGE_PRESETS` y listado en `TerrainBrushConfig.get_foliage_preset_ids()` para que aparezca automáticamente como botón en `TerrainSplatBrushDock`.
   - `spacing = 0.85`, `min_scale = 0.85`, `max_scale = 1.25`, `normal_align = 0.35`, `min_up_dot = 0.55`.
   - Propiedad `"erase_on_road": false` para indicar que no se borra automáticamente al pintar caminos.
   - Rutas explícitas en el preset:
     - `"mesh_resource_path": "res://assets/models/forest/forest_flower_multimesh.res"` (de donde se extrae `.mesh`).
     - `"material_path": "res://assets/materials/forest/flower.tres"`.
2. **Soporte de Malla y Material Custom en `TerrainFoliageManager`**:
   - `_get_mesh_for_preset(preset_id)` debe cargar la malla desde `mesh_resource_path` (si es un `MultiMesh`, usar `(res as MultiMesh).mesh`; si es `Mesh`, usarla directamente) cuando el preset la defina.
   - `_get_material_for_preset(preset_id)` debe cargar el material desde `material_path` (duplicado o referenciado como `ShaderMaterial`) cuando el preset lo defina, sin sobreescribirle el shader con `grass_foliage_nds.gdshader`.
   - `_sync_voronoi_to_materials()` solo debe aplicar parámetros Voronoi/pasto seco a materiales que usen `grass_foliage_nds.gdshader` (o no tengan `material_path` custom), preservando intacto `flower.tres`.
3. **Borrado Exclusivo con Borrador Manual**:
   - `TerrainFoliageManager.erase_foliage_dab(hit_pos, radius, preset_filter = "", road_erase_only = false)`: cuando `road_erase_only` es `true`, omite los presets con `erase_on_road == false` (`flowers`).
   - En `terrain_splat_brush_plugin.gd`, el pintado de caminos (`DIRT_ROAD`, `STONE_PATH`, `SAND_SHORE`) llama `erase_foliage_dab(hit_pos, _brush_radius, "", true)`, mientras que el borrador manual de follaje llama `erase_foliage_dab(hit_pos, _brush_radius, "", false)`.

## 3. Criterios de Aceptación
- El botón `"Flores Forest"` aparece en `TerrainSplatBrushDock` en modo Follaje.
- Al pintar con `"Flores Forest"`, `TerrainFoliageManager` instancia un `MultiMeshInstance3D` por chunk usando la malla de `forest_flower_multimesh.res` y el material `flower.tres`.
- Pintar un camino (`DIRT_ROAD`, `STONE_PATH`, `SAND_SHORE`) sobre flores existentes borra el pasto pero **conserva** las flores.
- Usar el borrador manual en modo Follaje (o `Shift` + clic) borra las flores normalmente.
- `.\test.cmd` ejecuta las pruebas unitarias del nuevo pincel en verde.
