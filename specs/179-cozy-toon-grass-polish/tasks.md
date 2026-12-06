# Tareas: Pulido Visual *Cozy Toon* del Pasto (`179-cozy-toon-grass-polish`)

## Fase 1 — Incremento 1: Color *Cozy*, Root AO, Normales y `BACKLIGHT`
- [x] **T1.1:** Añadir constantes/defaults puros *Cozy Toon* en `TerrainColorParityCore` (`game/src/core/terrain/terrain_color_parity_core.gd`).
- [x] **T1.2:** Implementar en `grass_foliage_nds.gdshader`:
  - Gradiente raíz→punta con *hue shifting* (`hue_shift_root`, `hue_shift_tip`).
  - *Fake Root AO* (`root_ao_strength`, `root_ao_height`, `root_ao_color`).
  - `normal_blend_up` en `vertex()` y `BACKLIGHT` solar cálido en `fragment()` (`backlight_color`, `backlight_strength`).
- [x] **T1.3:** Exponer `@export_group("Estilo Cozy Toon")` en `TerrainFoliageManager` con setters reactivos `@tool`.
- [x] **T1.4:** Crear `game/tests/unit/test_cozy_toon_grass_polish.gd` (tests Incremento 1) y validar `.\test.cmd` → **Pausa para revisión visual del Incremento 1**.
- [x] **T1.5:** Añadir `cozy_toon_enabled` en `grass_foliage_nds.gdshader` + `TerrainFoliageManager` y switch `Legacy ↔ Cozy Toon` en `TerrainSplatBrushDock` / `terrain_splat_brush_plugin.gd`.
- [x] **T1.6:** Diagnosticar y corregir la visibilidad de capas de suelo y arena en `forest_splat_sandbox.tscn` (editor e in-game).
- [x] **T1.7:** Ampliar `test_cozy_toon_grass_polish.gd` (switch `cozy_toon_enabled` + carga/renderizado de capas splat) y validar `.\test.cmd`.

## Fase 2 — Incremento 2: *Toon Banding*, Olas de Viento y Micro-Variación del Suelo
- [x] **T2.1:** Implementar cuantización *toon* suave en `light()` de `grass_foliage_nds.gdshader` (`toon_light_steps`, `toon_smoothness`, `toon_shadow_tint`).
- [x] **T2.2:** Implementar *Wind Gust Highlights* en `grass_foliage_nds.gdshader` (`gust_highlight_color`, `gust_highlight_strength`, `gust_scale`, `gust_threshold`).
- [x] **T2.3:** Implementar micro-variación cuantizada en `cyclops_terrain_splat.gdshader` y exponer `@export_group("Micro-Variación Suelo")` en `TerrainSplatManager`.
- [x] **T2.4:** Ampliar `test_cozy_toon_grass_polish.gd` (Incremento 2) y validar `.\test.cmd` → **Pausa para revisión visual del Incremento 2**.
- [x] **T2.5:** Implementar Ruido Orgánico Multi-Escala (2 octavas FBM quintic + modulación de tono/brillo) como alternativa a Voronoi en `grass_foliage_nds.gdshader` y `cyclops_terrain_splat.gdshader` (`organic_fbm_enabled`), sincronizado entre `TerrainFoliageManager` y `TerrainSplatManager`, con tests en `test_cozy_toon_grass_polish.gd`.
- [x] **T2.6:** Aislar completamente modos Legacy y Cozy Toon: crear `grass_foliage_nds_legacy.gdshader` y `cyclops_terrain_splat_legacy.gdshader` desde `development`, intercambiar `Shader` en `TerrainFoliageManager`/`TerrainSplatManager` según `cozy_toon_enabled`, y separar los parámetros `cozy_variation_*` de `voronoi_*`.
- [x] **T2.7:** Mejorar Voronoi en Legacy (`grass_foliage_nds_legacy.gdshader` y `cyclops_terrain_splat_legacy.gdshader`) con *Domain Warping* suave y re-normalización de contraste (`smoothstep(0.24, 0.76, val)`), manteniendo paridad suelo-pasto.
- [x] **T2.8:** Separar controles globales de **Hue** (`global_hue_shift`) y **Saturación** (`global_saturation`) en `TerrainColorParityCore`, `grass_foliage_nds.gdshader`, `cyclops_terrain_splat.gdshader`, `TerrainFoliageManager` y `TerrainSplatManager` con tests.
- [x] **T2.9:** Implementar **Bioma Maestro (`biome_color`) con Compensación de Luminancia Perceptual (`Opción C`)** para Legacy en `TerrainColorParityCore`, `TerrainFoliageManager`, `TerrainSplatManager` y `forest_splat_sandbox.tscn`, con tests unitarios.

## Fase 3 — Incremento 3: Interacción del Jugador y Cierre SDD
- [ ] **T3.1:** Registrar `terrain_player_world_pos` como `shader_globals` en `project.godot` y emitirlo desde `GodotPlayerController` (solo en runtime).
- [ ] **T3.2:** Implementar desplazamiento radial de briznas en `vertex()` de `grass_foliage_nds.gdshader` (`player_interaction_enabled`, `player_interaction_radius`, `player_interaction_strength`) y exponerlo en `TerrainFoliageManager`.
- [ ] **T3.3:** Ampliar `test_cozy_toon_grass_polish.gd` (Incremento 3), actualizar [contexto_proyecto.md](file:///e:/www/Deeply/clone-ffcc/docs/contexto_proyecto.md) y cerrar con `.\gitflow.cmd feature finish 179-cozy-toon-grass-polish`.
