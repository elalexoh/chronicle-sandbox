# Plan 110: Vegetación estilo Forest en VillageDioramaLevel

## 1. Arquitectura y Archivos Afectados
- **`game/levels/village_diorama/village_diorama_level.tscn`**:
  - Añadir `ext_resource` para `res://assets/materials/forest/grass.tres` y `res://assets/models/forest/grass_plane_mesh.res`.
  - Añadir un `SubResource("MultiMesh_vd_grass")` (40 instancias en una grilla orgánica de 4×4 m alrededor de `(-4.0, 0.22, 4.25)` cerca del spawn de Durazno) y el nodo `MultiMeshGrass` (`MultiMeshInstance3D`) bajo `World`.
- **`game/levels/village_diorama/village_diorama_level.gd`**:
  - Reutilizar `WindControllerCore` (sin duplicar lógica de niveles de viento).
  - Precargar `res://src/scenes/props/oak_tree.tscn` y `res://src/scenes/props/broad_tree.tscn`.
  - Añadir `@export_group("Vegetación y Viento")` con `WindLevelChoice`, `wind_level`, `grass_color` y `replace_diorama_trees_with_forest: bool = true`.
  - En `_should_mesh_have_collision(mesh_inst)`: excluir también `VL_Tree_` y `VL_Olive_` cuando `replace_diorama_trees_with_forest` es `true`, ya que `oak_tree.tscn` / `broad_tree.tscn` traen su propio `TreeStaticBody`.
  - Añadir `_setup_forest_vegetation()`:
    - Cargar `_grass_mat = load("res://assets/materials/forest/grass.tres") as ShaderMaterial`.
    - Aplicar `grass_color`, `WindControllerCore` -> `wind_strength`, y `terrain_splat_enabled = 0.0`.
    - Recorrer `_diorama_root` buscando `MeshInstance3D` que empiecen por `VL_Tree_` o `VL_Olive_`, ocultar el original y crear instancias de `broad_tree.tscn` (si contiene `Big`) u `oak_tree.tscn` dentro de `_world/DioramaForestTrees` conservando posición/rotación/escala.
  - En `_physics_process(delta)`: actualizar el temporizador de `_shockwave_timer` y llamar `_sync_grass_shockwave(...)` sobre `_grass_mat`.
- **`game/tests/unit/test_village_diorama_level.gd`**:
  - Verificar existencia de `MultiMeshGrass` con `grass.tres` y `instance_count > 0`.
  - Verificar que se ocultan los árboles del `.glb` y se crean 4 instancias en `DioramaForestTrees`.
  - Verificar actualización de `grass_color` y `wind_level` / `trigger_impact_effects`.

## 2. Estrategia de Verificación
- Ejecutar `.\test.cmd` tras los cambios y comprobar que todas las pruebas de `test_village_diorama_level.gd` pasan sin errores de script.
