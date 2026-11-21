# Tareas: Unificación de Configuración Global de Sesión y Paridad con el HUB

- **Spec**: `specs/96-global-session-settings-and-hub-parity/spec.md`
- **Plan**: `specs/96-global-session-settings-and-hub-parity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo de Sesión y Locomoción Base
- [x] **T01**: Ampliar `game/src/core/player/player_session_core.gd` con las preferencias globales del Menú START (`free_360_movement`, `camera_relative_axes`, `smooth_character_turn`, `stepped_15fps`, `glyph_visibility_mode`, `show_debug_hitbox`, `show_debug_telemetry`) y métodos `apply_to_start_menu` / `sync_from_start_menu` / `reset_to_defaults`.
- [x] **T02**: Alinear la velocidad base a `4.5 m/s` en `game/src/core/locomotion/player_locomotion_config.gd` y `game/src/adapters/godot_player_controller.gd` (conservando el salto métrico Cyclops `1.20 m`).

## Fase 2: Paridad de Mapas y Corrección de Pixelado
- [x] **T03**: Corregir `game/levels/tutorial/tutorial_level.gd` añadiendo `set_pixel_scale(factor)`, reemplazando `set_pixel_scale_index(PlayerSessionCore.get_active_pixel_scale())` por `set_pixel_scale(...)`, y sincronizando `StartMenuCore` con `PlayerSessionCore` en `_ready()` y en el menú.
- [x] **T04**: Actualizar `game/levels/hub/hub_level.gd` para sincronizar `StartMenuCore` con `PlayerSessionCore`, aplicar `_apply_hub_player_preferences()` en `_ready()` y persistir cambios de opciones/pixelado/cámara en `PlayerSessionCore`.
- [x] **T05**: Actualizar `game/levels/forest/forest_level.gd` con `@export var override_global_settings: bool = false`, alinear `@export` de locomoción a `4.5`, heredar sesión global cuando `override_global_settings == false` y aislar overrides locales cuando sea `true`.
- [x] **T06**: Sincronizar `StartMenuCore` con `PlayerSessionCore` en `game/levels/hub_town_prototype/hub_town_prototype.gd` y `game/src/scenes/showroom/animation_showroom_level.gd` (y alinear `@export` de locomoción a `4.5`).

## Fase 3: Pruebas Unitarias, Integración y Cierre SDD
- [x] **T07**: Ampliar `game/tests/unit/test_player_session_core.gd` y crear `game/tests/unit/test_global_session_parity.gd` cubriendo RN-01 a RN-04 (pixelado `2x` Hub->Tutorial, velocidad `4.5` unificada, persistencia Menú START y aislamiento de `override_global_settings`).
- [x] **T08**: Ejecutar `.\test.cmd` completo en verde, validar `godot-code-review` y actualizar `docs/contexto_proyecto.md` (Matriz Canónica e Historial).
