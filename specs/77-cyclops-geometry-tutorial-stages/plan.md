# Plan Técnico: Migración Integral de Stages de Mazmorra Tutorial a Geometría Cyclops y Enlace Canónico de Secuencia

- **Spec Asociada**: `specs/77-cyclops-geometry-tutorial-stages/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
1. **Reemplazo de PackedScenes Embebidas en `tutorial_dungeon.tres`**:
   - Reescribir `game/levels/tutorial/tutorial_dungeon.tres` eliminando los subrecursos `PackedScene_vegwg`, `PackedScene_mesg3`, `PackedScene_58jxu`, `PackedScene_3mxf8`, `PackedScene_c8lso`.
   - Definir 5 `ExtResource` que apunten a los archivos `.tscn` correspondientes:
     - `1_stage01`: `res://levels/tutorial/stage_01_movement.tscn`
     - `2_stage02`: `res://levels/tutorial/stage_02_combat.tscn`
     - `3_stage03`: `res://levels/tutorial/stage_03_loot.tscn`
     - `4_stage04`: `res://levels/tutorial/stage_04_puzzles.tscn`
     - `5_stage05`: `res://levels/tutorial/stage_05_magic.tscn`
   - Configurar `stages = Array[PackedScene]([ExtResource("1_stage01"), ExtResource("2_stage02"), ExtResource("3_stage03"), ExtResource("4_stage04"), ExtResource("5_stage05")])`.
2. **Estandarización de Geometría Cyclops en Stages 02 a 05**:
   - Para cada uno de los archivos:
     - `game/levels/tutorial/stage_02_combat.tscn`
     - `game/levels/tutorial/stage_03_loot.tscn`
     - `game/levels/tutorial/stage_04_puzzles.tscn`
     - `game/levels/tutorial/stage_05_magic.tscn`
   - Eliminar los nodos `CliffSkirt` (`CliffSkirtMesh` con `BoxMesh_ohkbr`) y `SouthBridge` (`SouthBridgeMesh` con `BoxMesh_bkllw`).
   - Agregar scripts de Cyclops en las cabeceras `ext_resource` (`cyclops_blocks.gd`, `cyclops_block.gd`, `data_vector_byte.gd`, `data_vector_float.gd`, `data_vector_int.gd`, `mesh_vector_data.gd`).
   - Agregar los subrecursos estandarizados de `MeshVectorData` para el suelo de 13x11 m (`Resource_mvd_floor`), el puente sur (`Resource_mvd_bridge`), los muros laterales (`Resource_mvd_wall_side`), muros norte (`Resource_mvd_wall_north`) y bordillos sur (`Resource_mvd_curb_south`).
   - Insertar el nodo `CyclopsBlocks` bajo `Decor` con sus respectivos bloques hijos (`Block_Floor_Main`, `Block_South_Bridge`, `Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, `Block_Wall_North_Right`, `Block_Curb_South_Left`, `Block_Curb_South_Right`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/levels/tutorial/tutorial_dungeon.tres` | Modificar | Enlazar `stages` con los 5 archivos `.tscn` externos eliminando PackedScenes embebidas. |
| `game/levels/tutorial/stage_02_combat.tscn` | Modificar | Reemplazar `BoxMesh` por bloques Cyclops para suelo, puente y muros. |
| `game/levels/tutorial/stage_03_loot.tscn` | Modificar | Reemplazar `BoxMesh` por bloques Cyclops para suelo, puente y muros. |
| `game/levels/tutorial/stage_04_puzzles.tscn` | Modificar | Reemplazar `BoxMesh` por bloques Cyclops para suelo, puente y muros. |
| `game/levels/tutorial/stage_05_magic.tscn` | Modificar | Reemplazar `BoxMesh` por bloques Cyclops para suelo, puente y muros. |
| `game/tests/unit/test_all_tutorial_stages_cyclops.gd` | Crear | Suite unitaria que valida que los 5 stages tienen CyclopsBlocks y tutorial_dungeon.tres enlaza archivos externos. |

## 3. Contratos y Mocks
- `StageSequence` (`stage_sequence.gd`): `stages: Array[PackedScene]`.
- `GodotStageMapReader.read_sequence()`: Itera sobre `seq.stages`, cargando cada escena y extrayendo `has_cyclops_geometry`.
- Al instanciarse cada PackedScene, `def.has_cyclops_geometry` debe ser `true` en los 5 niveles.

## 4. Estrategia de Pruebas
- Verificar que `tutorial_dungeon.tres` no tiene dependencias rotas y sus 5 elementos son `PackedScene` externos.
- Verificar que en los 5 stages instanciados existen nodos `CyclopsBlocks` y bloques `CyclopsBlock`.
- Verificar que no existen nodos `CliffSkirtMesh` o `SouthBridgeMesh` con `BoxMesh`.
- Ejecutar `.\test.cmd` para garantizar que la suite completa pase en verde.
