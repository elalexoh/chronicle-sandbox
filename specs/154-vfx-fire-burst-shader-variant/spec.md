# Especificación: Variación de Shader VFX — Ráfaga de Fuego con Desvanecimiento Breve

- **ID**: `154-vfx-fire-burst-shader-variant`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Crear una variación del `VisualShader` de fuego (`s_firestatick.tres`) orientada a una **ráfaga de fuego breve que se desvanece rápidamente** (`s_fire_burst.tres`), acompañada de un `ShaderMaterial` preconfigurado (`m_fire_burst.tres`) y un nodo de ejemplo (`SmCylinderFireBurst`) en `animation_showroom_level.tscn`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (VisualShader Variante)**: Crear `game/src/scenes/showroom/s_fire_burst.tres` (`VisualShader`) manteniendo `modes/cull = 2` (Disabled), `flags/unshaded = true`, `flags/depth_prepass_alpha = true`, desplazamiento de vértices y la paleta HDR de `s_firestatick.tres`.
- **RN-02 (Control Manual + Auto-Loop Opcional)**: El shader debe exponer `AutoLoop` (`bool`, por defecto `true`), `BurstDuration` (`float`, por defecto `0.75` s) y `BurstProgress` (`float` `0.0..1.0`). Con `AutoLoop = true` cicla automáticamente con `TIME`; con `AutoLoop = false` obedece `BurstProgress` para animarse desde `AnimationPlayer` o `Tween`.
- **RN-03 (Panning Rápido y Erosión con Borde Brillante)**: La ráfaga debe combinar panning rápido en UV (`Speed` por defecto `Vector2(0.0, 2.8)`) y erosión/dissolve progresivo usando `dissapear_texture`, resaltando el borde de disolución con `EdgeColor` / `EdgeIntensity` antes de desvanecerse por completo al final del ciclo.
- **RN-04 (ShaderMaterial Preconfigurado)**: Crear `game/src/scenes/showroom/m_fire_burst.tres` (`ShaderMaterial`) asignando `s_fire_burst.tres`, `T_Noise_HU85k.png` en `Texture_base`, `T_VFX_exp_dissapear.png` en `dissapear_texture` y los gradientes de fuego HDR.
- **RN-05 (Ejemplo en Showroom)**: Añadir en `game/src/scenes/showroom/animation_showroom_level.tscn` un nodo `SmCylinderFireBurst` (`MeshInstance3D`) usando `sm_cylinder.obj` y `m_fire_burst.tres` sin alterar los nodos existentes (`SmCylinder`).
- **RN-06 (Verificación Headless)**: Incluir prueba unitaria en `game/tests/unit/test_vfx_fire_burst_shader.gd` que valide la carga del `VisualShader`, del `ShaderMaterial` y la presencia del nodo en `animation_showroom_level.tscn`, ejecutada con `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Carga válida de `s_fire_burst.tres` y `m_fire_burst.tres`
- **Dado** los recursos `res://src/scenes/showroom/s_fire_burst.tres` y `res://src/scenes/showroom/m_fire_burst.tres`
- **Cuando** se cargan desde Godot
- **Entonces** `s_fire_burst.tres` es un `VisualShader` sin errores de compilación/parseo y `m_fire_burst.tres` es un `ShaderMaterial` con `shader == s_fire_burst.tres` y las texturas asignadas.

### Escenario 2: Ejemplo visible en el Showroom
- **Dado** la escena `res://src/scenes/showroom/animation_showroom_level.tscn`
- **Cuando** se instancia la escena
- **Entonces** existe el nodo `SmCylinderFireBurst` (`MeshInstance3D`) con `sm_cylinder.obj` y `m_fire_burst.tres` en `material_override`.

### Escenario 3: Suite de pruebas headless en verde
- **Dado** el proyecto con los nuevos recursos y el test unitario
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** todas las pruebas pasan sin errores ni regresiones.

## 4. Casos Borde y Manejo de Errores
- **`BurstDuration <= 0`**: En el grafo del shader se aplica `max(BurstDuration, 0.05)` para evitar división por cero cuando `AutoLoop = true`.
- **`BurstProgress` fuera de rango**: Se aplica `clamp(BurstProgress, 0.0, 1.0)` cuando `AutoLoop = false`.
- **Preservación de `SmCylinder` existente**: No sobrescribir el `Material Override` ni la posición de `SmCylinder` en `animation_showroom_level.tscn`.

## 5. Fuera de Alcance (Out of Scope)
- Integración con `MagicCasterCore` o habilidades de combate del jugador.
- Creación de partículas GPUParticles3D adicionales.
