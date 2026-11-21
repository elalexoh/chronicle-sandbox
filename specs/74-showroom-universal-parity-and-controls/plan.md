# Plan Técnico: Unificación y Paridad Universal en el Showroom de Animaciones

- **Spec Asociada**: `specs/74-showroom-universal-parity-and-controls/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
El nivel Showroom (`AnimationShowroomLevel`) se alinea con la arquitectura general del proyecto mediante:
1. **Menú de Configuración Unificado**:
   - Se instancian `StartMenuCore` y `GodotClassicConfigMenuAdapter`.
   - Se configuran las 11 opciones (0 a 10), marcando como `disabled: true` las que no aplican (Colorimetría, Viento) y asignando en la fila 10 `"Volver al Hub"`.
   - `_unhandled_input` intercepta `KEY_ESCAPE` y `JOY_BUTTON_START` para abrir/cerrar el menú mediante `set_start_menu_open()`, congelando la física del jugador (`_player.enable_auto_physics_step(!is_open)`).
2. **Desacoplamiento de Ratón**:
   - En `_unhandled_input`: sólo `MOUSE_BUTTON_MIDDLE` activa `_mouse_orbiting`.
   - `MOUSE_BUTTON_LEFT` y `MOUSE_BUTTON_RIGHT` quedan completamente libres para que `GodotPlayerInputAdapter` procese ataque y lift/carry respectivamente.
   - La rueda del ratón (`WHEEL_UP` / `WHEEL_DOWN`) continúa manejando el zoom del `OrbitInspectionCameraCore`.
3. **Limpieza de UI de Showroom**:
   - Se elimina la creación de los dos paneles fijos invasivos (`PanelContainer` con botones y texto desactualizado).
   - Se añade un footer sutil adaptativo o se delega en el HUD canónico, mostrando los atajos unificados (`J / Clic Izq`, `F / Clic Der`, `Z/C`, `TAB: Modelo`).
4. **Preservación de Helpers de Inspección**:
   - Se mantienen los métodos de depuración e inspección (`_on_next_model_pressed()`, `_toggle_pause()`, `_toggle_slow_motion()`, `_toggle_walk()`) para garantizar retrocompatibilidad total con la suite de pruebas unitarias existente.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Integrar `GodotClassicConfigMenuAdapter`, liberar clics de ratón a botón central, eliminar UI flotante pesada y conectar fila 10 a `"Volver al Hub"`. |
| `game/tests/unit/test_showroom_universal_parity.gd` | Crear | Pruebas unitarias de menú retro en Showroom, no captura de clics izquierdo/derecho para órbita y etiqueta `"Volver al Hub"`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar la Matriz Canónica y registrar la Spec 74. |

## 3. Contratos, Modelos e Interfaces
- **Menú Configuración**:
  - `is_start_menu_open() -> bool`
  - `set_start_menu_open(open: bool) -> void`
  - Filas deshabilitadas: Colorimetría (`row 6`), Viento (`row 7`).
  - Fila 10: `"Volver al Hub"`.
- **Eventos de Ratón**:
  - `MOUSE_BUTTON_MIDDLE`: conmuta `_mouse_orbiting`.
  - `MOUSE_BUTTON_LEFT` / `MOUSE_BUTTON_RIGHT`: ignorados por la cámara orbital (procesados por `GodotPlayerInputAdapter`).

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes**: No se requieren nuevos fakes, se utilizan los existentes en `game/tests/fakes/`.
- **Pruebas Automatizadas**:
  - `test_showroom_scene_contains_explicit_nodes` existente sigue pasando.
  - Nueva suite `test_showroom_universal_parity.gd`:
    1. `test_showroom_opens_start_menu_on_escape_and_pauses_player`: Verifica apertura modal con `KEY_ESCAPE`, estado del menú y pausa de física.
    2. `test_showroom_menu_contains_disabled_rows_and_return_to_hub`: Verifica filas 6 y 7 disabled y fila 10 como `"Volver al Hub"`.
    3. `test_showroom_mouse_orbit_middle_button_frees_left_right`: Verifica que clics izquierdo y derecho no activan `_mouse_orbiting`, pero clic medio sí.
- **Verificación**: Ejecutar `.\test.cmd` garantizando 100% en verde (todas las pruebas anteriores + nuevas).

## 5. Riesgos y Consideraciones Técnicas
- Modo `@tool`: Todo el menú modal y la captura de input deben estar protegidos con `if Engine.is_editor_hint(): return` para no interferir con la edición en el editor de Godot.
- `Engine.time_scale`: Si se usó cámara lenta o pausa antes de abrir el menú o salir, debe asegurarse el reset a `1.0` al cerrar o cambiar de escena.
