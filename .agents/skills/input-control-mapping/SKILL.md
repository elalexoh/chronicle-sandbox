---
name: input-control-mapping
description: >-
  Estándar canónico de mapeo de controles 1:1 NDS ↔ Xbox/Godot (`JOY_BUTTON_*`) ↔ Teclado/Ratón,
  prompts dinámicos en `InputDeviceCore` y reglas de no regresión en `UiControlProfileCore`,
  `GodotPlayerInputAdapter` y `GodotNpcInteractable`. Úsese al agregar o modificar controles,
  interacciones o prompts de botones.
---

# Estándar de Mapeo de Controles (1:1 NDS ↔ Godot / Teclado)

Esta skill documenta la correspondencia exacta entre los botones lógicos de **Nintendo DS (FFCC: Ring of Fates)**, las constantes físicas de **Godot (`JOY_BUTTON_*` / layout Xbox)**, los controles de **Teclado/Ratón** y los prompts dinámicos de `InputDeviceCore`.

---

## 1. Equivalencia Física NDS ↔ Godot (`JOY_BUTTON_*`)

> [!IMPORTANT]
> Godot nombra `JOY_BUTTON_A/B/X/Y` usando el **layout Xbox** (Sur/Este/Oeste/Norte), que está **invertido** respecto a las letras de Nintendo DS:
> - **Sur** (`JOY_BUTTON_A`) = botón **B** en NDS (Saltar / Confirmar UI) → Prompt: `(A)`
> - **Este** (`JOY_BUTTON_B`) = botón **A** en NDS (Atacar / Interactuar / Cancelar UI) → Prompt: `(B)`
> - **Norte** (`JOY_BUTTON_Y`) = botón **X** en NDS (Levantar/Lanzar / Interactuar props) → Prompt: `(Y)`
> - **Oeste** (`JOY_BUTTON_X`) = botón **Y** en NDS (Target Ring / Magia) → Prompt: `(X)`

---

## 2. Tabla Canónica de Gameplay y Prompts (`InputDeviceCore`)

| Acción | Botón NDS | Teclado / Ratón | Godot Gamepad (`JOY_BUTTON_*`) | Prompt (`InputDeviceCore`) |
| :--- | :--- | :--- | :--- | :--- |
| **Mover** | D-Pad | `W` `A` `S` `D` | Stick Izquierdo (`JOY_AXIS_LEFT_*`) | `WASD` / `Stick L` |
| **Saltar** | **B** | `Espacio` | `JOY_BUTTON_A` (Sur) | `Espacio` / `(A)` |
| **Atacar** | **A** | `Clic Izquierdo`, `J` | `JOY_BUTTON_B` (Este) | `Clic Izq / J` / `(B)` |
| **Interactuar (NPCs / Portales)** | **A** / **X** | `E` | `JOY_BUTTON_B`, `JOY_BUTTON_Y`, `JOY_BUTTON_A` | `[E]` / `(B)` |
| **Levantar / Cajas / Props** | **X** | `E` | `JOY_BUTTON_Y` (Norte) | `[E]` / `(Y)` |
| **Target Ring / Magia** | **Y** | `Clic Derecho` (mantener) | `JOY_BUTTON_X` (Oeste) | `Clic Der` / `(X)` |
| **Ring Lock** | **L** | `Shift` | `JOY_BUTTON_LEFT_SHOULDER` (`LB`) | `[Shift]` / `[LB]` |
| **Ciclar Magia** | **R** | `Q`, `Rueda ↑/↓` | `JOY_BUTTON_RIGHT_SHOULDER` (`RB`) | `Q / Rueda` / `[RB]` |
| **Cambiar Miembro Party** | — | `C` | `JOY_BUTTON_LEFT_STICK` / `RIGHT_STICK` | `[C]` / `[R3]` |
| **Cámara (Órbita / Presets)** | — | `Flechas` / `Z`, `X` | Stick Derecho / `D-Pad ◄/►` | `[Z/X]` / `[D-Pad ◄/►]` |
| **Menú / Pausa** | **Start** | `Esc`, `P` | `JOY_BUTTON_START` | `[ESC / P]` / `[Start]` |

---

## 3. Reglas Obligatorias de Implementación

1. **Paridad Prompt ↔ Handler (Cero Desfases):**
   - Todo texto de ayuda o etiqueta 3D (`Label3D`) **DEBE** generarse con `InputDeviceCore.get_shared().format_action_prompt("<action_id>", "<Texto>")` (nunca letras hardcodeadas).
   - El nodo/adaptador que escucha la interacción (`GodotNpcInteractable`, `PocDungeonLevel`, `ReturnCrystalPortal`, etc.) **DEBE** aceptar el botón exacto que `InputDeviceCore` muestra en pantalla (ej. `"interact"` muestra `(B)` → aceptar `JOY_BUTTON_B`, además de `JOY_BUTTON_A` / `JOY_BUTTON_Y` cuando aplique).
2. **Menús y UI (`UiControlProfileCore`):**
   - Confirmar: `Enter`, `KP_Enter`, `Espacio` / `JOY_BUTTON_A` `(A)`.
   - Cancelar / Volver: `Esc`, `Backspace` / `JOY_BUTTON_B` `(B)`.
   - Pestañas: `Q` / `E` / `LB` / `RB`.
3. **Teclas Reservadas de Sistema y Debug (Prohibido Reasignar):**
   - `KEY_TAB` / `JOY_BUTTON_BACK` (`Select`): telemetría, modo debug y toggle visual de `PerimeterWalls` (deshabilitado en modo demo).
   - `KEY_F1`: retorno al `BootSelector`.
   - `1`–`6`, `+`/`-`: escala de pixelado en tiempo real.
   - `7`–`0`, `G`, `RePág`/`AvPág`: presets de sol/colorimetría.
   - `V` / `R3`: ciclo de viento en sandboxes/bosque.
4. **Verificación Automática:**
   - Cualquier cambio en controles o prompts debe mantener en verde `test_keyboard_controls_redesign.gd`, `test_input_device_core.gd` y `test_unified_ui_control_profile_and_all_levels_audit.gd` mediante `.\test.cmd`.
