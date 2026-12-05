# Tareas: Reconstrucción de Copa Sólida del Árbol Sakura (`sakura_tree`)

- **Spec**: `specs/158-sakura-tree-solid-canopy-mesh/spec.md`
- **Plan**: `specs/158-sakura-tree-solid-canopy-mesh/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Reconstrucción en Blender (Sin Exportar)
- [x] **T01**: Reconstruir `sakura_leaves` en `threes.blend` como malla sólida cerrada en capas (silueta Sakura), con caras separadas, `UVMap` `0..1` por cara, triangulada y sin material fijo.
- [x] **T02**: Verificar métricas de topología/UV en Blender (`unique_3d_positions < total_verts`, `UVMap` completo) y mostrar captura/resumen al usuario para confirmación.

## Fase 2: Exportación y Validación Godot (Solo tras confirmación del usuario)
- [x] **T03**: Exportar `sakura_trunk` (como `trunk`) y `sakura_leaves` (como `leaves`) a `game/assets/models/forest/sakura_tree.glb`.
- [x] **T04**: Crear prueba unitaria `game/tests/unit/test_sakura_tree_canopy.gd` y ejecutar `.\test.cmd` en verde.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md` (cierre de rama gitflow pendiente de limpieza de cambios previos en working tree).
