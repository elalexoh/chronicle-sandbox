# Spec 123: Desacoplamiento de Controles de Cambio de Personaje, Cámara y Caminar

## Contexto y Problema
Actualmente en `GodotPlayerInputAdapter`, el atajo para cambiar de líder del Party (`is_switch_party_just_pressed()`) comparte exactamente los mismos botones (`KEY_C` en teclado, `JOY_BUTTON_DPAD_LEFT` / `JOY_BUTTON_DPAD_RIGHT` en mando) que el ciclo de presets de cámara (`is_camera_preset_next_just_pressed()` / `is_camera_preset_prev_just_pressed()`), generando colisiones de entrada al caminar o cambiar de personaje en todas las escenas.

## Requerimientos Funcionales
- **RF-01 (Movimiento exclusivo en Stick Izquierdo en Mando):** En `GodotPlayerInputAdapter.get_dpad_vector()`, el movimiento en mando se lee exclusivamente del Stick Izquierdo (`JOY_AXIS_LEFT_X`, `JOY_AXIS_LEFT_Y`), dejando la cruceta D-Pad libre para atajos; en teclado se mantienen `WASD` y flechas.
- **RF-02 (Cambio de Personaje sin colisiones):** `is_switch_party_just_pressed()` se mapea exclusivamente a:
  - Teclado: **`C`** (`KEY_C`)
  - Mando: **`R3`** (`JOY_BUTTON_RIGHT_STICK`) o **`L3`** (`JOY_BUTTON_LEFT_STICK`)
- **RF-03 (Ciclo de Presets de Cámara sin colisiones):** `is_camera_preset_next_just_pressed()` y `is_camera_preset_prev_just_pressed()` se mapean exclusivamente a:
  - Teclado: **`X`** (`KEY_X` siguiente) y **`Z`** (`KEY_Z` anterior)
  - Mando: **`D-Pad Derecha`** (`JOY_BUTTON_DPAD_RIGHT` siguiente) y **`D-Pad Izquierda`** (`JOY_BUTTON_DPAD_LEFT` anterior)
- **RF-04 (Invariabilidad entre escenas):** Este mapeo vive en el adaptador universal `GodotPlayerInputAdapter` y aplica de forma idéntica en todas las escenas (`Hub`, `Bosque`, `Tutorial`, `Showroom`, `PoC Sandbox`).

## Criterios de Aceptación
1. Pulsar `C` o `R3`/`L3` activa únicamente `is_switch_party_just_pressed()` sin disparar cambios de cámara ni movimiento.
2. Pulsar `Z`/`X` o `D-Pad Izquierda/Derecha` activa únicamente `is_camera_preset_prev/next_just_pressed()` sin disparar cambio de personaje ni movimiento.
3. Toda la suite `.\test.cmd` pasa en verde.
