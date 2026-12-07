# Especificación: Auditoría y Rediseño de Controles de Teclado y Ratón (Opción A: Action-RPG PC)

- **ID**: `184-keyboard-controls-redesign`
- **Estado**: Aprobado
- **Fecha**: 2026-12-07

## 1. Objetivo y Resumen
Auditar y rediseñar el esquema de controles de **teclado y ratón** en gameplay y menús UI para adoptar una ergonomía estándar de **Action-RPG en PC (Opción A: mano izquierda en `WASD` + teclas adyacentes, mano derecha en ratón)**, eliminando bindings dispersos, teclas lejanas (`U`, `Y`, `I`, `N`, `J`, `K`) y conflictos entre acciones de gameplay, UI y herramientas de debug.

El esquema de **Gamepad (1:1 Nintendo DS)** se mantiene **intacto** salvo que se detecte un fallo o conflicto real durante la auditoría.

## 2. Reglas de Negocio / Mecánicas

### RN-01: Preservación del Esquema Gamepad (1:1 NDS)
- Todos los bindings de mando en `GodotPlayerInputAdapter` y `UiControlProfileCore` (`JOY_BUTTON_A` confirmar / `JOY_BUTTON_B` cancelar en UI; `A/B/X/Y/LB/RB/Start/D-Pad/Sticks` en gameplay) permanecen sin cambios.

### RN-02: Mapeo Unificado de Gameplay (Teclado + Ratón)
El adaptador `GodotPlayerInputAdapter` debe implementar el siguiente esquema ergonómico centrado en `WASD` + Ratón:
- **Movimiento (D-Pad 8 direcciones):** `W`, `A`, `S`, `D`
- **Saltar (Botón B):** `Espacio`
- **Atacar / Hablar / Interactuar (Botón A):** `Clic Izquierdo` (principal) y `J` (alias secundario opcional de teclado, sin conflictos)
- **Levantar / Lanzar / Soltar (Botón X):** `F` o `Clic Derecho`
- **Target Ring / Magia (Botón Y - Hold):** `Shift` (mantener)
- **Ring Lock / L (Botón L):** `Q` *(se desvincula `Tab` del botón L para evitar colisiones con telemetría/HUD)*
- **Ciclar Magia / R (Botón R):** `E`
- **Cambiar Miembro de Party:** `C` *(reemplaza a `N`)*
- **Pausa / Menú (Start):** `Esc` o `P`
- **Cámara (Snap / Ajuste):** `Flechas` (`↑`, `↓`, `←`, `→`)
- **Cámara (Presets):** `Z` (anterior) / `X` (siguiente)

### RN-03: Mapeo Unificado de UI (`UiControlProfileCore`)
- **Navegación:** `Flechas` (`↑`, `↓`, `←`, `→`) y `W`, `A`, `S`, `D`
- **Confirmar:** `Enter`, `KP_Enter`, `Espacio` *(se eliminan `J` y `E` de confirmar en UI)*
- **Cancelar / Volver:** `Esc`, `Backspace` *(se elimina `B` de cancelar en UI)*
- **Cambiar Pestaña (`TAB_PREV` / `TAB_NEXT`):** `Q` / `E` *(coherente con `L` / `R` y `LB` / `RB`, liberando `Tab`)*
- **Toggle Pausa:** `P` (además de `Esc` en `GodotPlayerInputAdapter`)
- `UiControlProfileCore.validate_no_conflicts()` debe pasar sin conflictos.

### RN-04: Mensajes de Interacción y Prompts Dinámicos por Dispositivo (`InputDeviceCore`)
- `InputDeviceCore.ACTION_PROMPTS[DEVICE_KEYBOARD]` debe reflejar exactamente el nuevo esquema (incluyendo `camera_preset` = `[Z/X]`, `magic` = `Shift`, `ring_lock` = `[Q]`, `cycle_magic` = `[E]`, `switch_party` = `[C]`, `attack` = `Clic Izq`, `lift` = `F / Clic Der`, `confirm` = `[Enter / Espacio]`, `cancel` = `[ESC]`, `interact` = `Clic Izq / J`).
- `InputDeviceCore` expondrá helpers/formateadores dinámicos (y una instancia compartida observable por `device_changed` o inyección) para que **todos los mensajes de interacción en mundo 3D y UI** muestren únicamente los controles del dispositivo activo (Teclado/Ratón vs Gamepad), eliminando textos mixtos o hardcodeados (`[E / B]`, `[X: Levantar]`, `[Y / F]`, `Enter/J`, `ESC o B`, `[U] Magia`, `[Z/C]`).
- Alcance mínimo obligatorio de mensajes dinámicos:
  - Interactuables 3D: `GodotNpcInteractable` (Hablar / Continuar), `GodotPuzzleOrchestrator` (Levantar), `GodotPushableBox` (Empujar / Jalar), `ReturnCrystalPortal` (Volver al HUB).
  - Menús UI: `GodotClassicConfigMenuAdapter`, `GodotFFPauseMenuAdapter`, `GodotShopBlacksmithUI`.
  - Pies de atajos en niveles: `InputDeviceCore` (`format_forest_shortcuts`, `format_tutorial_shortcuts`, `format_boot_shortcuts`), `forest_level.gd`, `hub_town_prototype.gd`, `poc_sandbox.gd`.

### RN-05: Cero Regresiones de Input Latch y Bloqueo Modal
- El bloqueo modal (`acquire_input_block` / `release_input_block`) y el latch al reanudar (`_latch_held_actions`) en `GodotPlayerInputAdapter` deben seguir cubriendo todas las acciones tras el rediseño.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Combate e interacción con Teclado + Ratón
- **Dado** un jugador en cualquier nivel jugable usando teclado y ratón
- **Cuando** se mueve con `WASD`, salta con `Espacio`, ataca con `Clic Izquierdo`, levanta/lanza con `F` o `Clic Derecho` y canaliza magia con `Shift`
- **Entonces** todas las acciones responden de forma inmediata sin requerir teclas lejanas (`U`, `Y`, `I`, `N`) ni disparar atajos de debug.

### Escenario 2: Habilidades L/R y cambio de Party sin colisiones
- **Dado** un jugador en gameplay con party dual y magia equipada
- **Cuando** pulsa `Q` (L), `E` (R) o `C` (Switch Party)
- **Entonces** ejecuta Ring Lock, cicla magia o cambia de personaje respectivamente, y pulsar `Tab` solo alterna el monitor de rendimiento sin activar `L`.

### Escenario 3: Navegación y confirmación coherente en UI
- **Dado** cualquier menú UI (`PauseMenuHost`, `Dialogue`, `Shop/Blacksmith`, `QuestJournal`)
- **Cuando** el usuario navega con `WASD` o `Flechas`, cambia pestañas con `Q`/`E`, confirma con `Enter` o `Espacio` y cancela con `Esc` o `Backspace`
- **Entonces** la UI responde de forma uniforme en todos los niveles y `UiControlProfileCore.validate_no_conflicts()` retorna `ok == true`.

### Escenario 4: Consistencia de Prompts en HUD
- **Dado** `InputDeviceCore` en modo `DEVICE_KEYBOARD`
- **Cuando** un HUD consulta `get_prompt(...)` para acciones de gameplay, cámara o UI
- **Entonces** las etiquetas devueltas coinciden exactamente con el mapeo vigente de `GodotPlayerInputAdapter` y `UiControlProfileCore`.

### Escenario 5: Intangibilidad del Gamepad
- **Dado** un mando conectado (o eventos simulados `InputEventJoypadButton` / `InputEventJoypadMotion`)
- **Cuando** el usuario juega o navega en menús con Gamepad
- **Entonces** el comportamiento es idéntico al esquema previo 1:1 NDS.

## 4. Casos Borde y Manejo de Errores
- **Teclas legacy eliminadas (`U`, `Y`, `I`, `K`, `N`, `B` en cancel):** Si un test unitario antiguo simulaba `KEY_U` o `KEY_I` para teclado, deberá actualizarse al nuevo contrato; no se mantienen bindings ocultos que choquen con debug o UX.
- **Reanudación tras cerrar menú con `Espacio`:** Al confirmar/cerrar un diálogo o menú con `Espacio`, el sistema de *input latch* (`_latch_held_actions`) debe impedir que el personaje salte en el mismo frame hasta soltar `Espacio`.
- **Conflictos con atajos de debug (`Tab`, `1-6`, `7-0`, `G`, `V`):** Ninguna tecla de gameplay o UI debe solaparse con los atajos de debug documentados en `contexto_proyecto.md`.

## 5. Fuera de Alcance (Out of Scope)
- Menú de remapeo personalizado de teclas en tiempo de ejecución (keybinding customizer).
- Cambios al mapeo de Gamepad (1:1 NDS).
- Rotación libre de cámara por movimiento continuo del ratón (mouselook FPS/TPS).
