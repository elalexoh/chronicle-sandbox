# Spec 170: Escena Separada de Prueba `Forest Splat Sandbox`

## 1. Problema
Actualmente `Block_0` (con `TerrainFoliageManager`, `TerrainSplatManager` y su configuración exacta de pruebas del plugin `Pincel Cyclops`) vive dentro de `game/levels/forest/forest_level.tscn`, mezclando el nivel de bosque original con el terreno experimental del plugin. Se necesita extraerlo a una escena dedicada y jugable para iterar limpiamente.

## 2. Requerimientos Funcionales
1. **Nueva Escena `game/src/scenes/forest_splat_sandbox.tscn` + `forest_splat_sandbox.gd`**:
   - Contiene `Block_0` (`CyclopsBlock`) con la misma geometría (`Resource_t8hbt`), `TerrainFoliageManager` (`chunk_size_m = 8.0`, `max_instances_per_chunk = 3712`, `visibility_range_end = 36.0`, `voronoi_*`) y `TerrainSplatManager` (`layer_1_texture`, `layer_*_tint`, `edge_*`, `voronoi_*`) que estaban en `forest_level.tscn` (incluyendo los props hijos `rock22` y `tree7`).
   - Incluye `WorldEnvironment`, `DirectionalLight3D` y `wind_*` globals para que el editor (`@tool`) y el runtime muestren el terreno, pasto y viento correctamente.
   - En runtime (`if not Engine.is_editor_hint():`), instancia `player_character.tscn`, cámara isométrica (`GodotFollowCameraAdapter` + `FollowCameraCore`) y `GodotLevelGameplayBootstrap` para cumplir con la arquitectura *Scene-Agnostic Gameplay*.
2. **Limpieza de `game/levels/forest/forest_level.tscn`**:
   - Remover `Block_0` y sus hijos (`TerrainFoliageManager`, `TerrainSplatManager`, `rock22`, `tree7`) y `[editable path="Block_0/rock22"]` de `forest_level.tscn`.
3. **Acceso desde `BootSelector`**:
   - Agregar botón en `game/src/scenes/boot_selector.gd` (`PATH_FOREST_SPLAT_SANDBOX = "res://src/scenes/forest_splat_sandbox.tscn"`) para abrir la escena directamente al ejecutar el juego.

## 3. Criterios de Aceptación
- `forest_level.tscn` ya no contiene el nodo `Block_0`.
- `game/src/scenes/forest_splat_sandbox.tscn` carga sin errores en Godot, conserva `Block_0`, `TerrainFoliageManager` y `TerrainSplatManager` con sus valores exactos, y tiene jugador jugable en runtime.
- `BootSelector` incluye el botón para lanzar `forest_splat_sandbox.tscn`.
- `.\test.cmd` pasa las pruebas unitarias en verde.
