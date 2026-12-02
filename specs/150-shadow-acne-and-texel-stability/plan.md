# Plan Técnico: Eliminación de Shadow Acne y Estabilidad de Texels

- **Spec Asociada**: `specs/150-shadow-acne-and-texel-stability/spec.md`
- **Fecha**: 2026-12-02

## 1. Archivos a Modificar
- `game/project.godot`: `directional_shadow/size=4096`, `directional_shadow/size.mobile=4096`.
- Los 7 niveles jugables (`.tscn`): `shadow_bias = 0.12`, `shadow_normal_bias = 2.0`, `shadow_blur = 1.5`.
- `game/src/adapters/godot_character_visual_adapter.gd`: `_blob_shadow_mesh.cast_shadow = SHADOW_CASTING_SETTING_OFF`, `_blob_shadow_material.render_priority = 1`.
- `game/tests/unit/test_directional_shadows_stability.gd`: ampliar aserciones para RN-01..RN-03.
- `docs/contexto_proyecto.md`: registrar Spec 150.
