# Plan Técnico: Reconstrucción de Copa Sólida del Árbol Sakura (`sakura_tree`)

- **Spec Asociada**: `specs/158-sakura-tree-solid-canopy-mesh/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
El problema raíz reside en la geometría de `sakura_leaves` dentro de `D:\Frederick\Documentos Respaldo\Blender Projects\threes.blend`: actualmente son 480 planos desconectados con UV `Float2`, mientras que `Tree_tree` (`leaves`) es una malla sólida cerrada de lóbulos cuyas caras fueron separadas (*Split*), mapeadas `0..1` por quad en `UVMap` y trianguladas. Además, `godot_tree_prop.gd` busca un `MeshInstance3D` cuyo nombre empiece por `"leaves"` (`_find_mesh_by_prefix(model, "leaves")`).

La solución se divide en dos fases separadas por una compuerta de aprobación visual:
1. **Fase Blender (Pre-exportación)**:
   - Reconstruir la copa del Sakura en `threes.blend` combinando varios lóbulos sólidos (icosaedros/esferas suavizadas y achatadas en capas superpuestas, imitando la silueta de `sakura_leaves` actual sobre `sakura_trunk`).
   - Aplicar `Split` por cara (cada quad conserva sus 4 vértices en las mismas coordenadas 3D de la superficie sólida), asignar `UVMap` con `(0,0)-(1,1)` por quad, triangular y limpiar materiales.
   - Guardar `threes.blend` y presentar vista previa al usuario para su confirmación.
2. **Fase Exportación y Validación Godot (Post-confirmación)**:
   - Exportar `sakura_trunk` + la copa de hojas (nombrada `leaves` en el export para que `godot_tree_prop.gd` la detecte con `begins_with("leaves")`) hacia `game/assets/models/forest/sakura_tree.glb`.
   - Verificar en headless con un test unitario (`test_sakura_tree_canopy.gd`) que `sakura_tree.tscn` instancia un árbol válido con nodo de hojas con prefijo `leaves` y `leaves_sakura_mat.tres` aplicado.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `D:\Frederick\Documentos Respaldo\Blender Projects\threes.blend` | Modificar | Reconstruir copa sólida del Sakura igual a `Tree_tree` |
| `game/assets/models/forest/sakura_tree.glb` | Modificar (tras confirmación) | Exportar tronco + copa sólida `leaves` |
| `game/tests/unit/test_sakura_tree_canopy.gd` | Crear (tras exportación) | Validar estructura de `sakura_tree.tscn` y aplicación de `leaves_sakura_mat.tres` |
| `docs/contexto_proyecto.md` | Modificar (al cerrar) | Registrar spec `158-sakura-tree-solid-canopy-mesh` |

## 3. Contratos, Modelos e Interfaces
- `godot_tree_prop.gd` (`_find_mesh_by_prefix(model, "leaves")`): requiere que el `MeshInstance3D` de la copa dentro de `sakura_tree.glb` tenga nombre que comience por `leaves` y `trunk` para el tronco.
- `tree_leaves.gdshader`: requiere `UVMap` con coordenadas `[0, 1]` por cara para expandir cada vértice en *billboard*.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Validación en Blender**: Script Python que verifique `unique_3d_positions < total_verts`, `uv_layers == ['UVMap']`, `unit_uv_faces == total_polys` y cero caras degeneradas.
- **Pruebas unitarias Godot (`test_sakura_tree_canopy.gd`)**: Cargar `sakura_tree.tscn` en headless y verificar que `Model` contiene un `MeshInstance3D` con prefijo `trunk` y otro con prefijo `leaves`, y que `leaves_material` (`leaves_sakura_mat.tres`) queda asignado como `surface_override_material(0)`.
- **Suite completa**: Ejecutar `.\test.cmd` tras la exportación.

## 5. Riesgos y Consideraciones Técnicas
- **Prefijo de nombres en `.glb`**: En `threes.blend` ya existe un objeto llamado `leaves` en `(0,0)`. Al exportar el Sakura, renombrar temporalmente o en el grafo de exportación para que el `.glb` tenga `trunk` y `leaves` sin colisionar en `threes.blend`.
