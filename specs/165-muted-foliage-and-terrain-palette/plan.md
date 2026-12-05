# Plan Técnico: Paleta Natural Atenuada para Plugin de Terreno y Follaje

- **Spec Asociada**: `specs/165-muted-foliage-and-terrain-palette/spec.md`
- **Fecha**: 2026-12-04

## 1. Archivos a Modificar / Crear
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/terrain/terrain_brush_config.gd` | Modificar | Actualizar `BRUSH_PREVIEW_COLORS` y `FOLIAGE_PRESETS` |
| `game/src/adapters/terrain/terrain_splat_manager.gd` | Modificar | Actualizar tintes base, capas y Voronoi |
| `game/src/adapters/terrain/terrain_foliage_manager.gd` | Modificar | Actualizar Voronoi y `dry_grass_color` |
| `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` | Modificar | Actualizar defaults de uniforms |
| `game/src/shaders/terrain/grass_foliage_nds.gdshader` | Modificar | Actualizar defaults de uniforms |
| `game/tests/unit/test_muted_terrain_palette.gd` | Crear | Verificar saturación moderada y paridad suelo-follaje |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |
