# Spec 104: Corrección de Pruebas Fallidas de Tutorial Stage 2 y Wyvern Boss

## Contexto
Al ejecutar `.\test.cmd`, 3 pruebas preexistentes estaban fallando:
1. `test_tutorial_stage_02_contains_cyclops_blocks_8x8_and_no_native_meshes` (`test_tutorial_stage_02_cyclops.gd`)
2. `test_parity_of_five_real_tutorial_maps` (`test_stage_map_reader.gd`)
3. `test_forest_level_contains_editor_wyvern_boss` (`test_wyvern_boss.gd`)

## Requerimientos Funcionales
1. **Restaurar `stage_02_combat.tscn` a arena 8x8**:
   - `stage_floor_main.size_xz` debe volver a `Vector2(8, 8)`.
   - Eliminar el nodo temporal de prueba `Decor/WyvernBoss` y su `ext_resource` asociado (`wyvern_boss.tscn`).
2. **Actualizar `test_wyvern_boss.gd`**:
   - Eliminar la prueba obsoleta `test_forest_level_contains_editor_wyvern_boss`, ya que el Wyvern Boss no forma parte de `forest_level.tscn`.

## Criterios de Aceptación
- `.\test.cmd` finaliza con `0` pruebas fallidas (`Resumen: ... | 0 fallidos`).
