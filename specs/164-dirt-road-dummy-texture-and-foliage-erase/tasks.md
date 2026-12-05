# Tareas: Textura Dummy de Tierra y Borrado de Follaje en Camino de Tierra

- **Spec**: `specs/164-dirt-road-dummy-texture-and-foliage-erase/spec.md`
- **Plan**: `specs/164-dirt-road-dummy-texture-and-foliage-erase/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

- [x] **T01**: Generar `game/assets/textures/terrain/dirt_road_dummy.png` (64x64 tileable).
- [x] **T02**: Actualizar `cyclops_terrain_splat.gdshader` y `terrain_splat_manager.gd` para usar `dirt_road_dummy.png` en `layer_1_texture`.
- [x] **T03**: Actualizar `terrain_splat_brush_plugin.gd` y `grass_foliage_nds.gdshader` para borrar/suprimir follaje sobre `DIRT_ROAD`.
- [x] **T04**: Crear `game/tests/unit/test_dirt_road_texture_and_foliage_erase.gd` y ejecutar `.\test.cmd`.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md`.
