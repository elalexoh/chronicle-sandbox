# Plan Técnico: Textura Dummy de Tierra y Borrado de Follaje en Camino de Tierra

- **Spec Asociada**: `specs/164-dirt-road-dummy-texture-and-foliage-erase/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
- **Asset Dummy**: Generar `game/assets/textures/terrain/dirt_road_dummy.png` (64x64 tileable) vía script Python/Godot `Image`.
- **`cyclops_terrain_splat.gdshader`**: Añadir `uniform bool use_layer_1_texture = true;` (o muestrear `layer_1_texture` cuando `use_textures || use_layer_1_texture`) multiplicado por `layer_1_tint` para que el camino de tierra muestre su textura sin obligar a tener `base_texture` asignada.
- **`terrain_splat_manager.gd`**: Cargar `res://assets/textures/terrain/dirt_road_dummy.png` por defecto en `layer_1_texture` si es `null` y exponer `use_layer_1_texture: bool = true`.
- **`terrain_splat_brush_plugin.gd`**: En `PaintMode.TEXTURE`, cuando `brush == TerrainBrushConfig.BrushType.DIRT_ROAD` y `_foliage_manager != null`, borrar las instancias de follaje en el radio del pincel y registrarlas en `_stroke_before_foliage` para Undo/Redo.
- **`grass_foliage_nds.gdshader`**: Leer `raw.r` de `cyclops_splat_array` y `sample_terrain_splat().r` para suprimir (`discard`) briznas sobre el camino de tierra.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/textures/terrain/dirt_road_dummy.png` | Crear | Textura dummy 64x64 de camino de tierra |
| `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` | Modificar | Soportar `use_layer_1_texture` independiente |
| `game/src/adapters/terrain/terrain_splat_manager.gd` | Modificar | Asignar textura dummy de tierra por defecto |
| `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` | Modificar | Borrar follaje al pintar `DIRT_ROAD` con Undo/Redo |
| `game/src/shaders/terrain/grass_foliage_nds.gdshader` | Modificar | Suprimir follaje donde hay canal R |
| `game/tests/unit/test_dirt_road_texture_and_foliage_erase.gd` | Crear | Pruebas unitarias de Spec 164 |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |
