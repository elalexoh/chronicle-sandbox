# Especificación: Paridad de Controles (Gamepad / Teclado) y HUDs Adaptativos Descongestionados

- **ID**: `19-input-parity-and-adaptive-hud`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
El objetivo de esta especificación es resolver la disparidad de control y la sobrecarga visual de información en las interfaces del proyecto:
1. **Paridad Total de Entrada (Gamepad / Teclado)**: Garantizar que todas las interacciones del juego —navegación en el selector inicial, escala de pixelado, selección de colorimetría, control de viento, alternancia de HUDs y menú de pausa/salida— puedan realizarse de forma fluida y sin bloqueos tanto con control de mando (gamepad) como con teclado y ratón.
2. **HUDs Adaptativos en Caliente**: Detectar en tiempo real el tipo de dispositivo que está enviando el último comando (`KEYBOARD` vs `GAMEPAD`) y adaptar dinámicamente las etiquetas y prompts en pantalla con la convención estándar PC/Xbox (`(A)`, `(B)`, `(X)`, `(Y)`, `[Back]`, `[Start]`, `[D-Pad]`, `[R3]`).
3. **Descongestión Visual de los HUDs**: Reducir el exceso de información en pantalla en el Nivel Bosque (`forest_level.gd`) y en la Mazmorra Tutorial (`main.gd`), ofreciendo una presentación limpia y minimalista por defecto (una sola línea contextual de atajos + telemetría esencial de rendimiento), permitiendo alternar al modo de depuración detallado mediante `[TAB]` o `[Back/Select]`.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Módulo Core de Dispositivo de Entrada `InputDeviceCore`)**:
  - Ubicado en `game/src/core/input/input_device_core.gd`, como clase pura `RefCounted` desacoplada del motor y testeable unitariamente.
  - Constantes de dispositivo:
    - `DEVICE_KEYBOARD = 0`
    - `DEVICE_GAMEPAD = 1`
  - Métodos core:
    - `set_active_device(device: int) -> bool`: Actualiza el dispositivo activo y devuelve `true` si hubo cambio de estado.
    - `get_active_device() -> int`: Retorna el dispositivo activo.
    - `is_gamepad() -> bool` e `is_keyboard() -> bool`.
    - `get_prompt(action_id: String) -> String`: Retorna la representación visual del control para la acción dada (ej. `toggle_hud` -> `"[TAB]"` en teclado, `"[Back]"` en gamepad).
    - `format_hud_shortcuts(context: String) -> String`: Genera la cadena de atajos concisa para el contexto (`"forest"`, `"tutorial"`, `"boot_selector"`).

- **RN-02 (Paridad de Entrada en Boot Selector `boot_selector.gd`)**:
  - **Teclado**: Teclas `[1]` y `[2]` seleccionan directamente; `[Enter]` confirma botón enfocado; flechas Arriba/Abajo navegan.
  - **Gamepad**: `[D-Pad Arriba / Abajo]` o Stick Izquierdo cambia el foco entre los botones (Mazmorra Tutorial / Nivel Bosque); botón `JOY_BUTTON_A` (Sur) confirma la selección del botón enfocado.
  - **Pie de Ayuda Adaptativo**: Actualiza el texto de ayuda inferior según el dispositivo activo:
    - Teclado: `"Atajos: [1] o [2] | [Enter] Confirmar | [ESC] Salir"`
    - Gamepad: `"Atajos: [D-Pad ↑/↓] Navegar | (A) Confirmar"`

- **RN-03 (Paridad de Entrada en Nivel Bosque `forest_level.gd`)**:
  - **Acciones Mapeadas en Gamepad**:
    - **Toggle HUD**: `JOY_BUTTON_BACK` (Select/Back) conmuta el modo extendido/detallado del HUD.
    - **Pixelado**: `JOY_BUTTON_DPAD_UP` aumenta escala de pixelado (ciclo ascendente) y `JOY_BUTTON_DPAD_DOWN` disminuye escala de pixelado (ciclo descendente).
    - **Colorimetría**: `JOY_BUTTON_DPAD_LEFT` y `JOY_BUTTON_DPAD_RIGHT` ciclan los presets cinematográficos hacia atrás y hacia adelante.
    - **Viento**: `JOY_BUTTON_RIGHT_STICK` (R3 / Stick derecho pulsado) cicla la intensidad del viento.
    - **Menú / Volver al Selector**: `JOY_BUTTON_START` regresa inmediatamente a `boot_selector.tscn`.
  - **Descongestión del HUD**:
    - Por defecto, el HUD muestra un panel minimalista en la esquina con telemetría compacta (`FPS`, `RAM`, escala, preset y viento) y una sola línea de atajos adaptativos.
    - Al activar el modo detallado (`[TAB]` / `[Back]`), se despliega la telemetría completa (`ms`, `VRAM`, elevación solar, controls de combate).

- **RN-04 (Paridad y HUD en Mazmorra Tutorial `main.gd`)**:
  - `JOY_BUTTON_BACK` conmuta la visibilidad de la telemetría de depuración detallada (`_hud_label`).
  - `JOY_BUTTON_DPAD_UP` y `JOY_BUTTON_DPAD_DOWN` permiten ajustar la resolución de pixelado en gameplay.
  - `_rof_hud_label` adapta sus prompts en la barra inferior al dispositivo activo (ej. `[Back] Telemetría | [Start] Menú`).

- **RN-05 (Detección en Caliente del Dispositivo)**:
  - En los manejadores de entrada `_unhandled_input` o adaptadores de input, cualquier evento `InputEventKey`, `InputEventMouseButton` o `InputEventMouseMotion` conmuta a `DEVICE_KEYBOARD`.
  - Cualquier evento `InputEventJoypadButton` o `InputEventJoypadMotion` (con magnitud de eje > 0.35 para evitar falsos positivos por drift) conmuta a `DEVICE_GAMEPAD`.
  - La UI refresca sus etiquetas de ayuda al momento del cambio sin introducir costo de rendimiento por frame.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Conmutación de Dispositivo en `InputDeviceCore`
- **Dado** una instancia de `InputDeviceCore` configurada inicialmente en `DEVICE_KEYBOARD`,
- **Cuando** se ejecuta `set_active_device(DEVICE_GAMEPAD)`,
- **Entonces** `is_gamepad()` retorna `true`, `is_keyboard()` retorna `false`,
- **Y** `set_active_device` retorna `true` indicando que hubo cambio.

### Escenario 2: Generación de Prompts Adaptativos
- **Dado** un `InputDeviceCore` en modo `DEVICE_KEYBOARD`,
- **Cuando** se solicita `get_prompt("toggle_hud")` y `get_prompt("wind")`,
- **Entonces** retorna `"[TAB]"` y `"[V]"` respectivamente;
- **Cuando** el dispositivo conmuta a `DEVICE_GAMEPAD`,
- **Entonces** retorna `"[Back]"` y `"[R3]"` respectivamente.

### Escenario 3: Navegación por Gamepad en Boot Selector
- **Dado** que el usuario inicia `boot_selector.tscn` con gamepad,
- **Cuando** pulsa `JOY_BUTTON_DPAD_DOWN`,
- **Entonces** el foco se traslada al botón del Nivel Bosque,
- **Y** al pulsar `JOY_BUTTON_A`, se carga la escena del Bosque.

### Escenario 4: Control de Pixelado, Color y Viento con Gamepad en Bosque
- **Dado** que el jugador está en `forest_level.tscn` usando un mando,
- **Cuando** presiona `JOY_BUTTON_DPAD_RIGHT`, la colorimetría avanza al siguiente preset,
- **Cuando** presiona `JOY_BUTTON_DPAD_UP`, la escala de pixelado avanza,
- **Cuando** presiona `JOY_BUTTON_RIGHT_STICK` (R3), el viento cicla su nivel,
- **Y** cuando presiona `JOY_BUTTON_BACK`, el modo de detalle del HUD se alterna.

---

## 4. Pruebas y Validación
- Pruebas unitarias completas en `game/tests/unit/test_input_device_core.gd` validando:
  - Inicialización y conmutación de estados.
  - Diccionario y generación de prompts de todas las acciones del juego.
  - Formateo de atajos para contextos Bosque, Tutorial y Selector.
- Pruebas unitarias en `game/tests/unit/test_forest_level.gd` y `game/tests/unit/test_boot_selector.gd` verificando paridad de gamepad.
- Validación headless total mediante `.\test.cmd`.
