# Plan Técnico: Estabilización de Sombras Direccionales

- **Spec Asociada**: `specs/149-stabilize-directional-shadows/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
1. Actualizar `game/project.godot` (`soft_shadow_filter_quality=2`).
2. Actualizar `DirectionalLight3D` en los 7 niveles jugables (`.tscn`) con `directional_shadow_mode = 0`, `directional_shadow_max_distance` acotado (`38.0` o `55.0` en `forest_level.tscn`), `shadow_bias = 0.03` y `shadow_normal_bias = 1.0`.
3. Crear `game/tests/unit/test_directional_shadows_stability.gd` para auditar `project.godot` y los 7 niveles jugables.
4. Ejecutar `.\test.cmd` completo y actualizar `docs/contexto_proyecto.md`.

## 2. Archivos a Crear / Modificar
- `game/project.godot`
- `game/levels/tutorial/tutorial_level.tscn`
- `game/levels/hub/hub_level.tscn`
- `game/levels/hub_town_prototype/hub_town_prototype.tscn`
- `game/levels/poc_sandbox/poc_sandbox.tscn`
- `game/levels/forest/forest_level.tscn`
- `game/src/scenes/showroom/animation_showroom_level.tscn`
- `game/src/scenes/main.tscn`
- `game/tests/unit/test_directional_shadows_stability.gd`
- `docs/contexto_proyecto.md`
