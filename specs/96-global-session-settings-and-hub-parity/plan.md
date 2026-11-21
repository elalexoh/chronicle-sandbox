# Plan Técnico: Unificación de Configuración Global de Sesión y Paridad con el HUB

- **Spec Asociada**: `specs/96-global-session-settings-and-hub-parity/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

### 1.1 Fuente Única de Verdad en Sesión (`PlayerSessionCore`)
Se amplía `PlayerSessionCore` (`RefCounted`, 100% puro y testable en headless) para almacenar, además de modelo/pixelado/cámara, las **preferencias globales del Menú START**:
- `free_360_movement: bool = true`
- `camera_relative_axes: bool = true`
- `smooth_character_turn: bool = true`
- `stepped_15fps: bool = true`
- `glyph_visibility_mode: int = 0` (`XRAY_ON_TOP`)
- `show_debug_hitbox: bool = false`
- `show_debug_telemetry: bool = false`

Se proveen helpers puros en `PlayerSessionCore`:
- `sync_from_start_menu(menu: StartMenuCore) -> void`
- `apply_to_start_menu(menu: StartMenuCore) -> void`
- `reset_to_defaults() -> void`

### 1.2 Alineación de Locomoción Base (`4.5 m/s`)
Para que cualquier escena (instancie `player_character.tscn` o `GodotPlayerController.new()` como `main.tscn`) tenga exactamente la misma velocidad y salto que el HUB:
- `PlayerLocomotionConfig`: `move_step_fx32 = 307` (`(307 / 4096.0) * 60.0 ≈ 4.497`, con `move_speed = 4.5` explícito tras `_init()` o constante `DEFAULT_MOVE_SPEED = 4.5`), `target_jump_height = 1.30`.
- `GodotPlayerController`: `move_speed = 4.5`, `target_jump_height = 1.30`, `jump_velocity = 8.666667`, `gravity = 28.888889`.
- `ForestLevel` y `AnimationShowroomLevel`: `@export var player_move_speed: float = 4.5`, `player_jump_velocity = 8.666667`, `player_gravity = 28.888889`.

### 1.3 Corrección de Escala de Pixelado y Precedencia `override_global_settings`
1. **Fix directo en `tutorial_level.gd`**:
   - Añadir `set_pixel_scale(factor: int)` (idéntico al de `hub_level.gd`, buscando el factor en `_pixel_scales = [1, 2, 3, 4, 6, 8]` con fallback seguro a índice `1` -> `2x`).
   - En `_ready()`, reemplazar `set_pixel_scale_index(PlayerSessionCore.get_active_pixel_scale())` por `set_pixel_scale(PlayerSessionCore.get_active_pixel_scale())`.
2. **Sincronización en todos los mapas**:
   - `hub_level.gd`: En `_ready()`, sincronizar `_start_menu_core` con `PlayerSessionCore.apply_to_start_menu(_start_menu_core)` y llamar a `_apply_hub_player_preferences()`. Al ajustar opciones en el menú o pixelado, persistir en `PlayerSessionCore`.
   - `tutorial_level.gd`: Sincronizar `_start_menu_core` con `PlayerSessionCore` en `_ready()` y al modificar opciones en `_on_config_row_adjusted()`.
   - `forest_level.gd`: Añadir `@export var override_global_settings: bool = false`.
     - Si `override_global_settings == false`: en `_ready()` aplicar `PlayerSessionCore.get_active_pixel_scale()`, `PlayerSessionCore.get_active_camera_preset()`, `PlayerSessionCore.apply_to_start_menu(_start_menu_core)` y `4.5 m/s` base. Los cambios en menú/atajos actualizan `PlayerSessionCore`.
     - Si `override_global_settings == true`: aplicar los `@export` locales (`pixel_scale`, `camera_preset`, `player_move_speed`, `player_jump_velocity`, `player_gravity`) **sin** llamar a `PlayerSessionCore.set_*` para no contaminar la sesión global.
   - `hub_town_prototype.gd` y `animation_showroom_level.gd`: Sincronizar `StartMenuCore` con `PlayerSessionCore` en `_ready()` y al ajustar opciones en el menú.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/player/player_session_core.gd` | Modificar | Ampliar estado global con preferencias del Menú START + helpers `apply_to_start_menu` / `sync_from_start_menu` |
| `game/src/core/locomotion/player_locomotion_config.gd` | Modificar | Alinear `move_speed = 4.5` y `target_jump_height = 1.30` como base única |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Alinear `@export` defaults (`move_speed = 4.5`, `target_jump_height = 1.30`, `jump_velocity`, `gravity`) |
| `game/levels/hub/hub_level.gd` | Modificar | Aplicar preferencias de `PlayerSessionCore` al jugador en `_ready()` y persistir cambios de menú |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Corregir bug `set_pixel_scale(PlayerSessionCore.get_active_pixel_scale())` y sincronizar `StartMenuCore` con sesión |
| `game/levels/forest/forest_level.gd` | Modificar | Añadir `@export var override_global_settings: bool = false`, alinear defaults a `4.5`, sincronizar sesión global |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Sincronizar `StartMenuCore` y preferencias globales en `_ready()` y menú |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Alinear `@export` locomoción a `4.5` y sincronizar `StartMenuCore` con `PlayerSessionCore` |
| `game/tests/unit/test_player_session_core.gd` | Modificar | Ampliar cobertura de persistencia de opciones del Menú START y reset |
| `game/tests/unit/test_global_session_parity.gd` | Crear | Validar RN-01..RN-04: pixelado `2x` Hub->Tutorial, velocidad `4.5`, persistencia menú y aislamiento de `override_global_settings` |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica e Historial con `96-global-session-settings-and-hub-parity` |

## 3. Contratos, Modelos e Interfaces
- `PlayerSessionCore`:
  - `static func get_free_360_movement() -> bool` / `set_free_360_movement(val: bool) -> void`
  - `static func get_camera_relative_axes() -> bool` / `set_camera_relative_axes(val: bool) -> void`
  - `static func get_smooth_character_turn() -> bool` / `set_smooth_character_turn(val: bool) -> void`
  - `static func get_stepped_15fps() -> bool` / `set_stepped_15fps(val: bool) -> void`
  - `static func get_glyph_visibility_mode() -> int` / `set_glyph_visibility_mode(mode: int) -> void`
  - `static func get_show_debug_hitbox() -> bool` / `set_show_debug_hitbox(val: bool) -> void`
  - `static func get_show_debug_telemetry() -> bool` / `set_show_debug_telemetry(val: bool) -> void`
  - `static func apply_to_start_menu(menu: StartMenuCore) -> void`
  - `static func sync_from_start_menu(menu: StartMenuCore) -> void`
- `TutorialLevel`:
  - `func set_pixel_scale(factor: int) -> void`
- `ForestLevel`:
  - `@export var override_global_settings: bool = false`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes**: Uso de `StartMenuCore` puro (`RefCounted`) y `FakePlayerInput` para verificar sincronización sin depender de UI interactiva.
- **Pruebas Unitarias e Integración (`.\test.cmd`)**:
  - Verificar que `PlayerSessionCore` conserva y restaura todas las opciones del Menú START.
  - Instanciar `hub_level.tscn` y `tutorial_level.tscn` en headless: comprobar que `tutorial_level.get_current_pixel_scale() == 2` y `PlayerSessionCore.get_active_pixel_scale() == 2`.
  - Comprobar que `player.move_speed == 4.5` en `HubLevel`, `TutorialLevel`, `ForestLevel` (con `override_global_settings = false`) y `GodotPlayerController.new()`.
  - Comprobar que `ForestLevel` con `override_global_settings = true` aplica sus valores locales sin modificar `PlayerSessionCore`.
- **Verificación Manual**: Ejecutar `hub_level.tscn`, cambiar pixelado/opciones en Menú START, cruzar al portal de Tutorial (Stage 1) y Bosque, y confirmar paridad visual y de movimiento.

## 5. Riesgos y Consideraciones Técnicas
- **Tests existentes que dependan de `move_speed == 6.0`**: Al ejecutar `.\test.cmd`, se validará si algún test previo asume `6.0` literalmente en vez de leer `_config.move_speed`; si existe, se actualizará para reflejar el nuevo estándar `4.5 m/s` o usar `_config.move_speed`.
- **Orden de inicialización en `_ready()`**: En `hub_level.gd`, `_start_menu_core` se crea dentro de `_setup_hud()`, por lo que `_apply_hub_player_preferences()` debe ejecutarse **después** de `_setup_player()` y `_setup_hud()`.
