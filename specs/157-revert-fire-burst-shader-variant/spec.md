# Especificación: Reversión de Variante de Shader Ráfaga de Fuego

- **ID**: `157-revert-fire-burst-shader-variant`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Eliminar `s_fire_burst.tres`, `m_fire_burst.tres`, el nodo `SmCylinderFireBurst` de `animation_showroom_level.tscn` y `test_vfx_fire_burst_shader.gd` a petición del usuario, manteniendo intactos sus recursos propios (`SmCylinder`, `SmSphere`, `shader_fire.tres`, `s_firestatick.tres`) y los assets de la Spec 153.
