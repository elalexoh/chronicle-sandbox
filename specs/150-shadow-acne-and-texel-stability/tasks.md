# Tareas: Eliminación de Shadow Acne y Estabilidad de Texels

- **Spec**: `specs/150-shadow-acne-and-texel-stability/spec.md`
- **Plan**: `specs/150-shadow-acne-and-texel-stability/plan.md`

## Tareas
- [x] **T01**: Configurar `directional_shadow/size=4096` en `game/project.godot`.
- [x] **T02**: Ajustar `shadow_bias = 0.12`, `shadow_normal_bias = 2.0` y `shadow_blur = 1.5` en los 7 niveles jugables (`.tscn`).
- [x] **T03**: Desactivar `cast_shadow` y elevar `render_priority = 1` en `BlobShadow` de `game/src/adapters/godot_character_visual_adapter.gd`.
- [x] **T04**: Ampliar `game/tests/unit/test_directional_shadows_stability.gd`, ejecutar `.\test.cmd`, actualizar `docs/contexto_proyecto.md` y cerrar `feature/150-shadow-acne-and-texel-stability`.
