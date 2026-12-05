# Tareas: Paridad Visual del Pincel de Follaje con el MultiMesh del Bosque

- **Spec**: `specs/162-foliage-brush-multimesh-visual-parity/spec.md`
- **Plan**: `specs/162-foliage-brush-multimesh-visual-parity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

- [x] **T01**: Actualizar `game/src/shaders/terrain/grass_foliage_nds.gdshader` (`LIGHT_VERTEX`, `ROUGHNESS = 0.0`, `sway_back = 1.0`, ruido 5 pasos, preservando Voronoi).
- [x] **T02**: Actualizar `game/src/adapters/terrain/terrain_foliage_manager.gd` para usar `grass_plane_mesh.res` en `billboard_mesh`.
- [x] **T03**: Crear `game/tests/unit/test_foliage_brush_multimesh_parity.gd` y ejecutar `.\test.cmd`.
- [x] **T04**: Actualizar `docs/contexto_proyecto.md`.
