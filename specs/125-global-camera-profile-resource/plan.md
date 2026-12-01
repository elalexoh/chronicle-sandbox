# Plan 125: Perfil Global de Cámara

## Archivos Afectados
1. `game/src/core/camera/global_camera_profile.gd`: Recurso `@tool` con `@export` agrupados y `build_config(preset)`.
2. `game/assets/resources/camera/global_camera_profile.tres`: Instancia global por defecto con los valores canónicos NDS (`fov=32.0`, `distance=9.8`, `pitch=45.0`, `yaw=-35.0`, etc.).
3. `game/src/adapters/camera/godot_follow_camera_adapter.gd`: Propiedad `@export var camera_profile: GlobalCameraProfile`, carga por defecto de `global_camera_profile.tres` en `_ensure_profile()` y aplicación en `_apply_active_preset()`.
4. `game/src/adapters/godot_player_controller.gd` y `game/src/scenes/player/player_character.tscn`: Exponer `@export_group("Camera Profile")` -> `camera_profile`.
5. `game/tests/unit/test_follow_camera_adapter.gd`: Añadir prueba de carga y aplicación de `GlobalCameraProfile`.
