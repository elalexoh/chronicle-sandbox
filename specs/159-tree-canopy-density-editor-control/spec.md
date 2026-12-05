# Especificación: Control de Frondosidad de Copa por Instancia en Editor

- **ID**: `159-tree-canopy-density-editor-control`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Permitir al Game/Level Designer ajustar qué tan tupida o rala se ve la copa de cualquier árbol (`GodotTreeProp`: `SakuraTree`, `OakTree`, `BroadTree`, `GnarledTree*`) directamente desde el Inspector de Godot, por instancia individual, sin modificar el recurso `.tres` compartido ni las mallas `.glb`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Dos Controles Complementarios)**:
  - `canopy_leaves_scale` (`0.3` a `2.5`): controla `leaves_scale` en `tree_leaves.gdshader` (tamaño de cada racimo de hojas).
  - `canopy_alpha_cutout` (`0.1` a `0.95`, por defecto `0.5`): controla `alpha_cutout` (`ALPHA_SCISSOR_THRESHOLD`) en `tree_leaves.gdshader` (grosor/raleado de las hojas).
- **RN-02 (Aislamiento por Instancia)**: Cuando `override_canopy_density` está activo (`true`), `GodotTreeProp` debe duplicar el `ShaderMaterial` en memoria para esa instancia específica, evitando mutar el `.tres` compartido entre otros árboles de la escena.
- **RN-03 (Retrocompatibilidad por Defecto)**: Si `override_canopy_density` es `false` (por defecto), el árbol usa el `leaves_material` compartido intacto y el shader conserva `alpha_cutout = 0.5`.
- **RN-04 (Live Preview `@tool`)**: Los cambios en el Inspector deben reflejarse inmediatamente en el viewport 3D del editor.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Ajuste individual sin contaminar otras instancias
- **Dado** dos instancias de `SakuraTree` en la misma escena compartiendo `leaves_sakura_mat.tres`
- **Cuando** en la instancia A se activa `override_canopy_density = true` con `canopy_leaves_scale = 0.85` y `canopy_alpha_cutout = 0.68`
- **Entonces** la instancia A muestra su material único con esos valores, mientras la instancia B y `leaves_sakura_mat.tres` conservan sus valores originales.

### Escenario 2: Clamping de valores fuera de rango
- **Dado** valores extremos pasados a `TreeCanopyConfig`
- **Cuando** se calculan los parámetros efectivos
- **Entonces** `leaves_scale` se acota a `[0.3, 2.5]` y `alpha_cutout` a `[0.1, 0.95]`.

## 4. Casos Borde y Manejo de Errores
- Si `leaves_material` es `null` o no es `ShaderMaterial`, `GodotTreeProp` no debe lanzar errores al cambiar los exports.

## 5. Fuera de Alcance (Out of Scope)
- Modificar geometría `.glb` o añadir sliders de subdivisión en runtime.
