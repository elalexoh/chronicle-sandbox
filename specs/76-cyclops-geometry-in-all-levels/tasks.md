# Tareas: Sustitución de Mallas Nativas por Geometría Cyclops Editor-Friendly en Tutorial, Showroom y Hub

- **Spec**: `specs/76-cyclops-geometry-in-all-levels/spec.md`
- **Plan**: `specs/76-cyclops-geometry-in-all-levels/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Geometría Cyclops Editor-Friendly en Tutorial (Prioridad 1)
- [x] **T01**: Extender `stage_01_movement.tscn` en `Decor/CyclopsBlocks` con bloques `CyclopsBlock` cúbicos para escalones (`Block_Step_Low_05m`, `Block_Step_Mid_10m`, `Block_Step_High_15m`), muros perimetrales (`Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, `Block_Wall_North_Right`) y bordillos (`Block_Curb_South_Left`, `Block_Curb_South_Right`).
- [x] **T02**: Asegurar en `GodotArenaBuilderAdapter` (`godot_arena_builder_adapter.gd`) que las funciones `build_floor`, `build_wall` y `build_elevation_block` supriman incondicionalmente la creación de `MeshInstance3D` visibles si la escena o layout contiene geometría Cyclops.

## Fase 2: Geometría Cyclops Editor-Friendly en Showroom (Prioridad 2)
- [x] **T03**: Reestructurar `animation_showroom_level.tscn` incorporando un nodo raíz de Cyclops `CyclopsBlocks` que contenga `Block_0` con material y colisión, visible directamente en el editor 3D de Godot.
- [x] **T04**: Modificar `animation_showroom_level.gd` para erradicar la instanciación dinámica en runtime o modo `@tool` de `ShowroomPlatform` y su `CylinderMesh`, delegando la plataforma al nodo `CyclopsBlocks`.

## Fase 3: Geometría Cyclops Editor-Friendly en Hub Central (Prioridad 3)
- [x] **T05**: Reemplazar en `hub_level.tscn` el nodo `Ground` (`PlaneMesh` y `BoxShape3D`) por un contenedor `CyclopsBlocks` y bloque `CyclopsBlock` de 32x32 m con material y colisión nativa de Cyclops.

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [x] **T06**: Crear suite de pruebas unitarias `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` verificando la presencia de nodos `CyclopsBlocks`, la detección de `has_cyclops_geometry` y la ausencia de mallas nativas procedurales en los tres niveles.
- [x] **T07**: Ejecutar la suite completa de pruebas unitarias con `.\test.cmd` garantizando que los 355+ tests pasen al 100% en verde.
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` registrando la arquitectura de niveles con Cyclops Editor-Friendly y marcar como completada la Spec 76.
