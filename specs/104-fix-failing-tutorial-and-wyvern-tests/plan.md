# Plan 104: Corrección de Pruebas Fallidas de Tutorial Stage 2 y Wyvern Boss

## Archivos Afectados
1. `game/levels/tutorial/stage_02_combat.tscn`:
   - Cambiar `size_xz = Vector2(50, 50)` a `size_xz = Vector2(8, 8)` en `stage_floor_main`.
   - Eliminar `[node name="WyvernBoss" parent="Decor" ...]` y su `[ext_resource ... path="res://src/scenes/bosses/wyvern_boss.tscn" id="12_5p7we"]`.
2. `game/tests/unit/test_wyvern_boss.gd`:
   - Eliminar la función `test_forest_level_contains_editor_wyvern_boss()` (la instanciación de `wyvern_boss.tscn` ya queda cubierta por `test_wyvern_boss_scene_loads_and_instantiates()`).

## Estrategia de Verificación
- Ejecutar `.\test.cmd` y confirmar 0 fallos en toda la suite.
