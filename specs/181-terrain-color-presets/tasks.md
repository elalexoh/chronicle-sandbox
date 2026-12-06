# Tareas: Presets `.tres` de Colorimetría para Follaje y Terreno (`TerrainColorPreset`)

- **Spec**: `specs/181-terrain-color-presets/spec.md`
- **Plan**: `specs/181-terrain-color-presets/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core Puro y Recurso
- [x] **T01**: Crear `game/src/core/terrain/terrain_color_preset_core.gd` (`TerrainColorPresetCore` `RefCounted`) para sanitización de nombres/rutas y validación de diccionarios.
- [x] **T02**: Crear `game/src/adapters/terrain/terrain_color_preset.gd` (`TerrainColorPreset` `Resource` `@tool`).

## Fase 2: Integración en `TerrainFoliageManager` y Presets Iniciales
- [x] **T03**: Actualizar `game/src/adapters/terrain/terrain_foliage_manager.gd` con `color_preset`, `preset_save_name`, botones `@export_tool_button` y métodos `apply_color_preset`, `export_color_preset` y `save_current_color_preset`.
- [x] **T04**: Crear los 3 presets `.tres` en `game/assets/resources/terrain/presets/` (`voronoi_yellow_green.tres`, `cozy_toon_vibrant.tres`, `autumn_warm.tres`).

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T05**: Crear `game/tests/unit/test_terrain_color_presets.gd` cubriendo Core, round-trip guardar/cargar, preservación de Voronoi y carga de los 3 presets iniciales.
- [x] **T06**: Ejecutar `.\test.cmd` para verificar toda la suite en verde y actualizar `docs/contexto_proyecto.md`.
