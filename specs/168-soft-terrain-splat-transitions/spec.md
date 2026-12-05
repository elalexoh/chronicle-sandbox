# Spec 168: Transiciones Suaves y Orgánicas entre Capas de Terreno (Splatmap)

## 1. Problema
En `cyclops_terrain_splat.gdshader`, la función `_shape_channel()` aplica un `smoothstep(0.5 - edge_softness, 0.5 + edge_softness, ...)` con `edge_softness = 0.18` por defecto y ruido de una sola octava, lo que comprime la transición a una banda estrecha (`0.32..0.68`) y produce bordes afilados entre pasto, camino de tierra, piedra, pasto seco y arena.

## 2. Requerimientos Funcionales
1. **Transición Orgánica Multi-Escala (Sin Escalón Duro)**:
   - Reemplazar el ruido de borde simple en `cyclops_terrain_splat.gdshader` por un ruido multi-escala de 2 octavas (macro `edge_noise_scale` + detalle `edge_noise_scale * 3.1` modulado por `edge_detail_weight`).
   - Ampliar la banda de mezcla por defecto (`edge_softness = 0.42`, rango hasta `0.50`) y suavizar la envolvente `edge_presence` para que el degradado cubra prácticamente todo el rango `[0.0, 1.0]` de la brocha pintada.
2. **Uniformidad en Todas las Capas (`R`, `G`, `B`, `A`)**:
   - Tierra (`R`), empedrado (`G`), pasto seco (`B`) y arena (`A`) reciben la misma transición suave con ruido multi-escala (manteniendo en `B` la compatibilidad con `dry_edge_softness`).
3. **Controles Editables en el Inspector (`TerrainSplatManager`)**:
   - Exponer/actualizar en `@export_group("Acabado de Bordes (NDS)")`: `edge_noise_scale = 0.16`, `edge_noise_strength = 0.28`, `edge_detail_weight = 0.35` (`0.0..0.75`), `edge_softness = 0.42` (`0.05..0.50`) y `nds_quantize_steps = 0.0`.
   - Cualquier cambio en el Inspector actualiza `master_material` en tiempo real (`@tool`).

## 3. Criterios de Aceptación
- Con los valores por defecto, `edge_softness >= 0.40` y `cyclops_terrain_splat.gdshader` utiliza ruido de 2 octavas (`edge_detail_weight`) en `sample_chunk_splat()`.
- Todas las capas (`R`, `G`, `B`, `A`) pasan por transición suave sin escalones duros cuando `nds_pixel_steps < 2.0`.
- `TerrainSplatManager` propaga `edge_noise_scale`, `edge_noise_strength`, `edge_detail_weight` y `edge_softness` al `ShaderMaterial`.
- `.\test.cmd` pasa las pruebas unitarias del nuevo comportamiento.
