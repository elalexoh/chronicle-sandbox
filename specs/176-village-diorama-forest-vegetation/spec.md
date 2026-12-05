# Spec 110: Vegetación estilo Forest en VillageDioramaLevel (Árboles y Bloque de Pasto)

## 1. Resumen Ejecutivo
Adaptar la vegetación de `VillageDioramaLevel` (`game/levels/village_diorama/village_diorama_level.tscn` y `village_diorama_level.gd`) para que los árboles y el pasto utilicen el mismo pipeline visual y reactivo de `ForestLevel`:
1. **Reemplazo de árboles del `.glb` en runtime**: los nodos de árboles importados dentro de `VillageDiorama` (`VL_Tree_*` y `VL_Olive_*`) se ocultan/deshabilitan (incluyendo sus colisiones trimesh si existieran) y se reemplazan en sus mismas posiciones/rotaciones/escalas por instancias de `oak_tree.tscn` y `broad_tree.tscn`, heredando automáticamente `trunk_shader.gdshader`, `leaves_shader.gdshader`, partículas de hojas y `TreeStaticBody`.
2. **Bloque inicial de pasto (`MultiMeshGrass`)**: añadir un único `MultiMeshInstance3D` (`MultiMeshGrass`) en `village_diorama_level.tscn` configurado con `grass.tres` (`grass_billboard.gdshader`) y `grass_plane_mesh.res` cerca del spawn de Durazno para que el usuario pueda duplicar/ajustar el resto en el editor.
3. **Controles `@tool` en Inspector y sincronización de shaders**: exponer `grass_color` y `wind_level` (`WindControllerCore`) en `VillageDioramaLevel`, desactivar `terrain_splat_enabled` global para no ocultar el pasto fuera del `ForestLevel`, y sincronizar `wind_strength` y `u_shockwave_*` con el jugador.

## 2. Requerimientos Funcionales
- **RF-01 (Reemplazo de árboles)**: Al iniciar `VillageDioramaLevel` en runtime, detectar los nodos de árboles del diorama (`VL_Tree_LeftBig`, `VL_Tree_LeftMid`, `VL_Olive_Left__olive_tree_a`, `VL_Olive_RightBack__olive_tree_a`, o cualquier `MeshInstance3D` cuyo nombre comience por `VL_Tree_` o `VL_Olive_`), ocultar el nodo original del `.glb`, desactivar su `CollisionShape3D` si se generó trimesh, e instanciar en `World/DioramaForestTrees` un `broad_tree.tscn` (para `VL_Tree_LeftBig` / `Big`) u `oak_tree.tscn` (para el resto), conservando su `global_transform` (o `position` relativa cuando no está en árbol).
- **RF-02 (Bloque inicial de pasto)**: Incluir en `village_diorama_level.tscn` un nodo `MultiMeshGrass` (`MultiMeshInstance3D`) hijo de `World`, con `material_override = res://assets/materials/forest/grass.tres`, `cast_shadow = 0`, `lod_bias = 0.001` y un `MultiMesh` de ~36 instancias distribuidas alrededor de `(-4.0, 0.22, 4.25)` usando `res://assets/models/forest/grass_plane_mesh.res`.
- **RF-03 (Paridad `@tool`, Viento y Shockwave)**:
  - Exponer `@export_group("Vegetación y Viento")`: `grass_color: Color` (default `Color(0.102, 0.690, 0.212, 1.0)`) y `wind_level: WindLevelChoice` (default `NORMAL`) con setters reactivos en editor y runtime.
  - Sincronizar `RenderingServer.global_shader_parameter_set("wind_strength", ...)` mediante `WindControllerCore` y asegurar `RenderingServer.global_shader_parameter_set("terrain_splat_enabled", 0.0)` al entrar en la escena.
  - Sincronizar `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength` en `_grass_mat` al avanzar `_physics_process` y exponer `trigger_impact_effects(pos, stacked_count)` igual que `ForestLevel`.

## 3. Criterios de Aceptación
1. `VillageDioramaLevel` reemplaza los 4 árboles del `.glb` en `World/DioramaForestTrees` por instancias de `GodotTreeProp` (`oak_tree.tscn` / `broad_tree.tscn`), ocultando las mallas originales del `.glb`.
2. `village_diorama_level.tscn` contiene `World/MultiMeshGrass` usando `grass.tres` y `grass_plane_mesh.res` con instancias > 0.
3. Cambiar `grass_color` o `wind_level` actualiza el parámetro `grass_color` de `grass.tres` y `wind_strength` global sin errores en modo `@tool` ni en runtime.
4. Las pruebas en `game/tests/unit/test_village_diorama_level.gd` pasan en `.\test.cmd`.
