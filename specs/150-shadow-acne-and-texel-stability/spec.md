# Especificación: Eliminación de Shadow Acne, Resolución 4096 y Desactivación de Cast Shadow en BlobShadow

- **ID**: `150-shadow-acne-and-texel-stability`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Eliminar el titileo residual de sombras al mover la cámara/personaje en todos los niveles aumentando la densidad de texels del shadow map (`4096`), elevando `shadow_bias` (`0.12`), `shadow_normal_bias` (`2.0`) y `shadow_blur` (`1.5`) en los `DirectionalLight3D` para suprimir *shadow acne* en caras planas, y desactivando `cast_shadow` en el `BlobShadow` cilíndrico de `GodotCharacterVisualAdapter`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (`directional_shadow/size = 4096`)**: `game/project.godot` debe configurar `lights_and_shadows/directional_shadow/size=4096` y `lights_and_shadows/directional_shadow/size.mobile=4096`.
- **RN-02 (Bias y Blur Anti-Acne en `DirectionalLight3D`)**: Los 7 niveles jugables deben usar `shadow_bias = 0.12`, `shadow_normal_bias = 2.0` y `shadow_blur = 1.5` en `DirectionalLight3D`.
- **RN-03 (`BlobShadow` sin `cast_shadow`)**: `_blob_shadow_mesh` en `GodotCharacterVisualAdapter` debe usar `SHADOW_CASTING_SETTING_OFF` y `render_priority = 1` en `_blob_shadow_material`.
