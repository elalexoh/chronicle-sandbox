# Tasks 171: `RoomDurazno` Jugable y Cristal en Hub

- [x] 1. Añadir `SCENE_ROOM_DURAZNO` a `PlayerSessionCore` (`game/src/core/player/player_session_core.gd`).
- [x] 2. Crear `game/levels/poc_sandbox/room_durazno.gd` (`@tool`, fondo negro configurable, bordes con colisión, spawn en centro de `Block_0`, paridad `GodotLevelGameplayBootstrap`).
- [x] 3. Actualizar `game/levels/poc_sandbox/room_durazno.tscn` con `SubViewportContainer/SubViewport/MainCamera3D`, `WorldEnvironment`, `DirectionalLight3D`, `PlayerCharacter`, `HubReturnPortal` y `FollowCamera`.
- [x] 4. Añadir cristal `Portal_room_durazno` en `game/levels/hub/hub_level.tscn` y `game/levels/hub/hub_level.gd`.
- [x] 5. Crear `game/tests/unit/test_room_durazno_level.gd` y validar con `.\test.cmd`.
