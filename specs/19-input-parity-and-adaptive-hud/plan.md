# Plan Técnico: Paridad de Controles y HUDs Adaptativos Descongestionados

- **Spec Asociada**: `specs/19-input-parity-and-adaptive-hud/spec.md`
- **Fecha**: 2026-11-13

---

## 1. Arquitectura y Diseño de Solución

1. **Capa Core de Entrada y Dispositivos (`InputDeviceCore`)**:
   - `game/src/core/input/input_device_core.gd`: Clase `RefCounted` pura encargada de modelar el estado del dispositivo de entrada actual (`KEYBOARD` vs `GAMEPAD`), proveer el diccionario canónico de equivalencias de botones/teclas y formatear cadenas breves y contextuales para los HUDs.
   - 100% testeable sin requerir hardware de gamepad físico conectado (permite inyección y simulación de eventos o cambio directo de estado).

2. **Detección en Tiempo Real de Entrada (`InputDeviceAdapter` o Helper en Escenas)**:
   - Evaluador de eventos `InputEvent`:
     - Teclado / Ratón: `InputEventKey`, `InputEventMouseButton`, `InputEventMouseMotion`.
     - Gamepad: `InputEventJoypadButton`, `InputEventJoypadMotion` (con umbral de eje > 0.35 para ignorar ruidos analógicos).
   - Cuando se detecta un cambio de tipo de dispositivo, se notifica y se actualizan los textos de ayuda y HUDs inmediatamente.

3. **Paridad de Controles en `boot_selector.gd`**:
   - Soporte para navegación con Gamepad:
     - D-Pad Arriba/Abajo o Stick Izquierdo transfiere el foco visual entre `_btn_tutorial` y `_btn_forest`.
     - Botón `JOY_BUTTON_A` (Sur) activa el botón enfocado.
     - Botón `JOY_BUTTON_START` o `JOY_BUTTON_BACK` para acciones rápidas.
   - El texto del pie de pantalla se adapta mostrando:
     - Teclado: `"Atajos: Presiona [1] o [2] | [Enter] Confirmar | [ESC] Salir"`
     - Gamepad: `"Atajos: [D-Pad ↑/↓] Navegar | (A) Confirmar"`

4. **Paridad de Controles y Descongestión en `forest_level.gd`**:
   - **Gamepad Mappings**:
     - `JOY_BUTTON_BACK`: Toggle modo detallado del HUD.
     - `JOY_BUTTON_DPAD_UP`: Siguiente nivel de escala de pixelado (+).
     - `JOY_BUTTON_DPAD_DOWN`: Anterior nivel de escala de pixelado (-).
     - `JOY_BUTTON_DPAD_RIGHT`: Siguiente preset de colorimetría.
     - `JOY_BUTTON_DPAD_LEFT`: Anterior preset de colorimetría.
     - `JOY_BUTTON_RIGHT_STICK` (R3): Ciclo de viento.
     - `JOY_BUTTON_START`: Salir a `boot_selector.tscn`.
   - **HUD Rediseñado**:
     - Panel mínimo en esquina: `FPS: 60 | RAM: 142 MB | Scale: 2x | Preset: Noon | Viento: Normal`
     - Línea inferior concisa de atajos contextuales adaptados según teclado o gamepad.
     - Panel detallado (solo visible si se activa con `[TAB]` / `[Back]`): Métricas completas (ms, VRAM), controles de combate y notas de diseño.

5. **Paridad y HUD en `main.gd`**:
   - `JOY_BUTTON_BACK`: Toggle panel de depuración (`_hud_label`).
   - `JOY_BUTTON_DPAD_UP` / `DOWN`: Ajuste de escala de pixelado.
   - Barra de estado inferior adaptativa mostrando prompts según dispositivo.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/input/input_device_core.gd` | **Crear** | Clase pura `RefCounted` con constantes, prompts de acciones y formateador de HUDs. |
| `game/tests/unit/test_input_device_core.gd` | **Crear** | Pruebas unitarias de conmutación de dispositivos, prompts y formateo de atajos. |
| `game/src/scenes/boot_selector.gd` | **Modificar** | Soporte de navegación y selección con D-Pad/A de gamepad y texto de ayuda dinámico. |
| `game/levels/forest/forest_level.gd` | **Modificar** | Mapeo completo de gamepad (Back, D-Pad, R3, Start), HUD descongestionado y adaptativo. |
| `game/src/scenes/main.gd` | **Modificar** | Mapeo de Back y D-Pad para telemetría y pixelado en gamepad, prompts adaptativos. |
| `game/tests/unit/test_boot_selector.gd` | **Modificar / Crear** | Pruebas unitarias para selector de arranque y navegación. |
| `game/tests/unit/test_forest_level.gd` | **Modificar** | Pruebas de paridad de gamepad y HUD descongestionado en el nivel bosque. |

---

## 3. Contratos e Interfaces

### Acciones y Prompts Soportados en `InputDeviceCore`
```gdscript
const ACTION_PROMPTS = {
    DEVICE_KEYBOARD: {
        "toggle_hud": "[TAB]",
        "pixel_scale": "[1-6 / +/-]",
        "pixel_up": "[+]",
        "pixel_down": "[-]",
        "color_next": "[G]",
        "color_prev": "[Shift+G]",
        "color_select": "[7-0 / G]",
        "wind": "[V]",
        "exit": "[ESC]",
        "move": "WASD",
        "jump": "Espacio",
        "attack": "J / Z",
        "menu": "[ESC / P]"
    },
    DEVICE_GAMEPAD: {
        "toggle_hud": "[Back]",
        "pixel_scale": "[D-Pad ↑/↓]",
        "pixel_up": "[D-Pad ↑]",
        "pixel_down": "[D-Pad ↓]",
        "color_next": "[D-Pad →]",
        "color_prev": "[D-Pad ←]",
        "color_select": "[D-Pad ←/→]",
        "wind": "[R3]",
        "exit": "[Start]",
        "move": "Stick / D-Pad",
        "jump": "(A)",
        "attack": "(B)",
        "menu": "[Start]"
    }
}
```

---

## 4. Estrategia de Pruebas y Verificación
- Pruebas unitarias con GutTestLite (`test_input_device_core.gd`):
  1. Estado inicial por defecto (`DEVICE_KEYBOARD`).
  2. Conmutación correcta al cambiar a `DEVICE_GAMEPAD` y detección de eventos.
  3. Prompts correctos devueltos para todas las acciones en ambos dispositivos.
  4. Formateo de cadenas compactas para Bosque, Mazmorra y Selector.
- Pruebas de integración en escenas (`test_forest_level.gd` y `test_boot_selector.gd`):
  1. Simulación de eventos de gamepad (D-Pad, Back, R3, Start).
  2. Verificación de cambio de escala, color y viento ante eventos de gamepad.
  3. Comprobación de que el HUD no satura la pantalla en modo normal.
- Validación final con `.\test.cmd` garantizando 0 fallos.
