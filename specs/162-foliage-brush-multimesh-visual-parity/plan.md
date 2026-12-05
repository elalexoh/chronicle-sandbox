# Plan Técnico: Paridad Visual del Pincel de Follaje con el MultiMesh del Bosque

- **Spec Asociada**: `specs/162-foliage-brush-multimesh-visual-parity/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
- **Shader (`game/src/shaders/terrain/grass_foliage_nds.gdshader`)**:
  - Añadir `varying vec3 v_node_pos_world;` en `vertex()` (`v_node_pos_world = NODE_POSITION_WORLD;`).
  - Usar `ROUGHNESS = 0.0;`, `LIGHT_VERTEX = v_node_pos_view;`, `sway_back = 1.0`, y filtro estándar `source_color` en `grass_alpha` (igual que `grass_billboard.gdshader`).
  - Mantener `base_color -> tip_color`, aplicar el multiplicador de ruido cuantizado en 5 pasos (`wind_noise` en `v_node_pos_world.xz * 0.04`), y conservar la mezcla de celdas **Voronoi** encima.
- **Adaptador (`game/src/adapters/terrain/terrain_foliage_manager.gd`)**:
  - Cargar `res://assets/models/forest/grass_plane_mesh.res` como `billboard_mesh` por defecto en `_ensure_default_meshes_and_shader()`.
- **Pruebas (`game/tests/unit/test_foliage_brush_multimesh_parity.gd`)**:
  - Verificar shader (`LIGHT_VERTEX`, `ROUGHNESS = 0.0`, `voronoi`), malla `grass_plane_mesh.res` y preservación de parámetros Voronoi y colores manuales en `TerrainFoliageManager`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/shaders/terrain/grass_foliage_nds.gdshader` | Modificar | Paridad `LIGHT_VERTEX`, `ROUGHNESS = 0.0`, ruido 5-pasos + Voronoi |
| `game/src/adapters/terrain/terrain_foliage_manager.gd` | Modificar | Usar `grass_plane_mesh.res` por defecto para `billboard_mesh` |
| `game/tests/unit/test_foliage_brush_multimesh_parity.gd` | Crear | Validar paridad y preservación Voronoi |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |
