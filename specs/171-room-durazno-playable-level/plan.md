# Plan Técnico 171: `RoomDurazno` Jugable y Cristal en Hub

## 1. Arquitectura y Archivos Afectados
1. `game/src/core/player_session_core.gd`: Añadir constante `SCENE_ROOM_DURAZNO := "res://levels/poc_sandbox/room_durazno.tscn"`.
2. `game/levels/poc_sandbox/room_durazno.gd` (`@tool`, `class_name RoomDurazno`, `extends Node3D`):
   - Exports `@tool` para `pixel_scale`, `background_style`, `background_color`, `fog_enabled_in_scene`.
   - Generación automática de colisiones de borde (`_setup_border_walls()`) analizando los `CyclopsBlock` de suelo para colocar muros `StaticBody3D` solo en bordes sin bloque adyacente.
   - Inicialización 1:1 en `_setup_runtime_gameplay()` con `GodotPlayerController.setup(null, 1.4, 0.35)`, `enable_auto_physics_step(true)`, `FollowCamera` + `snap_to_target`, `GodotLevelGameplayBootstrap` con todo habilitado y señales `leader_changed` / `pause_state_changed`.
3. `game/levels/poc_sandbox/room_durazno.tscn`:
   - Adjuntar `room_durazno.gd` a `RoomDurazno`.
   - Añadir `SubViewportContainer/SubViewport/MainCamera3D`, `WorldEnvironment` (fondo negro), `DirectionalLight3D`, `PlayerCharacter` (en centro superior de `Block_0`), `HubReturnPortal` (`ReturnCrystalPortal`) y `FollowCamera` (`global_camera_profile.tres`).
4. `game/levels/hub/hub_level.gd` + `game/levels/hub/hub_level.tscn`:
   - Añadir `PATH_ROOM_DURAZNO_SCENE = PlayerSessionCore.SCENE_ROOM_DURAZNO` y `Portal_room_durazno` en `portal_defs` y en la escena.
5. `game/tests/unit/test_room_durazno_level.gd`:
   - Verificar carga de `room_durazno.tscn`, `GodotLevelGameplayBootstrap`, `auto_physics_step`, seguimiento de `MainCamera3D`, `HubReturnPortal` -> `SCENE_HUB`, existencia de `BorderWalls` y presencia de `Portal_room_durazno` en `hub_level.tscn`.
   - Actualizar `docs/contexto_proyecto.md` (Matriz Canónica).
