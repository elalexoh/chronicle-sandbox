# Especificación: Textura Dummy de Tierra y Borrado de Follaje en Camino de Tierra

- **ID**: `164-dirt-road-dummy-texture-and-foliage-erase`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Añadir una textura dummy pixel-art de tierra (`dirt_road_dummy.png`) para la capa de Camino de Tierra (`layer_1_texture`, canal R) en `TerrainSplatManager` / `cyclops_terrain_splat.gdshader`, y garantizar que donde haya pintura de camino de tierra se borre el follaje pintado tanto en `TerrainFoliageManager` (durante el trazo con el pincel, con Undo/Redo) como visualmente en `grass_foliage_nds.gdshader`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Textura Dummy de Tierra)**: Se crea `game/assets/textures/terrain/dirt_road_dummy.png` (64x64 tileable estilo NDS) y se asigna por defecto a `layer_1_texture` en `TerrainSplatManager`, activándose automáticamente en `cyclops_terrain_splat.gdshader` cuando `use_layer_1_texture` (o `layer_1_texture` presente) esté habilitado, sin alterar la capa base de pasto ni las demás capas si no tienen textura.
- **RN-02 (Borrado de Follaje al Pintar Tierra)**: Al pintar con `BrushType.DIRT_ROAD` en `terrain_splat_brush_plugin.gd`, si existe `_foliage_manager`, se ejecuta `erase_foliage_dab(hit_pos, _brush_radius)` y se registra en la misma acción de Undo/Redo.
- **RN-03 (Supresión en Shader)**: `grass_foliage_nds.gdshader` evalúa el canal R (`DIRT_ROAD`) de `cyclops_splat_array` y `sample_terrain_splat()` y descarta (`discard`) cualquier brizna donde la presencia de camino de tierra supere el umbral (`> 0.35`).
