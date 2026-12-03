# Plan Técnico: Reversión de Variante de Shader Ráfaga de Fuego

- **Spec Asociada**: `specs/157-revert-fire-burst-shader-variant/spec.md`
- **Fecha**: 2026-12-02

## 1. Archivos Eliminados / Modificados
- Eliminar `game/src/scenes/showroom/s_fire_burst.tres`
- Eliminar `game/src/scenes/showroom/m_fire_burst.tres`
- Eliminar `game/tests/unit/test_vfx_fire_burst_shader.gd` (+ `.uid`)
- Limpiar `SmCylinderFireBurst` de `game/src/scenes/showroom/animation_showroom_level.tscn`
- Limpiar fila de `docs/contexto_proyecto.md`
