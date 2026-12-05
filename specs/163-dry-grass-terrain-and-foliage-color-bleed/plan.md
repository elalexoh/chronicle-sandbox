# Plan Técnico: Impacto de Color del Pasto Seco sobre Terreno y Pasto Circundante

- **Spec Asociada**: `specs/163-dry-grass-terrain-and-foliage-color-bleed/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
- **`grass_foliage_nds.gdshader`**: Incluir `dry_grass_common.gdshaderinc` y `terrain_splat_common.gdshaderinc`, añadir uniforms de `cyclops_splat_array` y `dry_grass_color` / `dry_influence_strength` / `dry_edge_softness`, y mezclar suavemente el color final manteniendo Voronoi.
- **`cyclops_terrain_splat.gdshader`**: Suavizar la curva del canal B (`DRY_GRASS`) con `smoothstep(0.05, 0.95, ...)` para que el halo de pasto seco sobre el terreno sea gradual.
- **`terrain_foliage_manager.gd`**: Exponer `@export_group("Influencia de Pasto Seco")` y sincronizar el `Texture2DArray` + bounds de `TerrainSplatManager` hacia los materiales del follaje.
- **`terrain_splat_brush_plugin.gd`**: Al pintar follaje `dry_grass`, aplicar también un trazo suave de `BrushType.DRY_GRASS` en `_splat_manager` (y registrarlo para Undo/Redo).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/shaders/terrain/grass_foliage_nds.gdshader` | Modificar | Mezcla suave de pasto seco preservando Voronoi |
| `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` | Modificar | Transición continua `smoothstep` en canal B |
| `game/src/adapters/terrain/terrain_foliage_manager.gd` | Modificar | Exports y sincronización de `TerrainSplatManager` |
| `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` | Modificar | Bleed automático al pintar preset `dry_grass` |
| `game/tests/unit/test_dry_grass_color_bleed.gd` | Crear | Validar sincronización, shader y parámetros |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |
