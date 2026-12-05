# Especificación: Paridad Visual del Pincel de Follaje con el MultiMesh del Bosque (Conservando Voronoi y Variación Manual)

- **ID**: `162-foliage-brush-multimesh-visual-parity`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Unificar la apariencia del pasto generado con el pincel (`TerrainFoliageManager` + `grass_foliage_nds.gdshader`) para que sea visualmente idéntico al MultiMesh del bosque (`grass_billboard.gdshader` + `grass_plane_mesh.res` + `grass.tres`), conservando intactas las celdas **Voronoi** y las adaptaciones para introducir **variaciones manuales de color**.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Iluminación y Outline Idénticos al MultiMesh)**:
  - `grass_foliage_nds.gdshader` debe asignar `LIGHT_VERTEX = v_node_pos_view;` en `fragment()`.
  - `grass_foliage_nds.gdshader` debe usar `ROUGHNESS = 0.0;` (excluido del *edge detection outline*, igual que `grass_billboard.gdshader`).
  - `grass_foliage_nds.gdshader` debe aplicar la variación de brillo cuantizada en 5 pasos con `wind_noise` sobre `v_node_pos_world.xz * 0.04` (combinable con Voronoi).
- **RN-02 (Malla y Textura Billboard del Bosque)**:
  - `TerrainFoliageManager` cargará `res://assets/models/forest/grass_plane_mesh.res` como `billboard_mesh` por defecto (con fallback a `_build_billboard_mesh()`).
  - `sway_back` por defecto será `1.0` (igual que `grass.tres`).
- **RN-03 (Preservación de Voronoi y Variación Manual de Color)**:
  - Se conservan todos los parámetros y mezcla de celdas Voronoi (`voronoi_enabled`, `voronoi_scale`, `voronoi_strength`, `voronoi_smoothness`, `voronoi_tint_a`, `voronoi_tint_b`, `voronoi_quantize_steps`) y `base_color` / `tip_color` en `TerrainFoliageManager`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Paridad visual sin outlines y con Voronoi activo
- **Dado** `TerrainFoliageManager` instanciado con el preset `green_grass`
- **Cuando** se compila `grass_foliage_nds.gdshader` y se asigna el material
- **Entonces** el material tiene `is_billboard = true`, `voronoi_enabled = true`, `grass_round.png` asignado, y el shader fija `LIGHT_VERTEX = v_node_pos_view` y `ROUGHNESS = 0.0`.
