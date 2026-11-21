# Tareas: Herramienta de Pincel Splatmap para Diseño de Mapas (Estilo Tiny Glade)

- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/103-terrain-splatmap-brush-tool/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/103-terrain-splatmap-brush-tool/plan.md)

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Core Puro
- [x] **T01**: Crear `game/src/core/terrain/terrain_brush_config.gd` con el enum `BrushType` (`GRASS`, `DIRT_ROAD`, `STONE_PATH`, `DRY_GRASS`, `SAND_SHORE`) y constantes de configuración por defecto.
- [x] **T02**: Implementar `game/src/core/terrain/terrain_brush_core.gd` (`RefCounted` puro) con `world_to_pixel`, `compute_falloff`, `paint_dab_on_image` y `paint_stroke_segment` sobre `Image` (`FORMAT_RGBA8`).

## Fase 2: Shaders Acoplados (Suelo + Pasto) y Adaptador de Escena
- [x] **T03**: Registrar los *shader globals* `terrain_splat_*` en `game/project.godot` y crear `game/src/shaders/forest/terrain_splat_common.gdshaderinc` (muestreo `world_pos.xz`, ruido orgánico con `wind_noise`, cuantización NDS opcional y cálculo de supresión de pasto).
- [x] **T04**: Actualizar `game/src/shaders/forest/ground_shader.gdshader` y `game/src/shaders/forest/grass_billboard.gdshader` para leer `terrain_splat_common.gdshaderinc` (mezcla de 5 superficies en suelo + reducción de altura/ocultamiento/teñido en pasto).
- [x] **T05**: Implementar `game/src/adapters/terrain/godot_terrain_splat_surface.gd` (`@tool Node3D`) con `@export` organizados (textura, ruta `.png`, `world_bounds`, colores, ruido orgánico, modo NDS) y sincronización reactiva hacia `RenderingServer` en editor y runtime.

## Fase 3: Plugin Exclusivo de Editor (`EditorPlugin`)
- [x] **T06**: Crear `game/addons/terrain_splat_brush/plugin.cfg` y `game/addons/terrain_splat_brush/terrain_splat_brush_dock.gd` (UI de selección de las 5 brochas, sliders de Radio/Intensidad/Dureza, toggle de modo pincel y creación/limpieza de Splatmap).
- [x] **T07**: Implementar `game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd` con raycast en viewport 3D, anillo cursor 3D, pintura por clic/arrastre, `EditorUndoRedoManager` (`Ctrl+Z`/`Ctrl+Y`) y guardado de `.png`, y habilitar el plugin en `game/project.godot`.

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [x] **T08**: Crear `game/tests/unit/test_terrain_brush_core.gd` cubriendo `world_to_pixel`, las 5 brochas, restauración con `GRASS`, trazos continuos, límites fuera de `world_bounds` e instanciación headless de `GodotTerrainSplatSurface`.
- [x] **T09**: Ejecutar `.\test.cmd` completo en verde, auditar con `godot-code-review` y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
