# Especificación: Reconstrucción de Copa Sólida del Árbol Sakura (`sakura_tree`)

- **ID**: `158-sakura-tree-solid-canopy-mesh`
- **Estado**: Aprobado (Fase 1 Blender pendiente de confirmación visual antes de exportar)
- **Fecha**: 2026-12-04

## 1. Objetivo y Resumen
Corregir la malla de hojas (`sakura_leaves`) del árbol Sakura en `threes.blend` para que siga exactamente el mismo patrón geométrico y de UVs que el árbol original `Tree_tree` (`leaves` / `tree.glb`): una **malla sólida cerrada** de copa cuyas caras están separadas (*Split*) con UV `0..1` por cara en `UVMap` y triangulada, de modo que el shader `tree_leaves.gdshader` en Godot expanda cada cara en un *billboard* denso y sin huecos.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Paridad de Malla con `Tree_tree`)**: `sakura_leaves` debe construirse a partir de una malla sólida cerrada (sin planos sueltos flotando con huecos), con todas sus caras separadas (*Edge/Face Split* conservando posiciones 3D compartidas en las esquinas), triangulada y con capa UV estándar llamada `UVMap` donde cada cara cubre el rango `[0, 1] x [0, 1]`.
- **RN-02 (Silueta del Sakura)**: La copa reconstruida debe mantener la silueta amplia, baja y en capas característica del Sakura (`~9.0m x 7.4m x 3.9m` sobre `sakura_trunk`), sin alterar `sakura_trunk`.
- **RN-03 (Material Delegado a Godot)**: La malla `sakura_leaves` en Blender no debe depender de un material fijo (`SakuraPinkMat` removido o limpio para que Godot aplique `leaves_sakura_mat.tres` mediante `godot_tree_prop.gd`).
- **RN-04 (Compuerta de Confirmación en Blender)**: **No** se debe exportar `game/assets/models/forest/sakura_tree.glb` hasta que el usuario inspeccione y apruebe visualmente el modelo en `threes.blend`.
- **RN-05 (Compatibilidad Godot `godot_tree_prop.gd`)**: Al exportar `sakura_tree.glb`, el nodo de hojas debe mantener el prefijo `leaves` (o `sakura_leaves` si `godot_tree_prop.gd` / la escena lo requiere — verificar prefijo `"leaves"` en `godot_tree_prop.gd`: `_find_mesh_by_prefix(model, "leaves")` exige que el nombre empiece por `leaves`!).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Geometría sólida con caras separadas en Blender
- **Dado** `threes.blend` abierto con `sakura_trunk` y `sakura_leaves`
- **Cuando** se reconstruye `sakura_leaves` como malla sólida en capas, con caras separadas, UV `0..1` por cara en `UVMap` y triangulada
- **Entonces** el número de posiciones 3D únicas es significativamente menor que el total de vértices (vértices compartidos en esquina, igual que `leaves` de `Tree_tree`) y cada triángulo tiene UVs en `[0, 1]`.

### Escenario 2: Compuerta de no exportación prematura
- **Dado** el modelo `sakura_leaves` reconstruido en `threes.blend`
- **Cuando** el usuario aún no ha confirmado el resultado en Blender
- **Entonces** `game/assets/models/forest/sakura_tree.glb` permanece intacto sin sobrescribirse.

### Escenario 3: Exportación e integración en Godot (post-confirmación)
- **Dado** la aprobación visual del usuario en Blender
- **Cuando** se exporta `sakura_tree.glb` y se carga `sakura_tree.tscn`
- **Entonces** `godot_tree_prop.gd` aplica `leaves_sakura_mat.tres` (`tree_leaves.gdshader`) sobre el mesh de hojas sin errores y `.\test.cmd` pasa en verde.

## 4. Casos Borde y Manejo de Errores
- **Nombre del nodo de hojas en `.glb`**: `godot_tree_prop.gd` usa `_find_mesh_by_prefix(model, "leaves")`. Si el objeto en Blender se llama `sakura_leaves`, su nombre en Godot empieza por `sakura_`, no por `leaves` — se debe asegurar que el objeto exportado se llame `leaves` (o `leaves_sakura`) para que `godot_tree_prop.gd` aplique `leaves_sakura_mat.tres` automáticamente.
- **Capa UV**: Si la capa UV se llama `Float2` en vez de `UVMap`, o tiene múltiples capas UV, debe quedar únicamente `UVMap`.

## 5. Fuera de Alcance (Out of Scope)
- Modificar `gnarled_tree`, `gnarled_tree_b`, `gnarled_tree_c`, `olive_tree_a` o `cypress_a` en esta spec (se atenderán por separado después del Sakura).
- Cambios al shader `tree_leaves.gdshader`.
