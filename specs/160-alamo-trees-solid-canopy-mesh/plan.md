# Plan Técnico: Reconstrucción de Copa Sólida para Árboles Álamo (`gnarled_tree` A/B/C)

- **Spec Asociada**: `specs/160-alamo-trees-solid-canopy-mesh/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
Reconstruir `gnarled_leaves`, `gnarled_tree_b_leaves` y `gnarled_tree_c_leaves` en `D:\Frederick\Documentos Respaldo\Blender Projects\threes.blend` usando el mismo generador `bmesh` de lóbulos sólidos densos + `split_edges` + `UVMap` con winding `Tree_tree` + triangulación + exportación centrada en `(0,0,0)` con nombres `trunk` y `leaves` hacia `game/assets/models/forest/gnarled_tree.glb`, `gnarled_tree_b.glb` y `gnarled_tree_c.glb`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `D:\Frederick\Documentos Respaldo\Blender Projects\threes.blend` | Modificar | Reconstruir 3 copas de álamo |
| `game/assets/models/forest/gnarled_tree.glb` | Modificar | Exportar variante A |
| `game/assets/models/forest/gnarled_tree_b.glb` | Modificar | Exportar variante B |
| `game/assets/models/forest/gnarled_tree_c.glb` | Modificar | Exportar variante C |
| `game/tests/unit/test_alamo_trees_canopy.gd` | Crear | Validar las 3 variantes en Godot |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |

## 3. Estrategia de Pruebas
- Verificación en Blender de `unique_3d_positions < total_verts`, `UVMap`, `avg_tri_area <= 0.10`.
- Prueba unitaria Godot (`test_alamo_trees_canopy.gd`) + `.\test.cmd`.
