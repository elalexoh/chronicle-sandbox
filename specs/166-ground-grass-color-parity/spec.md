# Spec 166: Paridad Exacta de Color y Variaciones entre Suelo y Pasto (Plugin Terrain Splat Brush)

## 1. Problema
En el sistema de terreno y follaje del plugin (`TerrainSplatManager` + `cyclops_terrain_splat.gdshader` y `TerrainFoliageManager` + `grass_foliage_nds.gdshader`), el color del suelo y el color del pasto no coinciden visualmente, ni en el tono base ni en las variaciones orgánicas (Voronoi, ruido macro y pasto seco).

Causas identificadas en los shaders y adaptadores:
1. **Color base y ruido macro (`wind_noise`)**: `grass_foliage_nds.gdshader` calcula `mix(base_color.rgb, tip_color.rgb, tip_mask) * noise` (donde `noise` proviene de `wind_noise` muestreado y cuantizado en 5 bandas con `ceil(noise * 5.0) / 5.0`), mientras que `cyclops_terrain_splat.gdshader` usa `base_tint.rgb` sin multiplicar por `noise`.
2. **Mezcla Voronoi**: `grass_foliage_nds.gdshader` mezcla `(base_color * noise)` con `v_tint` usando `voronoi_strength`, mientras que `cyclops_terrain_splat.gdshader` mezcla `base_tint` sin `noise` y no garantiza sincronización automática con `TerrainFoliageManager`.
3. **Variación de Pasto Seco (Canal B)**: `grass_foliage_nds.gdshader` tiñe con `dry_grass_color.rgb * noise` usando `smoothstep(0.04, clamp(0.15 + dry_edge_softness * 0.85, 0.15, 1.0), raw_splat.b)` y `dry_influence_strength`, mientras que `cyclops_terrain_splat.gdshader` usa `layer_3_tint.rgb` sin `noise` y con una curva `smoothstep(0.04, 0.92, ...)` distinta.
4. **Dirección de sincronización**: `TerrainSplatManager` y `TerrainFoliageManager` mantienen parámetros duplicados en el Inspector sin sincronizar automáticamente el color base, Voronoi y pasto seco desde el follaje hacia el suelo.

## 2. Requerimientos Funcionales
1. **Paridad de Color Base (Raíz del Pasto)**: El color base del suelo (`cyclops_terrain_splat.gdshader`) debe igualarse exactamente al `base_color` del pasto (raíz del tallo) para que la transición suelo-tallo sea invisible, manteniendo el pasto intacto.
2. **Paridad de Variaciones Orgánicas**:
   - El suelo debe aplicar el mismo factor `noise` cuantizado de `wind_noise` (muestreado en `foliage_noise_sample_xz`, equivalente a `v_node_pos_world.xz * 0.04`, con `(n + 2.5) / 3.5` y `ceil(n * 5.0) / 5.0`) sobre su color base antes de mezclar Voronoi, y también sobre el color de pasto seco (`layer_3_tint` / `dry_grass_color`).
   - El suelo debe usar exactamente la misma fórmula Voronoi (`voronoi_scale`, `voronoi_strength`, `voronoi_smoothness`, `voronoi_tint_a`, `voronoi_tint_b`, `voronoi_quantize_steps`) que `grass_foliage_nds.gdshader`.
   - El canal B (pasto seco) del suelo debe usar la misma curva de transición (`dry_edge_softness`, `dry_influence_strength`) y el mismo `dry_grass_color` que el pasto.
3. **Sincronización Automática con Opción de Override**:
   - Por defecto (`sync_colors_from_foliage = true` en `TerrainSplatManager`), `TerrainSplatManager` sincroniza automáticamente `base_tint`, `layer_3_tint` (`dry_grass_color`), `dry_influence_strength`, `dry_edge_softness` y todos los parámetros `voronoi_*` desde `TerrainFoliageManager` (y el `base_color` del preset activo, por defecto `green_grass`).
   - Si el diseñador desactiva `sync_colors_from_foliage` (override manual), `TerrainSplatManager` respeta sus valores propios del Inspector.
   - Al modificar cualquier parámetro visual en `TerrainFoliageManager` en el editor (`@tool`), se notifica automáticamente a `TerrainSplatManager` para actualizar el material del suelo en tiempo real.
4. **Alcance**: Aplica exclusivamente al sistema del plugin (`cyclops_terrain_splat.gdshader`, `TerrainSplatManager`, `TerrainFoliageManager` y `TerrainBrushConfig` / `TerrainColorParityCore` si aplica). No modifica `grass_foliage_nds.gdshader` en apariencia visual ni los shaders legacy de `forest/`.

## 3. Criterios de Aceptación
- Con `sync_colors_from_foliage = true` y los valores por defecto, `ALBEDO` en `cyclops_terrain_splat.gdshader` sobre terreno plano (sin texturas ni splat R/G/A) es matemáticamente idéntico al `ALBEDO` de la base (`tip_mask = 0.0`) de `grass_foliage_nds.gdshader` en cualquier coordenada XZ (verde base, variaciones Voronoi y parches de pasto seco canal B).
- Cambiar `voronoi_*`, `dry_grass_color`, `dry_influence_strength` o `dry_edge_softness` en `TerrainFoliageManager` actualiza inmediatamente el material de `TerrainSplatManager` en `@tool`.
- Desactivar `sync_colors_from_foliage` en `TerrainSplatManager` permite ajustar `base_tint`, `layer_3_tint` y `voronoi_*` manualmente en el suelo sin ser sobrescritos.
- Todas las pruebas unitarias en `.\test.cmd` pasan en verde.
