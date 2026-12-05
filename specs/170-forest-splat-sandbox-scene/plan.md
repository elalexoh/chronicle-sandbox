# Plan 170: Escena Separada de Prueba `Forest Splat Sandbox`

## 1. Archivos Afectados
1. **Nueva escena y controlador**:
   - `game/src/scenes/forest_splat_sandbox.gd` (`@tool`):
     - Configura `wind_scale`, `wind_speed`, `wind_strength`, `wind_direction`, `wind_noise` tanto en editor como en runtime.
     - En runtime (`not Engine.is_editor_hint()`): instancia `player_character.tscn` sobre `Block_0` (ej. `(0, 0.5, 0)`), `GodotFollowCameraAdapter` y `GodotLevelGameplayBootstrap` (paridad 1:1 con todos los niveles).
   - `game/src/scenes/forest_splat_sandbox.tscn`:
     - Copia fiel de `Block_0` (su `CyclopsBlock` `mesh_vector_data`, `TerrainFoliageManager`, `TerrainSplatManager`, `rock22`, `tree7`) más `DirectionalLight3D` y `WorldEnvironment` (tonemap Linear, ambient cálido NDS).
2. **Limpieza de `game/levels/forest/forest_level.tscn`**:
   - Eliminar el bloque de nodos `Block_0`..`tree7` (líneas 713–770) y la línea `[editable path="Block_0/rock22"]` (774).
3. **Selector de Arranque (`game/src/scenes/boot_selector.gd`)**:
   - Agregar `const PATH_FOREST_SPLAT_SANDBOX: String = "res://src/scenes/forest_splat_sandbox.tscn"` y su botón en `_build_ui()` / `_nav_buttons`.
4. **Pruebas (`game/tests/unit/test_forest_splat_sandbox.gd`)**:
   - Verificar que `forest_splat_sandbox.tscn` instancia correctamente con `Block_0`, `TerrainFoliageManager`, `TerrainSplatManager` y `GodotLevelGameplayBootstrap` en runtime.
   - Verificar que `forest_level.tscn` ya no contiene `Block_0`.
   - Verificar que `BootSelector` expone el botón hacia `forest_splat_sandbox.tscn`.
