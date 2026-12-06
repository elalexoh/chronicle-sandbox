# Plan Técnico: Pulido Visual *Cozy Toon* del Pasto (`179-cozy-toon-grass-polish`)

## 1. Arquitectura y Archivos Afectados
- **Core Puro (`RefCounted`):**
  - [terrain_color_parity_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/terrain/terrain_color_parity_core.gd): añadir valores por defecto / presets y helpers de validación para los nuevos parámetros *Cozy Toon* y `compute_biome_palette(...)` con compensación de luminancia perceptual para Legacy (`Opción C`).
- **Shaders (Sistema Reutilizable `terrain/`):**
  - [grass_foliage_nds_legacy.gdshader](file:///e:/www/Deeply/clone-ffcc/game/src/shaders/terrain/grass_foliage_nds_legacy.gdshader) y [cyclops_terrain_splat_legacy.gdshader](file:///e:/www/Deeply/clone-ffcc/game/src/shaders/terrain/cyclops_terrain_splat_legacy.gdshader): copias exactas de `development` sin código *Cozy Toon*, intercambiadas dinámicamente cuando `cozy_toon_enabled == false`.
  - [grass_foliage_nds.gdshader](file:///e:/www/Deeply/clone-ffcc/game/src/shaders/terrain/grass_foliage_nds.gdshader): shader dedicado *Cozy Toon* (gradiente hue-shift, Root AO, `normal_blend_up`, `BACKLIGHT`, toon banding, FBM orgánico con `cozy_variation_*` propios).
    - Incremento 1: uniforms `root_ao_*`, `hue_shift_shadow`, `hue_shift_tip`, `normal_blend_up`, `backlight_color`, `backlight_strength`.
    - Incremento 2: uniforms `toon_light_steps`, `toon_smoothness`, `toon_shadow_tint`, `gust_highlight_*`, `organic_fbm_enabled`, implementación en `light()` y FBM quintic en `fragment()`.
    - Incremento 3: `global uniform vec3 terrain_player_world_pos` + `player_interaction_*` en `vertex()`.
  - [cyclops_terrain_splat.gdshader](file:///e:/www/Deeply/clone-ffcc/game/src/shaders/terrain/cyclops_terrain_splat.gdshader):
    - Incremento 2: uniforms `micro_variation_strength`, `micro_variation_scale`, `micro_variation_steps`, `organic_fbm_enabled` aplicados al albedo base.
- **Adaptadores `@tool` y Escena:**
  - [terrain_foliage_manager.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/terrain/terrain_foliage_manager.gd): exponer `@export_group("Estilo Cozy Toon")` (incluyendo `cozy_toon_enabled`) y sincronizar a `_preset_materials` (en especial para pasto, cuidando de no saturar flores con tintes no deseados si no aplica).
  - [terrain_splat_brush_dock.gd](file:///e:/www/Deeply/clone-ffcc/game/addons/terrain_splat_brush/terrain_splat_brush_dock.gd) + [terrain_splat_brush_plugin.gd](file:///e:/www/Deeply/clone-ffcc/game/addons/terrain_splat_brush/terrain_splat_brush_plugin.gd): añadir switch `Estilo Pasto: Cozy Toon / Legacy` conectado a `TerrainFoliageManager.cozy_toon_enabled`.
  - [terrain_splat_manager.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/terrain/terrain_splat_manager.gd) + [forest_splat_sandbox.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/forest_splat/forest_splat_sandbox.tscn): diagnosticar por qué no se renderizan las capas de suelo/arena en `Block_0` y corregir la carga/vinculación de `splat_chunks` o parámetros del shader.
  - [terrain_splat_manager.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/terrain/terrain_splat_manager.gd): exponer `@export_group("Micro-Variación Suelo")` y sincronizar a materiales de terreno.
  - [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd) + [project.godot](file:///e:/www/Deeply/clone-ffcc/game/project.godot): registrar y actualizar `terrain_player_world_pos` en `RenderingServer` cuando el jugador se mueve (protegido con `if not Engine.is_editor_hint():`).
- **Tests:**
  - `game/tests/unit/test_cozy_toon_grass_polish.gd`: validar uniforms en shaders, `@export` y propagación en `TerrainFoliageManager` / `TerrainSplatManager`, defaults puros en `TerrainColorParityCore` y ausencia de cambios en `grass_billboard.gdshader`.

---

## 2. Estrategia Incremental de Entrega
1. **Entrega 1 (Incremento 1):** Shader de pasto (Gradiente + Hue Shifting + Root AO + Normal Blending + `BACKLIGHT`) + `@export` en `TerrainFoliageManager` + tests base → **Revisión visual en `ForestSplatSandbox`**.
2. **Entrega 2 (Incremento 2):** *Toon banding* en `light()` + *Wind Gust Highlights* + Micro-variación de suelo en `cyclops_terrain_splat.gdshader` + `@export` en `TerrainSplatManager` + tests → **Revisión visual**.
3. **Entrega 3 (Incremento 3):** Interacción radial del jugador al caminar (`terrain_player_world_pos`) + tests + `.\gitflow.cmd feature finish 179-cozy-toon-grass-polish`.
