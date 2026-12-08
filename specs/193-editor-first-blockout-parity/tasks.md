# Tareas: Paridad 1:1 de Maqueta Editor-First en Elementos Interactivos

- **Spec**: `specs/193-editor-first-blockout-parity/spec.md`
- **Plan**: `specs/193-editor-first-blockout-parity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 0: Gitflow
- [x] **T00**: Iniciar rama `.\gitflow.cmd feature start 193-editor-first-blockout-parity` desde `development`.

## Fase 1: Helper Compartido y Marcadores
- [x] **T01**: Añadir `_enter_tree()` y `build_blockout_preview_node(...)` en `game/src/adapters/stage_map/markers/stage_marker_base.gd`.
- [x] **T02**: Actualizar `carryable_marker.gd`, `weight_switch_marker.gd` y `crystal_pedestal_marker.gd` para usar maquetas sólidas 1:1 con su código de color y `Label3D`.

## Fase 2: Pruebas y Cierre
- [x] **T03**: Agregar pruebas unitarias en `game/tests/unit/test_editor_first_scenes_audit.gd`.
- [x] **T04**: Ejecutar `.\test.cmd`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 193-editor-first-blockout-parity`.
