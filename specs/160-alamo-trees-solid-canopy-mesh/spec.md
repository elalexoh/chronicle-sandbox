# Especificación: Reconstrucción de Copa Sólida para Árboles Álamo (`gnarled_tree` A/B/C)

- **ID**: `160-alamo-trees-solid-canopy-mesh`
- **Estado**: Aprobado
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Aplicar el mismo patrón de copa sólida cerrada del Sakura y `Tree_tree` a las tres variantes de álamos (`gnarled_tree.glb`, `gnarled_tree_b.glb`, `gnarled_tree_c.glb`) en `threes.blend`, reemplazando los planos sueltos actuales (`Float2`) por mallas sólidas densas con `UVMap` (`(0,1)->(0,0)->(1,0)->(1,1)`), trianguladas y sin material fijo en Blender, preservando la silueta esbelta/retorcida de cada variante.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Paridad Geométrica)**: Cada copa (`gnarled_leaves`, `gnarled_tree_b_leaves`, `gnarled_tree_c_leaves`) se construye con lóbulos sólidos subdivididos (`cuts=4..5`), caras separadas (`split_edges`), `UVMap` con winding `[(0,1), (0,0), (1,0), (1,1)]`, triangulada y `0` materiales en Blender.
- **RN-02 (Silueta por Variante)**: Respetar el volumen, altura y distribución de ramas de cada variante (`gnarled_trunk`, `gnarled_tree_b_trunk`, `gnarled_tree_c_trunk`).
- **RN-03 (Compatibilidad `GodotTreeProp`)**: Exportar cada `.glb` centrado en `(0,0,0)` con nodos `trunk` y `leaves`, manteniendo `leaves_alamo_mat.tres` (`leaf_alpha_alamo.png`) y compatibilidad total con `Frondosidad (Copa)` en el Inspector.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Instanciación y materiales en las 3 variantes
- **Dado** `gnarled_tree.tscn`, `gnarled_tree_b.tscn` y `gnarled_tree_c.tscn`
- **Cuando** se instancian en Godot
- **Entonces** cada uno tiene nodos `trunk*` y `leaves*`, `UVMap` completo, `leaves_alamo_mat.tres` aplicado y `override_canopy_density` funcional por instancia.

## 4. Casos Borde y Manejo de Errores
- Mantener respaldo oculto (`*_old`) de las copas anteriores en `threes.blend` sin perder datos.

## 5. Fuera de Alcance (Out of Scope)
- Modificar `olive_tree_a` o `cypress_a`.
