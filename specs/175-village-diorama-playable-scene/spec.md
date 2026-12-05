# Spec 103: Escena Jugable de Diorama de Aldea (`VillageDioramaLevel`)

## 1. Objetivo
Crear una escena jugable dedicada para probar e interactuar con `res://assets/models/buildings/village_diorama/village_diorama.glb` usando a **Durazno** (`player_character.tscn` + `GodotPlayerController`), replicando la configuración de iluminación, cielo, compositor de bordes, cámara isométrica, pixelado y controles universales de `ForestLevel`.

## 2. Requerimientos Funcionales
1. **Escena Independiente (`game/levels/village_diorama/village_diorama_level.tscn` + `.gd`):**
   - Hereda la arquitectura de `ForestLevel`: `SubViewportContainer` (`stretch_shrink = 2`, `texture_filter = 1`) -> `SubViewport` (`640x360`) -> `World`, `Camera3D` (`fov = 32.0`, `far = 150.0`), `DirectionalLight3D` cálida con sombras y `WorldEnvironment` con `ProceduralSkyMaterial` y `EdgeDetectionCompositor`.
   - Instancia `res://assets/models/buildings/village_diorama/village_diorama.glb` centrado en el origen del mundo (`(0, 0, 0)`).
   - Coloca a `PlayerCharacter` (`durazno_model_scale = 0.75`) sobre el inicio del sendero de adoquines (`(-1.8, 1.5, 8.5)` en coordenadas Godot tras la conversión Y-up de glTF) mirando hacia la puerta principal.
2. **Colisiones Físicas Automáticas:**
   - Al inicializar la escena en runtime (si los `MeshInstance3D` del `.glb` no traen `StaticBody3D`), generar `create_trimesh_collision()` en `Village_Terrain`, edificios (`VL_MainHouse`, `VL_LeftTower`, `VL_BackMansard`, `VL_RightWing`), rocas (`VL_Rock_*`) y props sólidos para que Durazno camine por las pendientes y no atraviese muros ni obstáculos.
   - Excluir de colisión física las hojas/helechos bajos (`VL_Fern*`, `VL_Bush*`) o mantener colisión limpia solo en sólidos para evitar atascos.
3. **Paridad de Gameplay (Scene-Agnostic):**
   - Usar `GodotLevelGameplayBootstrap` para proveer Menú START/Config (`StartMenuCore`), `GodotPartyOrchestrator`, `GodotMagicSystemOrchestrator` (*Target Ring* + *Spell Stacking*), cámara seguidora (`GodotFollowCameraAdapter` + `FollowCameraCore`) y atajos de pixelado (`1`-`6`, `D-Pad ↑/↓`) + HUD minimalista (`PerformanceMonitorCore` + `InputDeviceCore`).
   - Incluir `ReturnCrystalPortal` para regresar al `BootSelector`.
4. **Acceso desde `BootSelector`:**
   - Registrar `SCENE_VILLAGE_DIORAMA` en `PlayerSessionCore` y añadir botón de acceso directo en `boot_selector.gd` (`Village Diorama`).

## 3. Criterios de Aceptación
- `village_diorama_level.tscn` carga sin errores en Godot y posiciona a Durazno sobre el terreno con colisión sólida.
- `GodotLevelGameplayBootstrap` y `GodotFollowCameraAdapter` funcionan idénticos a `ForestLevel`.
- Existe prueba unitaria/integración headless en `game/tests/unit/test_village_diorama_level.gd` verificando estructura de escena, bootstrap, cámara, colisiones y entrada en `BootSelector`.
- `.\test.cmd` pasa al 100% en verde.
