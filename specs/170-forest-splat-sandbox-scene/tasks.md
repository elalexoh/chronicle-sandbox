# Tasks 170: Escena Separada de Prueba `Forest Splat Sandbox`

- [x] **T1**: Crear `game/src/scenes/forest_splat_sandbox.gd` (`@tool` + `GodotLevelGameplayBootstrap` en runtime + `wind_*` globals).
- [x] **T2**: Crear `game/src/scenes/forest_splat_sandbox.tscn` extrayendo `Block_0` (`TerrainFoliageManager`, `TerrainSplatManager`, `rock22`, `tree7`) con `DirectionalLight3D` y `WorldEnvironment`.
- [x] **T3**: Remover `Block_0` y sus hijos de `game/levels/forest/forest_level.tscn`.
- [x] **T4**: Registrar `Forest Splat Sandbox` en `game/src/scenes/boot_selector.gd`.
- [x] **T5**: Crear `game/tests/unit/test_forest_splat_sandbox.gd`, actualizar `docs/contexto_proyecto.md` y ejecutar `.\test.cmd`.
