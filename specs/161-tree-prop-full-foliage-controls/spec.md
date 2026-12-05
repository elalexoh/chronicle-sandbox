# Especificación: Controles Completos de Estilo de Follaje por Instancia en `GodotTreeProp`

- **ID**: `161-tree-prop-full-foliage-controls`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Exponer en [godot_tree_prop.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/props/godot_tree_prop.gd) los controles de estilo de follaje (`color`, textura `alpha`, `light_steps` y `leaf_bend_amount`) por instancia individual, manteniendo retrocompatibilidad con los presets de [forest_level.gd](file:///e:/www/Deeply/clone-ffcc/game/levels/forest/forest_level.gd) y sincronizando el color de partículas (`LeafParticles`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Toggles Separados)**: `override_canopy_density` (escala y recorte alfa) y `override_foliage_style` (color, textura, `light_steps`, `leaf_bend_amount`) operan de forma independiente o combinada.
- **RN-02 (Retrocompatibilidad con `forest_level.gd`)**: Si `override_foliage_style` y `override_canopy_density` son `false`, el árbol usa `leaves_material` compartido, respetando los presets de colorimetría de `forest_level.gd`.
- **RN-03 (Aislamiento por Instancia)**: Activar cualquiera de los dos overrides duplica `leaves_material` en `_instance_leaves_material` sin mutar el `.tres` compartido.
- **RN-04 (Sincronización de Partículas)**: Cuando `sync_particle_color_with_leaves` es `true` y `override_foliage_style` está activo, `LeafParticles` toma `foliage_color`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Override de estilo de follaje por instancia
- **Dado** dos instancias de `OakTree` o `SakuraTree`
- **Cuando** la instancia A activa `override_foliage_style = true` con color otoñal, textura personalizada, `light_steps = 3` y `leaf_bend_amount = 1.2`
- **Entonces** solo la instancia A aplica esos uniforms y actualiza sus partículas, sin afectar a la instancia B ni al `.tres` base.

## 4. Casos Borde y Manejo de Errores
- Si `foliage_alpha_texture` es `null`, conserva la textura `alpha` del `leaves_material` base.
- Valores fuera de rango para `light_steps` (`[1.0, 8.0]`) y `leaf_bend_amount` (`[0.0, 2.0]`) se acotan en `TreeCanopyConfig`.
