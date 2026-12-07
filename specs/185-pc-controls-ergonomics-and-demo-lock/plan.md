# Plan Técnico: Ergonomía Final de Controles PC y Bloqueo Debug para Demo itch.io

- **Spec Asociada**: `specs/185-pc-controls-ergonomics-and-demo-lock/spec.md`
- **Fecha**: 2026-12-07

## 1. Arquitectura y Diseño de Solución
1. **Ergonomía Teclado + Ratón (`GodotPlayerInputAdapter`, `InputDeviceCore`):**
   - `x` (Levantar/Lanzar/Empujar): `KEY_E` (se elimina `KEY_F` y `Clic Derecho` de `x`).
   - `y` (Target Ring / Magia): `MOUSE_BUTTON_RIGHT` (se mueve `KEY_SHIFT` fuera de `y`).
   - `l` (Ring Lock): `KEY_SHIFT` (se mueve `KEY_Q` fuera de `l`).
   - `r` (Ciclar Magia): `KEY_Q` + pulsos de rueda de ratón (`MOUSE_BUTTON_WHEEL_UP` / `MOUSE_BUTTON_WHEEL_DOWN`) capturados mediante `notify_mouse_wheel_event(event)` / `_pending_wheel_r_pulse: bool` y consumidos en `poll_frame()`.
   - `GodotLevelGameplayBootstrap.handle_unhandled_input()` reenvía eventos de rueda al `PlayerInputPort` del jugador activo (`notify_mouse_wheel_event`).
   - `GodotNpcInteractable`: al interactuar con NPCs desde `GodotPlayerController` / `GodotLevelGameplayBootstrap` / `GodotCombatArenaAdapter`, además de `A` (`Clic Izq / J` / `(B)`), aceptar `X` (`E` en teclado) para hablar/avanzar diálogo; cuando el diálogo está activo, `GodotDialogueFloatingUI` sigue aceptando `Enter`/`Espacio`/`(A)` y también `E` para avanzar si no hay conflicto.
   - `ReturnCrystalPortal`: acepta `KEY_E` (y `KEY_ENTER` / `(B)`), mostrando `[E] -> HUB` en teclado.
   - `InputDeviceCore`: actualizar `ACTION_PROMPTS[DEVICE_KEYBOARD]` (`interact: "[E]"`, `lift: "[E]"`, `magic: "Clic Der"`, `ring_lock: "[Shift]"`, `cycle_magic: "Q / Rueda"`) y `format_gameplay_controls()`.
2. **Modo Demo al Exportar (`PlayerSessionCore`, `GodotLevelGameplayBootstrap`, `export_presets.cfg`):**
   - `game/export_presets.cfg` (`preset.2` `"PoC Dungeon (Windows)"`): añadir `custom_features="demo"`.
   - `PlayerSessionCore`: añadir `is_demo_mode() -> bool` (`_demo_mode_override >= 0` -> bool, si no `OS.has_feature("demo")`) y `set_demo_mode_override(enabled: int)` (`-1` auto, `0` false, `1` true) para tests unitarios aislados.
   - `GodotLevelGameplayBootstrap`: cuando `PlayerSessionCore.is_demo_mode()` es `true`:
     - Bloquear `KEY_TAB` / `JOY_BUTTON_BACK` (debug/telemetría), `KEY_F1` (`BootSelector`), `KEY_1..KEY_6` (pixel scale), `KEY_PAGEUP`/`KEY_PAGEDOWN` (colorimetría) y desactivar `_allow_colorimetry_shortcuts` / `_debug_mode`.
     - Ocultar `DebugModeBadge` y deshabilitar `toggle_debug_mode()`.
   - `poc_dungeon_level.gd` y `forest_level.gd`: respetar `PlayerSessionCore.is_demo_mode()` ocultando cualquier panel/atajo de debug/telemetría en runtime.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/player/player_session_core.gd` | Modificar | `is_demo_mode()` y `set_demo_mode_override()` |
| `game/src/core/input/input_device_core.gd` | Modificar | Prompts teclado actualizados (`E`, `Clic Der`, `Shift`, `Q / Rueda`) |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Nuevos bindings (`E`, `Clic Der`, `Shift`, `Q` + `notify_mouse_wheel_event`) |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Reenvío de rueda de ratón y bloqueo de atajos/overlays debug en Modo Demo |
| `game/src/adapters/level/return_crystal_portal.gd` | Modificar | Prompt `[E] -> HUB` y activación limpia con `E` |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Permitir iniciar diálogo NPC también con botón `X` (`E` en teclado) |
| `game/src/adapters/ui/godot_dialogue_floating_ui.gd` | Modificar | Permitir avanzar diálogo con `KEY_E` cuando está abierto |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Ocultar elementos debug/telemetría si `PlayerSessionCore.is_demo_mode()` |
| `game/export_presets.cfg` | Modificar | `custom_features="demo"` en `"PoC Dungeon (Windows)"` |
| `game/tests/unit/test_keyboard_controls_redesign.gd` | Modificar | Validar nuevo esquema (`E`, `Clic Der`, `Shift`, `Q`, rueda ratón, NPC con `E`) y `is_demo_mode()` |
| `game/tests/unit/test_ui_input_blocking_and_resume_latch.gd` | Modificar | Actualizar simulaciones de `Shift`/`Clic Der`/`E` |
| `game/tests/unit/test_magic_target_ring.gd` | Modificar | Actualizar `KEY_SHIFT` -> `MOUSE_BUTTON_RIGHT` si aplica |
| `game/tests/unit/test_unified_control_profiles_and_menus.gd` | Modificar | Actualizar `KEY_F` -> `KEY_E` para Lift & Carry |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Sección 6 (Tabla Canónica de Controles) |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- Simulación de teclas, botones de ratón (`MOUSE_BUTTON_RIGHT`, `MOUSE_BUTTON_WHEEL_UP/DOWN`) y botones de mando en `GodotPlayerInputAdapter`.
- Simulación de `PlayerSessionCore.set_demo_mode_override(1)` en `GodotLevelGameplayBootstrap` verificando que `Tab`, `F1`, `1..6` y `PageUp/PageDown` son ignorados mientras `Esc`/`P` sigue funcionando.
- Ejecución completa de `.\test.cmd` en verde.
