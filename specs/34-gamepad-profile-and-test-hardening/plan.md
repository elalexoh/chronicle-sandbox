# Plan Técnico: Perfil Canónico de Mando, Erradicación de Conflictos y Suite de Pruebas Robustas

- **Spec Asociada**: `specs/34-gamepad-profile-and-test-hardening/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

### 1.1 Arquitectura de Despacho Único de Input
- **Causa Raíz del Salto de Opciones**: En `forest_level.gd`, `_unhandled_input` interceptaba los eventos de gamepad (`JOY_BUTTON_DPAD_UP`, `JOY_BUTTON_DPAD_DOWN`, etc.) y modificaba `_start_menu_core.set_cursor_index(...)`. Acto seguido, en el mismo frame de física, `_player.get_input_adapter().poll_frame()` detectaba la misma pulsación en `_input.is_menu_down_just_pressed()` y `step_menu()` volvía a incrementar el cursor.
- **Solución Arquitectónica (Single-Source of Truth)**:
  1. Delegar el 100% de la navegación del Menú START al ciclo unificado `_start_menu_core.step_menu()` consumiendo `PlayerInputPort`.
  2. En `_unhandled_input`, cuando el menú está abierto, consumir el evento (`get_viewport().set_input_as_handled()`) o ignorar el despacho duplicado para que no haya dos capas modificando el cursor.
  3. Eliminar los atajos directos de `D-Pad` en gameplay que modificaban pixelado y colorimetría solar en `forest_level.gd` y `main.gd`, dejando la cruceta 100% libre para el movimiento determinista del personaje.
  4. Actualizar `InputDeviceCore` para reflejar el perfil canónico limpio de gamepad sin atajos conflictivos en el D-Pad.

### 1.2 Suite de Pruebas Robustas (Test Hardening)
- **`test_player_input_adapter.gd`**: Nueva suite dedicada a `GodotPlayerInputAdapter` que evalúa:
  - Inicialización limpia y valores por defecto.
  - Generación de vectores de cruceta (teclas, botones de D-Pad, sticks analógicos con deadzone).
  - Flancos `just_pressed` (B, A, X, L, R, Start, Menu Up/Down/Left/Right, Confirm, Cancel).
  - Soporte de múltiples IDs de Gamepad sin hardcodear ID 0.
- **Ampliación de `test_magic_target_ring.gd`**:
  - Pruebas para combinaciones de hechizos: `Gravity` (Thunder + Blizzard) y `Holy` (Thunder/Blizzard + Cure).
  - Tiers 2 y 3 (`Blizzara`, `Blizzaga`, `Thundara`, `Thundaga`, `Cura`, `Curaga`).
  - Límite de recarga en Altar elemental cuando la bolsa de Magicite está llena (10 esferas).
- **Ampliación de `test_clavat_equipment.gd` / `ClavatStatsCore`**:
  - Fórmula de mitigación de daño: `take_damage(raw)` con defensa, verificando el mínimo innegociable de 1 HP.
  - Bono de daño físico (`get_bonus_melee_damage()`) y mágico (`get_bonus_magic_damage()`).
  - Recálculo de HP máximo y actual al equipar y desequipar armaduras.
  - Curación segura con tope en `max_hp`.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/input/input_device_core.gd` | Modificar | Actualizar prompts de gamepad eliminando atajos conflictivos de D-Pad en gameplay. |
| `game/levels/forest/forest_level.gd` | Modificar | Eliminar atajos de D-Pad en gameplay; eliminar doble despacho de eventos en menú; delegar en `step_menu()`. |
| `game/src/scenes/main.gd` | Modificar | Eliminar atajos de D-Pad en gameplay; unificar comportamiento de navegación con mando. |
| `game/tests/unit/test_player_input_adapter.gd` | Crear | Pruebas unitarias completas de `GodotPlayerInputAdapter`. |
| `game/tests/unit/test_magic_target_ring.gd` | Modificar | Nuevas pruebas para fusiones `Gravity`, `Holy`, Tiers 2/3 y límite de Altar. |
| `game/tests/unit/test_clavat_equipment.gd` | Modificar | Nuevas pruebas para mitigación de daño, cálculo de bonos y límites de curación en `ClavatStatsCore`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la especificación 34 y actualizar la matriz canónica con las nuevas suites de pruebas. |

---

## 3. Contratos, Modelos e Interfaces
- `PlayerInputPort`: Se garantiza que `is_menu_up_just_pressed()` y `is_menu_down_just_pressed()` sean la única fuente autoritativa de desplazamiento del cursor en menús.
- `GodotPlayerInputAdapter`: Mantiene compatibilidad 1:1 con `PlayerInputPort`, soportando `Input.get_connected_joypads()` y deadzone de 0.25 para el stick analógico.
- `ClavatStatsCore`: Asegura que `take_damage(raw_damage: int) -> int` aplique la fórmula canónica `maxi(1, raw_damage - get_total_defense() / 3)`.

---

## 4. Estrategia de Pruebas y Mocks
- **Runner Headless**: Ejecución automatizada con `.\test.cmd`.
- **Nuevas Pruebas Unitarias**:
  - Cobertura de input: D-pad digital, stick deadzone, `poll_frame()` determinista.
  - Cobertura de magia: Fusión elemental de 2 y 3 anillos en `MagicSpellConfig`.
  - Cobertura RPG: Cálculos de mitigación y límites de estadísticas en `ClavatStatsCore`.
- **Cero Fugas de Memoria**: Ningún objeto huérfano al finalizar la suite.

---

## 5. Riesgos y Consideraciones Técnicas
- **Sensibilidad de Stick Analógico**: Para evitar drift en menús, `GodotPlayerInputAdapter` mantendrá un umbral de `0.45` para considerar un stick como comando direccional en el menú, y requerirá volver a la zona muerta (`< 0.25`) para permitir una nueva pulsación (`just_pressed`).
