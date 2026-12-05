# Spec 171: Nivel Jugable `RoomDurazno` (Paridad 1:1 y Cristal en Hub)

## 1. Objetivo
Convertir la escena [room_durazno.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/poc_sandbox/room_durazno.tscn) en un nivel jugable completo siguiendo la skill `level-creation-and-parity`, con acceso mediante cristal en el Hub Central (`hub_level`), salida TP movible desde el editor hacia el Hub, colisiones en bordes expuestos del mapa y paridad 1:1 de cámara, pixelado, colorimetría y controles.

## 2. Requerimientos Funcionales
1. **Jerarquía Editor-First + Pixelado Retro:**
   - Los bloques `Block_0`..`Block_5`, `PlayerCharacter` (Durazno), `HubReturnPortal`, `WorldEnvironment`, `DirectionalLight3D` y `FollowCamera` viven directamente bajo la raíz `RoomDurazno` (`Node3D`, `@tool`).
   - `MainCamera3D` vive dentro de `SubViewportContainer` (`stretch = true`, `stretch_shrink = 2`, `mouse_filter = 2`) -> `SubViewport`.
2. **Fondo Negro Configurable:**
   - `@export_group("Fondo de Escena")`: `background_style = 0` (Color Sólido), `background_color = Color(0, 0, 0, 1)`, `fog_enabled_in_scene = false`, reactivos en Editor (`@tool`).
3. **Spawn Central y Todo Habilitado por Defecto:**
   - Spawn calculado automáticamente en el centro superior del bloque principal (`Block_0`) si no hay posición custom, o usando `PlayerCharacter` colocado en la escena.
   - `GodotLevelGameplayBootstrap` inicializado con `allow_party = true`, `spawn_ally_in_scene = true`, `allow_magic = true`, `allow_camera_shortcuts = true`, `allow_sun_control = true`, `allow_colorimetry_shortcuts = true` e inventario inicial (`Fire`, `Cure`).
4. **Bordes Seguros (Solo Suelo Transitable):**
   - Generar muros de colisión invisibles (`StaticBody3D`) en los bordes expuestos de los bloques de suelo donde no exista un bloque adyacente/camino conectado, impidiendo atravesar bordes del mapa o caer al vacío.
5. **Salida TP Movible y Cristal en el Hub:**
   - Incluir `HubReturnPortal` (`ReturnCrystalPortal`) en la raíz de `room_durazno.tscn`, movible en el Editor 3D y configurado por defecto hacia `PlayerSessionCore.SCENE_HUB`.
   - Registrar un cristal/portal en `hub_level.tscn` + `hub_level.gd` (`Portal_room_durazno`) que teletransporte a `res://levels/poc_sandbox/room_durazno.tscn`.
   - Registrar `SCENE_ROOM_DURAZNO` en `PlayerSessionCore`.

## 3. Criterios de Aceptación
- `room_durazno.tscn` carga como `RoomDurazno`, inicializa `GodotPlayerController` con `auto_physics_step = true`, `FollowCamera` apuntando a `SubViewportContainer/SubViewport/MainCamera3D` y `GodotLevelGameplayBootstrap` completo.
- Existen colisiones de borde (`BorderWalls`) bloqueando bordes expuestos del mapa.
- Existe `HubReturnPortal` apuntando a `PlayerSessionCore.SCENE_HUB`.
- `hub_level.tscn` contiene `Portal_room_durazno` enlazado a `res://levels/poc_sandbox/room_durazno.tscn`.
- Pruebas unitarias en `game/tests/unit/test_room_durazno_level.gd` pasan en `.\test.cmd`.
