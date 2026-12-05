# Tasks 166: Paridad Exacta de Color y Variaciones entre Suelo y Pasto

- [x] **T1**: Crear `game/src/core/terrain/terrain_color_parity_core.gd` (`RefCounted`) con la lógica pura de cálculo de paridad de color (noise cuantizado, Voronoi, pasto seco) y construcción de parámetros sincronizados.
- [x] **T2**: Actualizar `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` para replicar exactamente `wind_noise` cuantizado (`foliage_noise_origin_xz`), mezcla Voronoi sobre `c_base * grass_noise`, y transición de pasto seco (`dry_influence_strength`, `dry_edge_softness`, `c_3 * grass_noise`).
- [x] **T3**: Actualizar `game/src/adapters/terrain/terrain_foliage_manager.gd` para exponer `active_ground_sync_preset`, `get_ground_parity_params()` y notificar automáticamente a `TerrainSplatManager` al cambiar colores/Voronoi/pasto seco.
- [x] **T4**: Actualizar `game/src/adapters/terrain/terrain_splat_manager.gd` para agregar `@export_group("Paridad con Pasto")` (`sync_colors_from_foliage`, `sync_from_foliage_now`), `sync_from_foliage_manager()` y sincronización inicial en `_ready()` sin bucles recursivos.
- [x] **T5**: Crear `game/tests/unit/test_ground_grass_color_parity.gd`, actualizar `docs/contexto_proyecto.md` (Matriz Canónica) y ejecutar `.\test.cmd` verificando 100% en verde.
