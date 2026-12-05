# Plan 103: Arquitectura Técnica de `VillageDioramaLevel`

## 1. Archivos Afectados
- `game/src/core/player/player_session_core.gd`: añadir constante `SCENE_VILLAGE_DIORAMA := "res://levels/village_diorama/village_diorama_level.tscn"`.
- `game/levels/village_diorama/village_diorama_level.gd`: controlador de nivel (`@tool`, `class_name VillageDioramaLevel`) con configuración Editor-First, generación de colisiones trimesh sobre el `.glb` en runtime, `GodotFollowCameraAdapter`, `GodotLevelGameplayBootstrap`, `ReturnCrystalPortal`, HUD de rendimiento/atajos y atajos de pixelado (`1`-`6`).
- `game/levels/village_diorama/village_diorama_level.tscn`: escena con `SubViewportContainer`, `SubViewport`, `World`, `VillageDiorama` (`village_diorama.glb` centrado de modo que el centro de `Village_Terrain` quede en `(0, 0, 0)`), `PlayerCharacter` (Durazno), `ReturnCrystalPortal`, `Camera3D`, `DirectionalLight3D` y `WorldEnvironment` (mismos parámetros de `forest_level.tscn` + `EdgeDetectionCompositor`).
- `game/src/scenes/boot_selector.gd`: añadir botón `Village Diorama` en la lista de navegación.
- `game/tests/unit/test_village_diorama_level.gd`: pruebas headless validando carga de escena, nodos requeridos, generación de colisiones del `.glb`, `PlayerSessionCore.SCENE_VILLAGE_DIORAMA` y registro en `BootSelector`.
- `docs/contexto_proyecto.md`: actualizar Matriz Canónica y Roadmap.

## 2. Notas de Conversión Blender -> glTF -> Godot
- En Blender, `Village_Terrain` está centrado en `(0.0, -55.0, 0.0)` (Z-up).
- Al exportar a `.glb` (Y-up), Blender `(X, Y, Z)` se convierte en Godot `(X, Z, -Y)`, por lo que el centro del diorama queda en `(0.0, 0.0, 55.0)` en espacio local del `.glb`.
- Por lo tanto, el nodo `VillageDiorama` en `village_diorama_level.tscn` se posiciona en `(0.0, 0.0, -55.0)` para centrar toda la aldea en `(0.0, 0.0, 0.0)` del mundo Godot!

## 3. Estrategia de Verificación
- Ejecución de `.\test.cmd` en modo headless tras implementar la escena y el test unitario.
