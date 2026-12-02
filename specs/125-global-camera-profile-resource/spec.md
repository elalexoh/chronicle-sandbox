# Spec 125: Perfil Global de Cámara Editable en Inspector (`GlobalCameraProfile`)

## Contexto y Problema
Los parámetros de cámara (`FOV`, `distance`, `pitch_deg`, `yaw_deg`, `look_offset_y`, `smooth_speed_xz`, `smooth_speed_y`, `height_lift_ratio`, y ajustes contextuales) estaban ocultos en `FollowCameraConfig` o en instancias dinámicas de `GodotFollowCameraAdapter` creadas en `_ready()`, impidiendo editarlos de forma global desde el Editor de Godot.

## Requerimientos Funcionales
- **RF-01 (Recurso Global Único):** Crear `GlobalCameraProfile` (`extends Resource`, `@tool`) en `game/src/core/camera/global_camera_profile.gd` y el recurso compartido `game/assets/resources/camera/global_camera_profile.tres` con `@export` organizados para preset por defecto, parámetros de encuadre (`fov`, `distance`, `pitch_deg`, `yaw_deg`, `look_offset_y`), inercia (`smooth_speed_xz`, `smooth_speed_y`, `height_lift_ratio`) y cámara contextual (`auto_contextual_camera`, `npc_focus_height_offset`, `npc_focus_player_blend`).
- **RF-02 (Exposición en `PlayerCharacter`):** Exponer `@export_group("Camera Profile")` con `@export var camera_profile: GlobalCameraProfile` en `GodotPlayerController` (`player_character.tscn`) apuntando a `global_camera_profile.tres`.
- **RF-03 (Consumo Global en `GodotFollowCameraAdapter`):** `GodotFollowCameraAdapter` carga y aplica `GlobalCameraProfile` en todas las escenas (usando `global_camera_profile.tres` por defecto si no se asigna otro, y respetando `PlayerSessionCore` / `FollowCameraConfig` para presets `PANORAMIC`/`ACTION` mientras `DEFAULT` y `CUSTOM` reflejan los valores del perfil global).

## Criterios de Aceptación
1. Seleccionar `PlayerCharacter` en el Editor permite abrir y editar `Camera Profile` (`global_camera_profile.tres`) directamente en el Inspector.
2. Los cambios en `GlobalCameraProfile` se reflejan en `GodotFollowCameraAdapter` y `FollowCameraCore` en todas las escenas.
3. `.\test.cmd` pasa al 100% en verde.
