# Tareas: Pincel de Splatting y Follaje sobre Cyclops Level Builder

- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/124-cyclops-terrain-splat-brush/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/124-cyclops-terrain-splat-brush/plan.md)

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Preparación, Contratos Core y Mocks
- [x] **T01**: Extender `game/src/core/terrain/terrain_brush_config.gd` con `PaintMode`, `FoliageMeshMode`, presets de follaje y constantes de chunks (`DEFAULT_SPLAT_CHUNK_SIZE`, `DEFAULT_FOLIAGE_CHUNK_SIZE`, `MAX_INSTANCES_PER_CHUNK`).
- [x] **T02**: Extender `game/src/core/terrain/terrain_brush_core.gd` con mapeo puro de grilla de chunks XZ (`world_to_chunk_coord`, `chunk_coord_to_bounds`, `get_overlapping_chunk_coords`).
- [x] **T03**: Crear `game/src/core/terrain/foliage_brush_core.gd` (`RefCounted`) con generación determinista de candidatos, filtrado por espaciado/pendiente, cálculo de `Transform3D` alineado a normal y filtrado de borrado por radio.

## Fase 2: Shaders, Adaptadores y Plugin de Editor
- [x] **T04**: Crear `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` con proyección **World-Space Triplanar**, muestreo por `Texture2DArray` de splat-chunks, 5 texturas configurables con `filter_nearest`, bordes orgánicos NDS y rango de altura `min_y..max_y`.
- [x] **T05**: Crear `game/src/shaders/terrain/grass_foliage_nds.gdshader` para `MultiMeshInstance3D` con soporte *Cross-Quad* y *Billboard*, viento global, degradado `base_color`/`tip_color` y distance fade.
- [x] **T06**: Crear `game/src/adapters/terrain/terrain_splat_manager.gd` (`@tool`) para gestionar chunks splatmap `.png`, empaquetado `Texture2DArray`, parámetros del `ShaderMaterial` maestro y suscripción no destructiva a `CyclopsBlock.mesh_changed`.
- [x] **T07**: Crear `game/src/adapters/terrain/foliage_chunk_data.gd` (`Resource`) y `game/src/adapters/terrain/terrain_foliage_manager.gd` (`@tool`) para gestionar `MultiMeshInstance3D` por chunks, pintado/borrado, persistencia `.tres` y `reproject_with_sampler` (botón *Re-proyectar Follaje*).
- [x] **T08**: Actualizar `game/addons/terrain_splat_brush/terrain_splat_brush_dock.gd` y `terrain_splat_brush_plugin.gd` con raycast exclusivo a `CyclopsBlock`, gizmo orientado a `hit_normal`, selector de modo (`Textura` / `Follaje`), modo borrador y `EditorUndoRedoManager` en ambos modos.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T09**: Ampliar `game/tests/unit/test_terrain_brush_core.gd` (chunks XZ y trazos multi-chunk) y crear `game/tests/unit/test_foliage_brush_core.gd` con `FakeSurfaceSampler` cubriendo pendiente, alineación a normal, espaciado, borrado, re-proyección e instanciación headless de managers y dock.
- [x] **T10**: Ejecutar `.\test.cmd` completo en verde (0 errores, 0 fugas de memoria) y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
