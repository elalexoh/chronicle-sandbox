# Hito 0C: Bioma Bosque, Shaders Retro/Anime y Pipeline de Assets 3D

- **Milestone**: `Hito 0C: Bioma Bosque, Shaders y Assets`
- **Objetivo**: Entorno de Bioma Bosque (`forest_level`), shaders de terreno/pasto/cielo, herramienta EditorPlugin Splatmap y pipeline de assets CC0 / Blender MCP.

## [H0C-F01] Ambiente Bosque, Splatmap Brush y Clima Dinámico
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Escena `forest_level` con colorimetría configurable, pasto seco, viento global, sombras de nubes y pincel Splatmap en editor.
  - [x] `[H0C-F01-T01]` `ForestColorimetryCore`, `DryGrassPatchesCore`, `WindControllerCore` y `CloudShadowCore` en `forest_level` | `area:scenes` | Archivo: `game/levels/forest/forest_level.gd` | Verificar: `test_forest_colorimetry.gd`, `test_dry_grass_patches.gd`, `test_wind_controller.gd`, `test_cloud_shadows.gd`
  - [x] `[H0C-F01-T02]` `TerrainBrushCore` + `EditorPlugin` `terrain_splat_brush` y shaders `ground_shader` / `grass_billboard` | `area:adapters` | Archivo: `game/addons/terrain_splat_brush/` | Verificar: `test_terrain_brush_core.gd`

## [H0C-F02] Cielos Estilizados, Crónica Mística y Assets 3D (Blender MCP)
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Sistemas de cielo atmosférico/anime/nubes Ghibli, prop `chronicle_prop.tscn` y prefabs de edificios/árboles generados vía Blender MCP.
  - [x] `[H0C-F02-T01]` Cielos `GodotSkys`, `Painted Valley`, Nubes Anime 2D, Cúmulos 3D Ghibli y `ChronicleProp` | `area:scenes` | Archivo: `game/src/scenes/props/chronicle_prop.tscn` | Verificar: `test_godot_sky.gd`, `test_painted_sky.gd`, `test_ghibli_clouds_comparison.gd`, `test_chronicle_prop_scene.gd`
  - [x] `[H0C-F02-T02]` Assets de edificios (`house_a.glb`) y prefabs reutilizables de árboles (`oak_tree`, `sakura_tree`, etc.) | `area:scenes` | Archivo: `game/src/adapters/props/godot_tree_prop.gd` | Verificar: `test_forest_level.gd`
