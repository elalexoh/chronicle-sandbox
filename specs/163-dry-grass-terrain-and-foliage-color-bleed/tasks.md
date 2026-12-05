# Tareas: Impacto de Color del Pasto Seco sobre Terreno y Pasto Circundante

- **Spec**: `specs/163-dry-grass-terrain-and-foliage-color-bleed/spec.md`
- **Plan**: `specs/163-dry-grass-terrain-and-foliage-color-bleed/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

- [x] **T01**: Actualizar `grass_foliage_nds.gdshader` y `cyclops_terrain_splat.gdshader` con mezcla suave de sequedad.
- [x] **T02**: Añadir exports y sincronización de `TerrainSplatManager` en `terrain_foliage_manager.gd`.
- [x] **T03**: Añadir bleed automático de `DRY_GRASS` al pintar `dry_grass` en `terrain_splat_brush_plugin.gd`.
- [x] **T04**: Crear `game/tests/unit/test_dry_grass_color_bleed.gd` y ejecutar `.\test.cmd`.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md`.
