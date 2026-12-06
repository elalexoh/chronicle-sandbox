# Especificación: Controles de Estilo y Color por Instancia en Props de Prado (`GodotMeadowProp`)

- **ID**: `180-meadow-prop-foliage-style-controls`
- **Estado**: Borrador
- **Fecha**: 2026-12-06

## 1. Objetivo y Resumen
Permitir que cualquier instancia de `GodotMeadowProp` (en particular `bush_green.tscn` y el resto de props de prado con hojas que usan `tree_leaves.gdshader`) pueda sobreescribir desde el Inspector de Godot su color y los parámetros del shader de hojas (`leaves_scale`, `alpha_cutout`, `leaf_bend_amount`, `light_steps` y textura `alpha`) de forma reactiva (`@tool`) y **aislada por instancia**, sin modificar jamás el modelo `.glb` original ni el recurso compartido `leaves_bush_mat.tres`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Aislamiento por Instancia)**: Cuando `override_foliage_style` está activo (`true`), el adaptador debe duplicar el material base en una copia privada de instancia (`ShaderMaterial.duplicate()`) antes de aplicar los parámetros. Ni el recurso `.tres` compartido ni las mallas del `.glb` original ni otras instancias en escena deben verse alteradas.
- **RN-02 (Compatibilidad por Defecto)**: Cuando `override_foliage_style` está desactivado (`false`) y `override_leaves_material` es `null`, el prop conserva exactamente el comportamiento actual usando el material base compartido correspondiente (`leaves_bush_mat.tres`, `leaves_lettuce_mat.tres` o `leaves_apple_mat.tres`).
- **RN-03 (Prioridad de Material Explícito)**: Si `override_leaves_material` está asignado, tiene prioridad como material base; si además `override_foliage_style` está activo, se duplica ese material antes de aplicar los parámetros de instancia para no mutar el recurso asignado.
- **RN-04 (Validación Pura en Core)**: Los límites y la resolución de parámetros (`leaves_scale` en `[0.05, 2.5]`, `alpha_cutout` en `[0.1, 0.95]`, `leaf_bend_amount` en `[0.0, 2.0]`, `light_steps` en `[1.0, 8.0]`, y `color`) se validan en una clase pura `RefCounted` (`MeadowPropFoliageConfig`) sin dependencia de `SceneTree`.
- **RN-05 (Live Preview `@tool`)**: Los setters `@export` en `GodotMeadowProp` deben re-aplicar el material en tiempo real dentro del editor 3D de Godot.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Personalizar color y shader en una instancia de `bush_green.tscn`
- **Dado** dos instancias `BushA` y `BushB` de `bush_green.tscn` en una escena.
- **Cuando** en `BushA` se activa `override_foliage_style = true` con `foliage_color = Color(0.365, 0.659, 0.176, 1.0)`, `foliage_leaves_scale = 0.35`, `foliage_light_steps = 5.0` y `foliage_leaf_bend_amount = 0.7`.
- **Entonces** `BushA` recibe un `ShaderMaterial` único con esos valores, mientras `BushB` y `leaves_bush_mat.tres` conservan intactos sus valores originales (`Color(0.24, 0.36, 0.22, 1.0)`, `leaves_scale = 0.22`, `light_steps = 4.0`).

### Escenario 2: Desactivar el override restaura el material compartido
- **Dado** una instancia `BushA` con `override_foliage_style = true`.
- **Cuando** se cambia `override_foliage_style = false`.
- **Entonces** `BushA` vuelve a usar el material compartido `leaves_bush_mat.tres` sin mutarlo.

### Escenario 3: Clamping seguro de parámetros en Core
- **Dado** valores fuera de rango en `MeadowPropFoliageConfig` (ej. `leaves_scale = -1.0` o `light_steps = 20.0`).
- **Cuando** se resuelven los parámetros.
- **Entonces** se acotan automáticamente a sus rangos válidos (`[0.05, 2.5]` y `[1.0, 8.0]`).

## 4. Casos Borde y Manejo de Errores
- Si el material base `.tres` no existe o no es un `ShaderMaterial`, `apply_leaf_materials()` no debe lanzar errores y debe omitir la asignación de parámetros shader.
- Si `foliage_alpha_texture` es `null`, se conserva la textura `alpha` del material base duplicado (no se borra).

## 5. Fuera de Alcance (Out of Scope)
- Modificar los valores del recurso compartido `leaves_bush_mat.tres` o re-exportar archivos `.glb` de Blender.
- Añadir colisión física o partículas de hojas a `GodotMeadowProp`.
- Modificar `forest_splat_sandbox.tscn` automáticamente (el usuario probará primero con `bush_green`).
