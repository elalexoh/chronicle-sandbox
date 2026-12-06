# Plan Técnico: Presets `.tres` de Colorimetría para Follaje y Terreno (`TerrainColorPreset`)

- **Spec Asociada**: `specs/181-terrain-color-presets/spec.md`
- **Fecha**: 2026-12-06

## 1. Arquitectura y Diseño de Solución
1. **Core Puro (`TerrainColorPresetCore`, `RefCounted`)**:
   - Sanitización de nombres y construcción de rutas (`sanitize_preset_filename`, `build_preset_path`).
   - Normalización/validación de diccionarios de colorimetría (`sanitize_preset_dict`).
2. **Recurso Godot (`TerrainColorPreset`, `Resource` `@tool`)**:
   - Define `@export_group` organizados (`Color General`, `Bioma Maestro`, `Variación Voronoi`, `Cozy Toon`, `Pasto Seco`) con todas las propiedades de colorimetría.
   - Provee `to_dictionary()` y `apply_from_dictionary()`.
3. **Integración en `TerrainFoliageManager`**:
   - Agrega `@export_group("Presets de Colorimetría")` con `color_preset`, `preset_save_name` y dos `@export_tool_button` (`Guardar Preset Actual (.tres)` y `Reaplicar Preset`).
   - Implementa `apply_color_preset(preset)`, `export_color_preset(target)` y `save_current_color_preset(override_dir := "")` (el parámetro opcional permite que las pruebas unitarias guarden en `user://` sin ensuciar `res://`).
   - Al aplicar un preset, actualiza los campos internos sin disparar `_refresh_biome_master_palette()` cuando `biome_master_enabled == false`, y luego llama a `_sync_voronoi_to_materials()`.
4. **Presets `.tres` iniciales**:
   - `game/assets/resources/terrain/presets/voronoi_yellow_green.tres`
   - `game/assets/resources/terrain/presets/cozy_toon_vibrant.tres`
   - `game/assets/resources/terrain/presets/autumn_warm.tres`

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/terrain/terrain_color_preset_core.gd` | Crear | Sanitización de nombres/rutas y validación pura de diccionarios de preset |
| `game/src/adapters/terrain/terrain_color_preset.gd` | Crear | Recurso `@tool` `TerrainColorPreset` serializable en `.tres` |
| `game/src/adapters/terrain/terrain_foliage_manager.gd` | Modificar | Cargar, aplicar y guardar `TerrainColorPreset` desde el Inspector |
| `game/assets/resources/terrain/presets/*.tres` | Crear | 3 presets iniciales (`voronoi_yellow_green`, `cozy_toon_vibrant`, `autumn_warm`) |
| `game/tests/unit/test_terrain_color_presets.gd` | Crear | Pruebas unitarias Core, aplicación a `TerrainFoliageManager`, guardado/carga y presets iniciales |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica con los nuevos archivos |

## 3. Estrategia de Pruebas
- Validación pura en `TerrainColorPresetCore` (nombres inválidos, rutas, sanitización).
- Round-trip `export_color_preset()` -> `ResourceSaver.save()` en `user://` -> `ResourceLoader.load()` -> `apply_color_preset()` en otro `TerrainFoliageManager`.
- Verificación de los 3 `.tres` de fábrica y de que `voronoi_yellow_green.tres` preserva `cozy_toon_enabled = false` y la paridad con `get_ground_parity_params()`.
- Ejecutar `.\test.cmd` completo.
