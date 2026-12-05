# Especificación: Impacto de Color del Pasto Seco sobre Terreno y Pasto Circundante

- **ID**: `163-dry-grass-terrain-and-foliage-color-bleed`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Hacer que el pasto seco genere un impacto de color suave (`smoothstep`) sobre el terreno y el pasto circundante tanto cuando se pinta con el pincel de follaje seco (`dry_grass` en `TerrainFoliageManager`) como cuando se pinta el canal B (`DRY_GRASS`) del splatmap o se colocan `GodotDryGrassPatchMarker`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Bleed Automático del Pincel `dry_grass`)**: Al pintar follaje con el preset `dry_grass` en `terrain_splat_brush_plugin.gd`, si existe un `TerrainSplatManager` en la escena, se pinta automáticamente un halo suave en el canal B (`BrushType.DRY_GRASS`) del splatmap con radio extendido y baja dureza.
- **RN-02 (Lectura de Sequedad en `grass_foliage_nds.gdshader`)**: El shader del pincel de follaje debe leer la sequedad desde:
  1. `dry_grass_common.gdshaderinc` (`compute_dryness`),
  2. `terrain_splat_common.gdshaderinc` (`sample_terrain_splat().b`),
  3. El `splat_chunks_array` de `TerrainSplatManager` (canal B con mezcla suave `smoothstep`),
  y mezclar suavemente el color del pasto hacia `dry_grass_color` conservando las celdas Voronoi.
- **RN-03 (Transición Suave en Terreno Cyclops)**: En `cyclops_terrain_splat.gdshader`, el canal B (`DRY_GRASS`) se mezcla de forma continua y suave (`smoothstep`) en todo su rango sin cortes bruscos.
- **RN-04 (Controles en Inspector)**: `TerrainFoliageManager` expone `@export_group("Influencia de Pasto Seco")` con `dry_grass_color`, `dry_influence_strength` y `dry_edge_softness`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Pasto verde circundante reacciona al canal B del splatmap
- **Dado** un `TerrainSplatManager` con canal B (`DRY_GRASS`) pintado y un `TerrainFoliageManager` sincronizado
- **Cuando** se sincronizan los materiales de follaje
- **Entonces** el shader `grass_foliage_nds.gdshader` recibe `cyclops_splat_enabled = true`, `cyclops_splat_array`, `dry_grass_color` y `dry_influence_strength`, mezclando suavemente el pasto cercano.
