# Especificación: Ergonomía Final de Controles PC (E/Q/Scroll/Clic Der/Shift) y Bloqueo Debug para Demo itch.io

- **ID**: `185-pc-controls-ergonomics-and-demo-lock`
- **Estado**: Aprobado
- **Fecha**: 2026-12-07

## 1. Objetivo y Resumen
Refinar el esquema de controles de Teclado y Ratón para máxima ergonomía Action-RPG PC, unificando toda interacción con objetos y NPCs en `E`, el ciclado de magia en `Q` y la rueda del ratón (`Scroll Up/Down`), el Target Ring mágico en `Clic Derecho` y el Ring Lock en `Shift`; además de incorporar un **Modo Demo** activado automáticamente al exportar a itch.io que deshabilita todos los atajos y overlays de debug en runtime.

El esquema de **Gamepad (1:1 NDS)** permanece intacto.

## 2. Reglas de Negocio / Mecánicas

### RN-01: Nuevo Mapeo de Gameplay (Teclado + Ratón)
- **Mover (D-Pad 8 dir.):** `W`, `A`, `S`, `D`
- **Saltar (Botón B):** `Espacio`
- **Atacar (Botón A):** `Clic Izquierdo`, `J`
- **Interacción Universal con Objetos y NPCs (Botón X + NPCs/Portales):** `E`
  - Cubre Levantar / Lanzar / Soltar objetos, Empujar/Jalar cajas, activar `ReturnCrystalPortal` y hablar/avanzar con `GodotNpcInteractable` *(NPCs también pueden iniciar/avanzar con `E`)*.
  - `Clic Izquierdo` sigue atacando (y también puede hablar si aplica).
- **Target Ring / Magia (Botón Y - Hold):** `Clic Derecho` *(mantiene canalización mientras se presiona)*
- **Ring Lock (Botón L):** `Shift`
- **Ciclar Magia (Botón R):** `Q` y `Rueda del Ratón` (`MOUSE_BUTTON_WHEEL_UP` / `MOUSE_BUTTON_WHEEL_DOWN`)
- **Cambiar Miembro Party:** `C`
- **Cámara (Snap / Órbita):** `Flechas` (`↑ ↓ ← →`)
- **Cámara (Presets):** `Z` (anterior) / `X` (siguiente)
- **Menú / Pausa (Start):** `Esc`, `P`

### RN-02: Preservación de Gamepad (1:1 NDS) y UI
- Todos los bindings de Gamepad en `GodotPlayerInputAdapter` y `UiControlProfileCore` permanecen intactos.
- En UI (`UiControlProfileCore`): `Q` / `E` siguen cambiando pestañas (`TAB_PREV` / `TAB_NEXT`), `Enter` / `Espacio` confirman, `Esc` / `Backspace` cancelan.

### RN-03: Prompts Dinámicos y Tabla Canónica (`InputDeviceCore` & `contexto_proyecto.md`)
- `InputDeviceCore.ACTION_PROMPTS[DEVICE_KEYBOARD]` y `format_gameplay_controls()` reflejan el nuevo esquema (`interact`/`lift`: `E`, `magic`: `Clic Der`, `ring_lock`: `Shift`, `cycle_magic`: `Q / Rueda`).
- Se actualiza la Sección 6 (Tabla Canónica de Controles) en `docs/contexto_proyecto.md`.

### RN-04: Bloqueo de Debug en Modo Demo (`itch.io`)
- `PlayerSessionCore` expone `is_demo_mode()` (y `set_demo_mode_override()` para tests), activo cuando `OS.has_feature("demo")` o `application/config/demo_mode == true`.
- Por defecto en editor/desarrollo/tests, `is_demo_mode()` es `false` para no romper el flujo de trabajo ni las pruebas existentes.
- `export_poc_dungeon.cmd` activa temporalmente `application/config/demo_mode=true` (restaurando `project.godot` tras exportar, igual que con `run/main_scene`) para que el build subido a itch.io arranque siempre en Modo Demo.
- Cuando `is_demo_mode()` es `true`:
  - `GodotLevelGameplayBootstrap` ignora atajos de debug (`Tab`, `F1`, `1-6`, `+/-`, `7-0`, `G`, `RePág`/`AvPág`, `V`, `Back` debug) y mantiene ocultos los overlays/badges de telemetría y debug (`PerformanceMonitor`, `DebugModeBadge`, colisiones debug, etc.).
  - Niveles y adaptadores (`poc_dungeon_level`, `forest_level`, `tutorial_level`, `GodotWyvernBoss`, `GodotPauseMenuHost`) ocultan opciones/overlays técnicos de debug en Modo Demo.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Combate, magia y ciclo con rueda del ratón
- **Dado** un jugador usando teclado y ratón
- **Cuando** mantiene `Clic Derecho` para canalizar magia, mantiene `Shift` para Ring Lock y pulsa `Q` o gira la `Rueda del Ratón`
- **Entonces** el Target Ring se canaliza con `Clic Derecho`, se bloquea con `Shift` y la magia cicla con `Q` o `Scroll Up/Down`.

### Escenario 2: Interacción unificada con `E`
- **Dado** un jugador frente a un objeto cargable, caja empujable, `ReturnCrystalPortal` o `GodotNpcInteractable`
- **Cuando** pulsa `E`
- **Entonces** ejecuta la interacción correspondiente (levantar/empujar/volver al HUB/hablar) y el prompt mostrado en pantalla indica `[E]` en teclado y el botón NDS correspondiente en Gamepad.

### Escenario 3: Modo Demo deshabilita todo debug en build exportado
- **Dado** `PlayerSessionCore.is_demo_mode() == true`
- **Cuando** el usuario pulsa `Tab`, `F1`, `1`–`6`, `G`, `V` o `RePág`/`AvPág`
- **Entonces** ninguno de los atajos de debug se ejecuta ni se muestran overlays de telemetría/hitboxes, mientras `Esc`/`P` sigue abriendo el menú de pausa.

## 4. Casos Borde y Manejo de Errores
- **Pulsos de rueda del ratón (`MOUSE_BUTTON_WHEEL_UP/DOWN`):** Como Godot emite eventos discretos de rueda y no un estado continuo en `Input.is_mouse_button_pressed()`, `GodotPlayerInputAdapter` debe encolar el pulso de rueda recibido por `notify_mouse_wheel_event(event)` (desde `GodotLevelGameplayBootstrap` o `_input`) y consumirlo exactamente en el siguiente `poll_frame()`.
- **Restauración de `project.godot` en `export_poc_dungeon.cmd`:** Si falla la exportación, `project.godot` debe restaurarse intacto sin dejar `demo_mode=true` en el repo.

## 5. Fuera de Alcance (Out of Scope)
- Remapeo de teclas en runtime por el usuario.
- Cambios en el esquema de Gamepad (1:1 NDS).
