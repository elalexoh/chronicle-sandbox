# Plan 168: Transiciones Suaves y Orgánicas entre Capas de Terreno

## 1. Archivos Afectados
1. **Shader (`game/src/shaders/terrain/cyclops_terrain_splat.gdshader`)**:
   - Agregar `uniform float edge_detail_weight : hint_range(0.0, 0.75, 0.05) = 0.35;`.
   - Actualizar defaults: `edge_noise_scale = 0.16`, `edge_noise_strength = 0.28`, `edge_softness = 0.42`.
   - Agregar `_tri_organic_noise(vec2 p)` que combina `_tri_value_noise(p)` + `edge_detail_weight * _tri_value_noise(p * 3.1 + vec2(17.3, 9.2))`, normalizado por `(1.0 + edge_detail_weight)`.
   - Suavizar `edge_presence` en `_shape_channel` (`smoothstep(0.0, 0.25, raw_val) * (1.0 - smoothstep(0.75, 1.0, raw_val))`) y aplicar `n * 0.55` también en el canal B (`dry_blend`) para bordes orgánicos uniformes.
2. **Adaptador (`game/src/adapters/terrain/terrain_splat_manager.gd`)**:
   - Actualizar defaults de `edge_noise_scale` (`0.16`), `edge_noise_strength` (`0.28`), `edge_softness` (`0.42`, rango `0.05..0.50`).
   - Agregar `@export_range(0.0, 0.75, 0.05) var edge_detail_weight: float = 0.35` y enviarlo a `master_material` en `apply_to_material()`.
3. **Pruebas (`game/tests/unit/test_soft_terrain_splat_transitions.gd`)**:
   - Verificar defaults suaves en `TerrainSplatManager`, propagación de `edge_detail_weight` y `edge_softness` al `ShaderMaterial`, y presencia del ruido multi-escala en `cyclops_terrain_splat.gdshader`.
