# Plan Técnico: Sustitución de Mallas Nativas por Geometría Cyclops Editor-Friendly en Tutorial, Showroom y Hub

- **Spec Asociada**: `specs/76-cyclops-geometry-in-all-levels/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
Para cumplir la directiva **Editor-First & Designer-Friendly** sin código procedural de mallas:
1. **Showroom (`animation_showroom_level.tscn` & `animation_showroom_level.gd`)**:
   - Reemplazar la instanciación de `ShowroomPlatform` (`CylinderMesh`) en el script `@tool` por la estructuración canónica de Cyclops en la escena: un nodo contenedor `CyclopsBlocks` como hijo de la raíz que aloja `Block_0` (malla cilíndrica/octogonal estilizada de Cyclops con `MeshVectorData`).
   - Modificar `animation_showroom_level.gd` para que en lugar de crear un `MeshInstance3D` procedural, obtenga defensivamente el nodo `CyclopsBlocks` y aplique materiales o transformaciones únicamente si es requerido, o respete enteramente la geometría serializada.
2. **Tutorial Stage 01 (`stage_01_movement.tscn`)**:
   - Añadir dentro del nodo `Decor/CyclopsBlocks` los bloques `CyclopsBlock` con `MeshVectorData` cúbicos para:
     - Escalón bajo: `Block_Step_Low_05m` (3.6 x 0.55 x 2.8 m en X=2.4, Y=0.275, Z=-1.6)
     - Escalón medio: `Block_Step_Mid_10m` (2.4 x 0.45 x 2.2 m en X=-2.6, Y=0.225, Z=0.8)
     - Escalón alto: `Block_Step_High_15m` (2.4 x 0.9 x 2.2 m en X=-2.6, Y=0.45, Z=-1.8)
     - Muro Oeste: `Block_Wall_West` (0.5 x 5.5 x 11.0 m en X=-6.2, Y=2.75, Z=0.0)
     - Muro Este: `Block_Wall_East` (0.5 x 5.5 x 11.0 m en X=6.2, Y=2.75, Z=0.0)
     - Muros Norte: `Block_Wall_North_Left` y `Block_Wall_North_Right` (4.6 x 5.5 x 0.5 m)
     - Bordillos Sur: `Block_Curb_South_Left` y `Block_Curb_South_Right` (4.6 x 0.7 x 0.5 m)
   - Mantener los nodos marcadores (`FloorAreaMarker`, `WallMarker`, `ElevationBlockMarker`) con su semántica para la lógica del Core, asegurando que `GodotArenaBuilderAdapter` suprima la creación de `MeshInstance3D` visibles en presencia de Cyclops.
3. **Hub Central (`hub_level.tscn`)**:
   - Eliminar el nodo `Ground` con `PlaneMesh_ground`.
   - Incorporar un contenedor `CyclopsBlocks` con un bloque de suelo `Block_Floor_Hub` de 32x32 m (serializado con `MeshVectorData` y texturizado para NDS), proporcionando superficie sólida y visible en el editor.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/scenes/showroom/animation_showroom_level.tscn` | Modificar | Estructurar `CyclopsBlocks` con `Block_0` serializado con material y colisión. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Eliminar generación procedural de `ShowroomPlatform` y su `CylinderMesh`. |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Agregar bloques `CyclopsBlock` para escalones y muros en `Decor/CyclopsBlocks`. |
| `game/levels/hub/hub_level.tscn` | Modificar | Reemplazar `Ground` (`PlaneMesh`) por contenedor `CyclopsBlocks` y `Block_Floor_Hub`. |
| `game/src/adapters/godot_arena_builder_adapter.gd` | Modificar | Asegurar que `build_floor`, `build_wall` y `build_elevation_block` no generen `BoxMesh` redundantes con Cyclops activo. |
| `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` | Crear | Pruebas unitarias de verificación de nodos Cyclops y ausencia de mallas nativas procedurales. |

## 3. Contratos, Modelos e Interfaces
- Los bloques Cyclops instancian clases de Cyclops Level Builder:
  - `CyclopsBlocks` (`res://addons/cyclops_level_builder/nodes/cyclops_blocks.gd`)
  - `CyclopsBlock` (`res://addons/cyclops_level_builder/nodes/cyclops_block.gd`)
  - `MeshVectorData` (`res://addons/cyclops_level_builder/resources/mesh_vector_data.gd`)
- `GodotArenaBuilderAdapter`:
  - `_is_cyclops_active() -> bool` verifica si `_layout_config.has_cyclops_geometry()` o si `_arena_root` cuenta con `CyclopsBlocks`.

## 4. Estrategia de Pruebas y Mocks
- **Pruebas Unitarias (`test_cyclops_geometry_editor_friendly.gd`)**:
  1. Validar que `stage_01_movement.tscn` instanciado contiene `Decor/CyclopsBlocks` con bloques hijos para suelo, escalones y muros, y que `has_cyclops_geometry` es verdadero.
  2. Validar que `animation_showroom_level.tscn` instanciado contiene `CyclopsBlocks` y NO crea un `ShowroomPlatform` con `CylinderMesh`.
  3. Validar que `hub_level.tscn` instanciado contiene `CyclopsBlocks` y no contiene `PlaneMesh` procedural en `Ground`.
  4. Ejecutar la suite completa (`.\test.cmd`) con 355+ tests pasando en verde.

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad Headless**: Los recursos de Cyclops (`MeshVectorData`, `DataVectorByte`, etc.) deben cargarse de forma compatible con la ejecución headless (`.\test.cmd`). Como ya se demostró en `hub_town_prototype.tscn` y `stage_01_movement.tscn`, estos recursos son puramente declarativos de Godot y no generan cuelgues ni errores en headless.
