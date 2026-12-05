# Especificación: Paleta Natural Atenuada para Plugin de Terreno y Follaje

- **ID**: `165-muted-foliage-and-terrain-palette`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Reemplazar los colores neón/sobresaturados del plugin `terrain_splat_brush` (`TerrainBrushConfig`, `TerrainSplatManager`, `TerrainFoliageManager`, `cyclops_terrain_splat.gdshader`, `grass_foliage_nds.gdshader`) por una **paleta natural atenuada** (verdes salvia/oliva, ocre trigo, tierra mate y piedra suave) para mejorar la legibilidad visual al diseñar mapas.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Paleta Atenuada Unificada)**:
  - Pasto base: `Color(0.24, 0.45, 0.25, 1.0)`
  - Voronoi A / B: `Color(0.19, 0.37, 0.21, 1.0)` / `Color(0.32, 0.52, 0.27, 1.0)`
  - Pasto seco: `Color(0.55, 0.48, 0.28, 1.0)`
  - Camino tierra: `Color(0.42, 0.33, 0.24, 1.0)`
  - Empedrado: `Color(0.45, 0.47, 0.49, 1.0)`
  - Arena / orilla: `Color(0.68, 0.62, 0.46, 1.0)`
- **RN-02 (Coherencia Suelo-Follaje)**: `TerrainSplatManager`, `TerrainFoliageManager` y `TerrainBrushConfig` comparten exactamente la misma paleta base y Voronoi para que el pasto se integre con el terreno sin saltos de saturación.
