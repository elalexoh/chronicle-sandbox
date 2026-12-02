# Especificación: Estabilización de Sombras Direccionales (Eliminación de Shadow Swimming)

- **ID**: `149-stabilize-directional-shadows`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Eliminar la vibración / titileo de sombras (*shadow swimming / texel shimmering*) que aparece al mover el personaje y la cámara dentro de los niveles con `SubViewport` pixelado, optimizando el filtrado PCF en `project.godot` y la configuración de `DirectionalLight3D` (`directional_shadow_mode = 0` Orthogonal, `directional_shadow_max_distance` acotado y bias estable) en todos los niveles jugables.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Filtrado PCF Suave en `project.godot`)**:
  - `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality=2` (PCF suave) para evitar aliasing de 1 píxel en los bordes de sombra al submuestrear en `SubViewport`.
- **RN-02 (`DirectionalLight3D` Estable en Niveles Jugables)**:
  - Todo `DirectionalLight3D` con `shadow_enabled = true` en los niveles jugables (`tutorial_level.tscn`, `hub_level.tscn`, `hub_town_prototype.tscn`, `poc_sandbox.tscn`, `forest_level.tscn`, `animation_showroom_level.tscn`, `main.tscn`) debe usar:
    - `directional_shadow_mode = 0` (`SHADOW_ORTHOGONAL`, mapa único sin saltos entre cascadas PSSM).
    - `directional_shadow_max_distance` acotado (`35.0`–`55.0` m según tamaño del nivel; `55.0` m en `forest_level.tscn`, `38.0` m en arenas compactas) para maximizar densidad de texels.
    - `shadow_bias = 0.03` y `shadow_normal_bias = 1.0` para evitar *shadow acne* sin *peter-panning*.
- **RN-03 (Auditoría Automatizada)**:
  - Un test automatizado (`test_directional_shadows_stability.gd`) debe verificar `project.godot` y los 7 niveles jugables para asegurar que ningún nivel vuelve a usar `PSSM 4-Splits` (`directional_shadow_mode` sin definir / `2`) ni distancias excesivas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Sombras estables al mover la cámara
- **Dado** cualquier nivel jugable cargado,
- **Cuando** se inspecciona su `DirectionalLight3D` y `project.godot`,
- **Entonces** `soft_shadow_filter_quality` es `2` y todos los `DirectionalLight3D` con sombras usan modo `Orthogonal` (`0`) y `directional_shadow_max_distance <= 60.0`.
