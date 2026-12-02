# Plan Técnico: Bloqueo de Controles en Menús/Diálogos e Input Latch al Reanudar

- **Spec Asociada**: `specs/145-ui-input-blocking-and-resume-latch/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución

La solución centraliza el bloqueo modal de controles y la limpieza de estado en `GodotLevelGameplayBootstrap` y `GodotPlayerInputAdapter`, manteniendo paridad *Scene-Agnostic* en todos los niveles sin lógica ad-hoc por escena:

1. **Bloqueo por Tokens y *Input Latch* en `GodotPlayerInputAdapter`**:
   - Se introduce un conjunto de fuentes de bloqueo (`_block_sources: Dictionary` indexado por `StringName`) con `acquire_input_block(source_id)` y `release_input_block(source_id)`.
   - Mientras `_block_sources` no esté vacío (`is_input_blocked() == true`), `poll_frame()` limpia todos los estados `_curr_*_just_pressed`, `_curr_camera_snap_step` y `_prev_*_down`, y todos los getters (`get_dpad_vector()`, `is_button_*_held()`, `is_button_*_just_pressed()`, etc.) devuelven estado inactivo (`Vector2.ZERO` / `false`).
   - Al pasar de bloqueado a desbloqueado (`_block_sources` queda vacío), se ejecuta `_latch_held_actions()`: cada botón de acción (`a`, `b`, `x`, `y`, `l`, `r`, `start`, `switch_party`, `cam_preset_next`, `cam_preset_prev`, `cam_left`, `cam_right`, `cam_up`, `cam_down`) que esté físicamente presionado en ese instante se registra en `_latched_actions`.
   - En cada `poll_frame()` posterior y en los getters `is_button_*_held()`, un botón latcheado devuelve `false` hasta que el hardware/simulador reporte al menos un frame con `raw_down == false`, momento en el que se elimina su entrada de `_latched_actions`.
   - El vector de movimiento (`get_dpad_vector()`) **no** se latchea: al desbloquearse, responde de inmediato si el jugador mantiene una dirección.

2. **Cancelación de Estado en Curso (`MagicCasterCore`, `GodotPlayerController`, `GodotMagicSystemOrchestrator`, `GodotPartyOrchestrator`)**:
   - `MagicCasterCore` expone `cancel_channeling()` para abortar una canalización activa de `[Y]` (*Target Ring*) sin ejecutar el hechizo y notificando al `MagicFeedbackPort`.
   - `GodotPlayerController` expone `cancel_active_actions_for_ui_pause()` para poner `velocity = Vector3.ZERO`, resetear `MeleeCombatCore` (cancelando carga `[A]` o combo en curso) y cancelar canalización de `MagicCasterCore`.
   - `GodotMagicSystemOrchestrator` expone `set_input_paused(paused: bool)` para suprimir `tick_visuals` / `step_magic` y ocultar el anillo activo mientras hay UI modal abierta.
   - `GodotPartyOrchestrator` expone `set_paused(paused: bool)` para pausar `step_party`, desactivar `enable_auto_physics_step` del aliado y limpiar su velocidad al pausar.

3. **Orquestación Modal en `GodotLevelGameplayBootstrap`**:
   - Mantiene `_ui_block_sources: Dictionary` con `acquire_ui_block(source_id)` y `release_ui_block(source_id)`.
   - Al pasar de `0` a `>= 1` fuentes: cancela acciones activas del jugador, pausa físicas de jugador y aliado, pausa magia y adquiere el bloqueo en `GodotPlayerInputAdapter`.
   - Al pasar de `>= 1` a `0` fuentes: libera el bloqueo en `GodotPlayerInputAdapter` (activando el *latch* de botones mantenidos) y reanuda físicas de jugador, aliado y magia.
   - Conecta automáticamente `GodotPauseMenuHost.pause_state_changed` (`&"pause_menu"`) y expone `register_dialogue_ui()`, `register_shop_ui()` y `register_quest_journal_hud()` para conectar sus señales de apertura/cierre (`&"dialogue"`, `&"shop_blacksmith"`, `&"quest_journal"`).
   - En `handle_unhandled_input()`, bloquea atajos de cámara (`C`, `Z`, `D-Pad Left/Right`) si `is_ui_blocked()` es `true`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Bloqueo por tokens (`acquire/release_input_block`) e *input latch* para botones de acción/cámara al reanudar. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Añadir `cancel_channeling()` para abortar `[Y]` sin lanzar hechizo. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Añadir `cancel_active_actions_for_ui_pause()` (velocidad a cero, reset melee y cancelación mágica). |
| `game/src/adapters/magic/godot_magic_system_orchestrator.gd` | Modificar | Añadir `set_input_paused(paused: bool)` para pausar visuales/magia en modo modal. |
| `game/src/adapters/party/godot_party_orchestrator.gd` | Modificar | Añadir `set_paused(paused: bool)` para pausar IA/físicas del aliado y cambio de líder. |
| `game/src/adapters/ui/godot_dialogue_floating_ui.gd` | Modificar | Emitir señal `dialogue_session_started` (o exponer conexión a `DialogueCore.dialogue_started`) al iniciar diálogo. |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Gestión unificada de `_ui_block_sources`, registro de UIs modales y bloqueo de atajos de cámara. |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Registrar `DialogueFloatingUI` y `ShopBlacksmithUI` en `_bootstrap_gameplay`. |
| `game/tests/unit/test_ui_input_blocking_and_resume_latch.gd` | Crear | Suite unitaria headless que valida bloqueo, *latch*, reset de estado y fuentes compuestas. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la spec `145-ui-input-blocking-and-resume-latch` en la Matriz Canónica e historial. |

## 3. Contratos, Modelos e Interfaces

### `GodotPlayerInputAdapter`
- `func acquire_input_block(source_id: StringName) -> void`
- `func release_input_block(source_id: StringName) -> void`
- `func is_input_blocked() -> bool`
- `func is_action_latched(action_name: StringName) -> bool` (para inspección en tests)

### `MagicCasterCore`
- `func cancel_channeling() -> void`

### `GodotPlayerController`
- `func cancel_active_actions_for_ui_pause() -> void`

### `GodotLevelGameplayBootstrap`
- `func acquire_ui_block(source_id: StringName) -> void`
- `func release_ui_block(source_id: StringName) -> void`
- `func is_ui_blocked() -> bool`
- `func register_dialogue_ui(dialogue_ui: GodotDialogueFloatingUI) -> void`
- `func register_shop_ui(shop_ui: GodotShopBlacksmithUI) -> void`
- `func register_quest_journal_hud(journal_hud: GodotQuestJournalHud) -> void`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - Uso de `set_ignore_hardware_inputs(true)` + `set_simulated_key()` / `set_simulated_button()` en `GodotPlayerInputAdapter` para simular pulsaciones y sueltas deterministas frame a frame sin depender de hardware real.
  - `FakeMagicFeedback` existente en `game/tests/fakes/` para verificar `cancel_channeling()` en `MagicCasterCore`.
- **Casos de prueba unitarios** (`game/tests/unit/test_ui_input_blocking_and_resume_latch.gd`):
  1. Bloqueo con múltiples fuentes (`&"pause_menu"`, `&"dialogue"`, `&"shop_blacksmith"`, `&"quest_journal"`): permanece bloqueado hasta liberar todas.
  2. *Input Latch* al reanudar para botones de acción (`B`, `A`, `X`, `Y`, `L`, `R`, `Start`, `SwitchParty`) y atajos de cámara: devuelven `false` en `just_pressed` e `is_held` mientras sigan pulsados tras reanudar, y vuelven a responder tras 1 frame en estado suelto.
  3. Movimiento (`get_dpad_vector()`) devuelve `Vector2.ZERO` mientras está bloqueado, pero responde inmediatamente al reanudar si se mantiene dirección.
  4. `MagicCasterCore.cancel_channeling()` aborta la canalización `[Y]` sin ejecutar hechizo, y `GodotPlayerController.cancel_active_actions_for_ui_pause()` limpia velocidad y carga melee.
  5. `GodotLevelGameplayBootstrap` bloquea atajos de cámara (`KEY_C`, `KEY_Z`) mientras hay UI modal abierta.
- **Verificación de regresión**: Ejecutar `.\test.cmd` completo (581+ tests en verde).

## 5. Riesgos y Consideraciones Técnicas
- **Orden de polling**: Si `GodotPlayerController` o `GodotMagicSystemOrchestrator` consultan `is_button_y_held()` o `is_button_a_held()` antes de `poll_frame()`, el estado bloqueado/latcheado debe aplicarse también en tiempo real dentro de los getters `is_button_*_held()`, no solo en `poll_frame()`.
- **Botón `Start` / `Esc` al cerrar el Menú de Pausa**: `handle_unhandled_input` procesa `Esc`/`P`/`Start` por evento; al cerrar el menú, `GodotPlayerInputAdapter` debe latchear `Start` si sigue presionado para evitar reabrir o disparar lógica dependiente de `is_button_start_just_pressed()`.
- **Cambios locales previos**: `poc_sandbox.tscn` y `stage_05_magic.tscn` tienen cambios sin commitear previos a esta spec; hacer `git stash` (o separar) antes de ejecutar `.\gitflow.cmd feature start 145-ui-input-blocking-and-resume-latch`.
