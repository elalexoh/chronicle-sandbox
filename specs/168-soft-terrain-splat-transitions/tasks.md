# Tasks 168: Transiciones Suaves y Orgánicas entre Capas de Terreno

- [x] **T1**: Actualizar `game/src/shaders/terrain/cyclops_terrain_splat.gdshader` con ruido orgánico de 2 octavas (`_tri_organic_noise`, `edge_detail_weight`), banda amplia (`edge_softness = 0.42`) y transición suave uniforme en `R`, `G`, `B`, `A`.
- [x] **T2**: Actualizar `game/src/adapters/terrain/terrain_splat_manager.gd` para exponer `edge_detail_weight` y los nuevos defaults suaves (`edge_noise_scale = 0.16`, `edge_noise_strength = 0.28`, `edge_softness = 0.42` hasta `0.50`) propagados a `master_material`.
- [x] **T3**: Crear `game/tests/unit/test_soft_terrain_splat_transitions.gd`, actualizar `docs/contexto_proyecto.md` y ejecutar `.\test.cmd`.
