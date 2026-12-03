# Especificación: Ajuste de Visibilidad en Material de Ráfaga de Fuego (`m_fire_burst.tres`)

- **ID**: `155-fix-fire-burst-material-visibility`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Corregir los parámetros de `m_fire_burst.tres` para que el cilindro `SmCylinderFireBurst` en `animation_showroom_level.tscn` sea claramente visible y luminoso durante toda la ráfaga antes de desvanecerse.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (`Texture_add` completo)**: Configurar `Texture_add` con gradiente de `0.0` a `1.0` (igual que `shader_fire.tres`) para que la llama alcance los tonos HDR brillantes de `Color_Palette`.
- **RN-02 (`dissapear_texture` visible)**: Reemplazar `T_VFX_exp_dissapear.png` en `dissapear_texture` por un `GradientTexture2D` vertical (`0.0 -> 1.0`) para que la erosión barra progresivamente el cilindro sin ocultarlo desde el inicio.
- **RN-03 (Verificación)**: `.\test.cmd` debe pasar en verde.
