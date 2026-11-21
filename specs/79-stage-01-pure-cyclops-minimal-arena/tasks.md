# Tareas: Stage 1 Pure Cyclops Minimal Arena

- **Spec**: `specs/79-stage-01-pure-cyclops-minimal-arena/spec.md`
- **Plan**: `specs/79-stage-01-pure-cyclops-minimal-arena/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Supresión de Mallas Auxiliares de Godot en Marcadores
- [x] **T01**: Modificar `StageMarkerBase` en `game/src/adapters/stage_map/markers/stage_marker_base.gd` para eliminar por completo la generación de `MeshInstance3D` (`__EditorGizmoHelper`) y primitivas `BoxMesh` en el editor, evitando cualquier bloque o malla nativa instanciada.

## Fase 2: Reconstrucción de Stage 1 con Geometría Pura Cyclops
- [x] **T02**: Modificar `game/levels/tutorial/stage_01_movement.tscn`:
  - Eliminar el nodo `NorthDoorFrame` y sus hijos `LeftPillar`, `RightPillar`, `TopBeam` con sus subrecursos `BoxMesh`.
  - Eliminar los muros perimetrales y curbs para dejar la arena 100% minimalista de 4x4m abierta.
  - Incorporar el marco de la puerta norte en `Decor/CyclopsBlocks` utilizando exclusivamente bloques `CyclopsBlock` (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`).
  - Conservar `Block_Floor_Main` (piso 4x4m), `Block_South_Bridge`, marcadores lógicos de spawn y de reto de salto.

## Fase 3: Pruebas Unitarias, Validación y Documentación
- [x] **T03**: Actualizar/agregar pruebas en `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` para certificar que el Stage 1 no contiene nodos `MeshInstance3D` con mallas primitivas de Godot y que toda su arquitectura visible está basada en `CyclopsBlock`.
- [x] **T04**: Ejecutar suite de pruebas con `.\test.cmd` garantizando 360/360 tests en verde y actualizar `docs/contexto_proyecto.md`.
