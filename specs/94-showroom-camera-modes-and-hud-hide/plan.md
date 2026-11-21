# Plan Técnico: Modos de Cámara por Gatillos y Ocultación de HUD en Showroom

- **Spec Asociada**: `specs/94-showroom-camera-modes-and-hud-hide/spec.md`
- **Fecha**: 2026-11-18

## 1. Arquitectura y Diseño de Solución
1. **Core Puro (`OrbitInspectionCameraCore`)**:
   - Añadir `enum CameraMode { FREE = 0, PROFILE_RIGHT = 1, FRONT = 2, PROFILE_LEFT = 3, BACK = 4 }`.
   - Añadir `var mode: int = CameraMode.FREE`, `var fixed_mode_pitch: float = 0.08`, y métodos puros:
     - `set_mode(next_mode: int) -> void`
     - `cycle_mode(step: int) -> int`
     - `is_free_mode() -> bool`
     - `orbit(delta_yaw: float, delta_pitch: float) -> void` (solo aplica cambio si `is_free_mode()`).
     - `zoom(delta_zoom: float) -> void` (siempre operativo en todos los modos).
     - Al entrar a un modo fijo, actualiza `yaw` y `pitch` al ángulo canónico del modo (`-PI*0.5`, `0.0`, `+PI*0.5`, `PI`), y al volver a `FREE` restaura `pitch = 0.35`.
2. **Adaptador de Escena (`AnimationShowroomLevel`)**:
   - Añadir `@export var show_hud: bool = false` con setter reactivo que oculta/muestra `ModelBadgePanel` y `AdaptiveFooterPanel` dentro de `_hud_layer`.
   - En `_process()` / `_unhandled_input()`:
     - Detectar flanco de gatillos `JOY_AXIS_TRIGGER_LEFT` y `JOY_AXIS_TRIGGER_RIGHT` con umbral `0.55` y rearme `< 0.25` (usando variables `_lt_pressed_prev` y `_rt_pressed_prev`).
     - Detectar teclas `KEY_BRACKETLEFT` (`[`) y `KEY_BRACKETRIGHT` (`]`) en `_unhandled_input()`.
     - Al cambiar de modo: actualizar `_player.set_lock_horizontal_movement(not _camera_core.is_free_mode())` y centrar `X = 0.0, Z = 0.0` al entrar a un modo fijo.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/camera/orbit_inspection_camera_core.gd` | Modificar | Añadir `CameraMode`, `cycle_mode()`, `set_mode()`, `is_free_mode()` y bloqueo de órbita en modos fijos manteniendo el zoom. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Integrar detección de gatillos `LT/RT` y teclas `[`/`]`, centrado/bloqueo del jugador en modos fijos y ocultación del HUD (`show_hud = false`). |
| `game/tests/unit/test_orbit_inspection_camera.gd` | Modificar | Añadir tests unitarios de los 5 modos, ciclo adelante/atrás, bloqueo de órbita y zoom activo. |
| `game/tests/unit/test_animation_showroom.gd` | Modificar | Añadir tests de cambio de modo en Showroom, bloqueo en centro y HUD oculto por defecto. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica e Historial con la Spec 94. |

## 3. Estrategia de Pruebas y Mocks
- Pruebas unitarias puras en `test_orbit_inspection_camera.gd` sobre `OrbitInspectionCameraCore` sin `SceneTree`.
- Pruebas de integración en `test_animation_showroom.gd` simulando eventos `InputEventJoypadMotion` (`LT/RT`) y `InputEventKey` (`[`/`]`), verificando posición `(0, y, 0)`, `lock_horizontal_movement`, zoom y visibilidad del HUD.
