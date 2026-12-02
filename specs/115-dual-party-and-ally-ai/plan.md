# Plan Técnico: Party Dual (Durazno + El Cruzado), Cambio de Líder y Aliado IA

- **Spec Asociada**: `specs/115-dual-party-and-ally-ai/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
1. **Core Puro (`game/src/core/party/`)**:
   - `AllyAICore` (`RefCounted`): Máquina de estados a 60 Hz (`FOLLOW`, `ENGAGE`, `ATTACK`, `KO`) que calcula vector de movimiento `Vector2` (plano XZ) y disparo de ataque melee (`should_attack`) a partir de `leader_pos`, `ally_pos`, `enemy_positions` y `is_alive`.
   - `PartyControllerCore` (`RefCounted`): Coordina `PartyRosterCore`, `active_leader_id`, `switch_leader()`, `check_leader_ko_autoswap()` y `is_party_wiped()`.
2. **Input (`PlayerInputPort` + `GodotPlayerInputAdapter`)**:
   - Añadir `is_switch_party_just_pressed() -> bool` (`D-Pad Left/Right` en mando, `Tab` en teclado).
   - Desactivar el disparo directo de presets de cámara con `D-Pad Left/Right` sin modificador (se conserva `cycle_camera_preset` vía Menú `Opciones`).
3. **Adaptador de Jugador y Orquestador Universal (`GodotPlayerController` + `GodotPartyOrchestrator`)**:
   - Añadir modo IA en `GodotPlayerController` (`set_ai_controlled(enabled)` + `apply_ai_drive(move_dir_xz, trigger_attack)`).
   - `GodotPartyOrchestrator` (`Node`): Instancia a `El Cruzado` junto a `Durazno` (aplicando su tinte azul acero provisional), ejecuta `AllyAICore` a 60 Hz sobre el compañero no activo, gestiona `switch_leader()` actualizando el target de `GodotFollowCameraAdapter`, el `CombatResolverCore` y la barra de vida del HUD.
   - Integrar `GodotPartyOrchestrator` en `main.gd`, `tutorial_level.gd`, `forest_level.gd`, `hub_level.gd` y `hub_town_prototype.gd`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/party/ally_ai_core.gd` | Crear | Lógica pura de seguimiento y combate melee del Aliado IA |
| `game/src/core/party/party_controller_core.gd` | Crear | Cambio de líder, bloqueo si KO, auto-swap y wipe check |
| `game/src/core/ports/player_input_port.gd` (o `game/src/core/player_input_port.gd`) | Modificar | Añadir `is_switch_party_just_pressed()` |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Mapear `D-Pad Left/Right` y `Tab` a cambio de líder |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Soporte `set_ai_controlled()` + `apply_ai_drive()` |
| `game/src/adapters/party/godot_party_orchestrator.gd` | Crear | Orquestador scene-agnostic de los 2 personajes y cámara |
| `game/src/scenes/main.gd`, `tutorial_level.gd`, `forest_level.gd`, `hub_level.gd`, `hub_town_prototype.gd` | Modificar | Montar `GodotPartyOrchestrator` |
| `game/tests/unit/test_dual_party_and_ally_ai.gd` | Crear | Pruebas unitarias de `PartyControllerCore`, `AllyAICore` e input |

## 3. Estrategia de Pruebas
- `test_dual_party_and_ally_ai.gd`:
  - Cambio de líder `Durazno <-> El Cruzado` y rechazo si el compañero está en `0 HP`.
  - Auto-swap automático cuando el líder cae a `0 HP` y `is_party_wiped()` cuando ambos caen.
  - `AllyAICore`: `FOLLOW` hacia el líder, `teleport` si excede distancia máxima, `ENGAGE/ATTACK` hacia enemigo cercano y `KO` si HP == 0.
  - `GodotPartyOrchestrator` instanciación y swap limpio sin fugas.
