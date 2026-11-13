# Plan Técnico: Sistema de Combate Cuerpo a Cuerpo y Feedback Retro (`05-melee-combat-and-feedback`)

- **Spec Asociada**: `specs/05-melee-combat-and-feedback/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
Siguiendo las skills `action-rpg-combat-and-physics`, `godot-headless-and-gdscript` y `nds-retro-3d-and-shaders`, toda la matemática de combate, ventanas de combo a `60 Hz`, impulsos `FX32`, resolución de daño, *hitstop* y ciclo de vida de objetivos vive en `game/src/core/combat/` como clases `RefCounted` 100% libres de `SceneTree`.

### 1.1 Subsistema de Combate en el Core (`game/src/core/combat/`)
1. **`MeleeCombatConfig` (`RefCounted`)**:
   - Define las constantes y duraciones en frames de `60 Hz` (`NDS_TICK_RATE = 60.0`, `FX32_ONE = 4096`):
     - **Combo en suelo (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`)**:
       - `attack_1_total_frames = 18`, `attack_1_active_start = 4`, `attack_1_active_end = 11`, `attack_1_step_fx32 = 819` (`~0.20` u/frame durante los primeros frames de impulso), `attack_1_damage = 15`, `attack_1_knockback_fx32 = 1228`, `attack_1_hitstop_frames = 3`.
       - `attack_2_total_frames = 18`, `attack_2_active_start = 4`, `attack_2_active_end = 11`, `attack_2_step_fx32 = 860`, `attack_2_damage = 18`, `attack_2_knockback_fx32 = 1433`, `attack_2_hitstop_frames = 3`.
       - `attack_3_total_frames = 26`, `attack_3_active_start = 6`, `attack_3_active_end = 15`, `attack_3_step_fx32 = 1146`, `attack_3_damage = 30`, `attack_3_knockback_fx32 = 2457`, `attack_3_hitstop_frames = 5`.
     - **Ataque Cargado (`CHARGING -> CHARGE_READY -> CHARGE_ATTACK`)**:
       - `charge_threshold_frames = 14` (empieza a cargar al mantener `[A]`), `charge_ready_frames = 30` (`0.50s` a `60 Hz`), `charge_move_speed_multiplier = 0.50`.
       - `charge_attack_total_frames = 24`, `charge_attack_active_start = 3`, `charge_attack_active_end = 16`, `charge_attack_damage = 42`, `charge_attack_knockback_fx32 = 2867`, `charge_attack_hitstop_frames = 5`, `charge_attack_radius = 2.4`.
     - **Ataque Aéreo (`JUMP_ATTACK`)**:
       - `jump_attack_total_frames = 20`, `jump_attack_active_start = 3`, `jump_attack_active_end = 16`, `jump_attack_damage = 22`, `jump_attack_knockback_fx32 = 1638`, `jump_attack_hitstop_frames = 4`, `jump_attack_fall_boost = 4.0`.
     - **Geometría de Alcance**:
       - `melee_reach = 1.85` metros, `melee_arc_dot_threshold = 0.15` (cono frontal amplio de `~160°` para los tajos de espada; `360°` para `CHARGE_ATTACK`).

2. **`MeleeCombatCore` (`RefCounted`)**:
   - Máquina de estados determinista del atacante: `IDLE`, `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGING`, `CHARGE_READY`, `CHARGE_ATTACK`, `JUMP_ATTACK`.
   - Gestiona:
     - Contador `swing_id: int` incremental en cada ataque ejecutado.
     - Ventana de *input buffering* (`_buffered_next_combo: bool`) cuando se presiona `[A]` durante `ATTACK_1` o `ATTACK_2`.
     - Acumulador de frames de retención de `[A]` (`_a_hold_frames`) para transicionar a `CHARGING` y `CHARGE_READY`, y disparar `CHARGE_ATTACK` al soltar `[A]`.
     - Control de `_air_attack_used: bool` que se resetea al tocar el suelo (`is_on_floor == true`).
     - Temporizador de `_hitstop_frames_remaining: int` que congela el avance de frames del ataque actual cuando conecta un golpe (máximo `1` aplicación de hitstop al jugador por `swing_id`).
     - Multiplicador de velocidad de locomoción (`0.0` en combo de suelo y `CHARGE_ATTACK`, `0.5` en `CHARGING`/`CHARGE_READY`, `1.0` en `IDLE`) y velocidad de micro-impulso frontal (`step_forward_velocity: Vector3`).

3. **`CombatTargetCore` (`RefCounted`)**:
   - Representa el estado puro de cualquier objetivo/monstruo o Dummy en la arena:
     - Propiedades: `target_id: String`, `max_hp: int`, `current_hp: int`, `defense: int`, `is_immortal: bool`, `spawn_position: Vector3`, `current_position: Vector3`, `respawn_seconds: float`.
     - Estado reactivo: `is_defeated() -> bool`, `hitstop_frames_remaining: int`, `flash_frames_remaining: int`, `knockback_velocity: Vector3`, `total_damage_taken: int`, `last_hit_swing_id: int`.
     - En cada tick (`step_target(delta: float)`):
       - Si está en `hitstop`, descuenta frames sin moverse.
       - Si tiene `knockback_velocity`, desplaza `current_position` y amortigua la velocidad exponencialmente/linealmente en base a `60 Hz`.
       - Si está `DEFEATED`, avanza el reloj de `respawn` y al completarse restaura `current_hp = max_hp` y `current_position = spawn_position`.

4. **`CombatResolverCore` (`RefCounted`) y `CombatFeedbackPort` (`RefCounted`)**:
   - Evalúa colisión espacial/angular pura entre la posición/orientación del Clavat y una lista de `CombatTargetCore` cuando `MeleeCombatCore.is_hitbox_active()` es verdadero.
   - Si el objetivo está dentro del radio (`melee_reach` o `charge_attack_radius`), dentro del arco frontal (salvo en `CHARGE_ATTACK` que es `360°`), vivo (`not is_defeated()`) y no ha sido golpeado por el `swing_id` actual:
     - Calcula `final_damage = maxi(1, raw_damage - target.defense)`.
     - Aplica el daño al `CombatTargetCore`, activa su `hitstop_frames`, `flash_frames`, vector de `knockback` horizontal y aplica `hitstop` al `MeleeCombatCore`.
     - Notifica a `CombatFeedbackPort`:
       - `on_hit_landed(target_id: String, damage: int, world_position: Vector3, is_finisher_or_charge: bool)`
       - `on_target_defeated(target_id: String, world_position: Vector3)`
       - `on_target_respawned(target_id: String, world_position: Vector3)`

### 1.2 Integración con Locomoción, Visuales y Adaptadores Godot 4
1. **`PlayerInputPort` / `GodotPlayerInputAdapter` / `FakePlayerInput`**:
   - Se añade `is_button_a_held() -> bool`.
   - En `GodotPlayerInputAdapter`, `[A]` responde a `Z`, `K`, `Enter`, `Clic Izquierdo` (`MOUSE_BUTTON_LEFT`) y `JOY_BUTTON_B` (Botón Este), mientras `[B]` (Salto) responde a `Espacio`, `X`, `J` y `JOY_BUTTON_A` (Botón Sur).
2. **`CharacterVisualConfig` / `CharacterVisualCore` / `GodotCharacterVisualAdapter`**:
   - Se añaden los estados de animación de combate (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGING`, `CHARGE_ATTACK`, `JUMP_ATTACK`) con prioridad sobre `RUN`/`IDLE`.
   - En `GodotCharacterVisualAdapter`, se adjunta una malla Low-Poly Chibi de **Espada Clavat** en `RightHandSocket` y **Escudo Redondo** en `LeftHandSocket` con `retro_nds.gdshader`, además de un arco visual de corte (*Slash Trail Mesh*) y poses de tajo/giro sincronizadas a `15 FPS` stepped.
3. **`GodotCombatArenaAdapter` (`Node3D`)**:
   - Materializa en el *Test Arena* los `3` objetivos definidos en `ArenaLayoutConfig`:
     - `dummy_immortal` en `Vector3(0.0, 0.0, 0.5)` (Dummy de madera/paja inmortal).
     - `enemy_goblin_left` en `Vector3(-3.0, 0.0, 1.0)` (`60 HP`, respawn `3.0s`).
     - `enemy_goblin_right` en `Vector3(3.0, 0.0, 1.0)` (`60 HP`, respawn `3.0s`).
   - Renderiza el parpadeo blanco/rojo de daño, el desplazamiento por *knockback*, barras/etiquetas compactas de estado y los **Números de Daño Flotantes Pixel-Art** (`Label3D` con `texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST` y parábola ascendente).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/player_input_port.gd` | Modificar | Añadir `is_button_a_held() -> bool` para detectar carga de `[A]`. |
| `game/src/core/combat/melee_combat_config.gd` | Crear | Parámetros `FX32` y frames a `60 Hz` para combo 1-2-3, carga, salto, alcance y *hitstop*. |
| `game/src/core/combat/combat_feedback_port.gd` | Crear | Puerto para emitir eventos de impacto, números de daño, derrota y *respawn*. |
| `game/src/core/combat/combat_target_core.gd` | Crear | Entidad pura de objetivo (Dummy inmortal o enemigo con HP, *knockback*, parpadeo y *respawn*). |
| `game/src/core/combat/melee_combat_core.gd` | Crear | Máquina de estados de combate del Clavat (`ATTACK_1..3`, `CHARGING`, `CHARGE_ATTACK`, `JUMP_ATTACK`, *hitstop*, micro-impulso `FX32`). |
| `game/src/core/combat/combat_resolver_core.gd` | Crear | Resolución espacial/angular de *Hitbox/Hurtbox*, cálculo de daño y prevención de multi-hit por `swing_id`. |
| `game/src/core/arena/arena_layout_config.gd` | Modificar | Añadir configuración de spawns para `dummy_immortal` y los `2` enemigos mortales de prueba. |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir constantes de estados visuales de combate. |
| `game/src/core/character_visual_core.gd` | Modificar | Soportar estado de combate activo y congelamiento por *hitstop* en el reloj stepped. |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Implementar `is_button_a_held()` y mapeo `Z`/`K`/`Enter`/`Clic Izquierdo` para `[A]`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Añadir Espada y Escudo Low-Poly en sockets, poses de ataque y efecto de carga/giro. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Integrar `MeleeCombatCore` con `PlayerLocomotionCore` y `CharacterVisualCore`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Crear | Instanciar vistas 3D del Dummy y enemigos, parpadeo de daño y números flotantes retro en el *Test Arena*. |
| `game/src/scenes/main.gd` | Modificar | Conectar `CombatResolverCore` y `GodotCombatArenaAdapter` en el loop de `60 Hz` y mostrar telemetría de combate en el HUD. |
| `game/tests/fakes/fake_player_input.gd` | Modificar | Soportar `button_a_held` en los tests unitarios. |
| `game/tests/fakes/fake_combat_feedback.gd` | Crear | Doble de prueba (`FakeCombatFeedback`) que registra golpes, daños, derrotas y *respawns*. |
| `game/tests/unit/test_melee_combat.gd` | Crear | Suite de pruebas unitarias para `RN-01` a `RN-07` y casos borde. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar arquitectura y marcar `05-melee-combat-and-feedback` como Completado al cerrar. |

## 3. Contratos, Modelos e Interfaces

### `MeleeCombatCore` (`game/src/core/combat/melee_combat_core.gd`)
```gdscript
class_name MeleeCombatCore
extends RefCounted

const STATE_IDLE: String = "IDLE"
const STATE_ATTACK_1: String = "ATTACK_1"
const STATE_ATTACK_2: String = "ATTACK_2"
const STATE_ATTACK_3: String = "ATTACK_3"
const STATE_CHARGING: String = "CHARGING"
const STATE_CHARGE_READY: String = "CHARGE_READY"
const STATE_CHARGE_ATTACK: String = "CHARGE_ATTACK"
const STATE_JUMP_ATTACK: String = "JUMP_ATTACK"

func _init(config: MeleeCombatConfig = null, input_port: PlayerInputPort = null) -> void
func step_combat(is_on_floor: bool, is_holding_y_stance: bool, current_facing_rad: float, delta: float) -> float
func get_state() -> String
func get_swing_id() -> int
func is_hitbox_active() -> bool
func is_in_attack_lock() -> bool
func get_move_speed_multiplier() -> float
func get_step_forward_velocity(facing_rad: float) -> Vector3
func apply_attacker_hitstop(frames: int) -> void
func get_hitstop_frames_remaining() -> int
```

### `CombatResolverCore` (`game/src/core/combat/combat_resolver_core.gd`)
```gdscript
class_name CombatResolverCore
extends RefCounted

func _init(
	config: MeleeCombatConfig = null,
	feedback_port: CombatFeedbackPort = null
) -> void
func resolve_active_hitbox(
	attacker_pos: Vector3,
	attacker_facing_rad: float,
	combat_core: MeleeCombatCore,
	targets: Array[CombatTargetCore]
) -> int
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakePlayerInput`: Simulación determinista de pulsaciones y retenciones de `[A]`, `[B]`, `[Y]` y cruceta de 8 direcciones.
  - `FakeCombatFeedback`: Captura eventos `on_hit_landed`, `on_target_defeated` y `on_target_respawned` sin instanciar nodos 3D.
- **Casos de prueba unitarios (`game/tests/unit/test_melee_combat.gd`)**:
  1. `test_ground_three_hit_combo_chains_with_input_buffering_and_step_forward` (`RN-01`).
  2. `test_combo_allows_8_direction_reorientation_between_slashes` (`RN-01`).
  3. `test_holding_button_a_charges_at_half_speed_and_releases_spin_slash_360` (`RN-02`).
  4. `test_air_jump_attack_triggers_once_per_jump_and_resets_on_landing` (`RN-03`).
  5. `test_hitbox_resolver_prevents_multihit_per_swing_and_applies_hitstop_and_knockback` (`RN-04`, `RN-05`).
  6. `test_immortal_dummy_survives_while_mortal_target_dies_and_respawns` (`RN-06`).
  7. `test_holding_button_y_stance_blocks_melee_attack_initiation` (Caso borde).
- **Verificación CLI**: Ejecución de `.\test.cmd` con `0` fallos.

## 5. Riesgos y Consideraciones Técnicas
- **Determinismo a 60 Hz**: `MeleeCombatCore` convierte `delta` a avances de ticks de `60 Hz` (o acumula fracciones de frame) para que las ventanas de combo y *hitstop* funcionen exactamente igual en tests unitarios y en runtime.
- **Modo Headless Seguro**: Los números flotantes y mallas de objetivos en `GodotCombatArenaAdapter` usan recursos nativos ligeros compatibles con Dummy renderer en `--headless`.
