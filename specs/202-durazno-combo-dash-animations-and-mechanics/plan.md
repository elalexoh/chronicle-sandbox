# Plan Técnico: Nuevas Animaciones de Combo/Dash de Durazno y Adaptación de Mecánicas

- **Spec Asociada**: `specs/202-durazno-combo-dash-animations-and-mechanics/spec.md`
- **Fecha**: 2026-12-11

## 1. Arquitectura y Diseño de Solución

El cambio sigue estrictamente la arquitectura **Clean Core / Hexagonal** y el pipeline **Model-First**:

1. **Exportación Model-First en Blender (`durazno_combo_v2.glb`):**
   - Los archivos existentes (`durazno_lowpoly.glb`, `durazno_animations.fbx`, `durazno_animations.glb`) no se modifican, quedando como respaldo íntegro.
   - En `durazno_animations.blend`, a partir de la acción `PropB_FULL_COMBO_PREVIEW` (`60 fps`), se generan 6 acciones individuales limpias sobre `Armature`:
     - Corrección del flip de `237.2°` en el brazo derecho (`f80`) mediante continuidad de cuaterniones.
     - Conversión a clips *in-place* (eliminando el desplazamiento horizontal acumulado `X/Y` en `mixamorig:Hips` relativo al primer frame del clip y preservando el movimiento vertical `Z` del salto en `Attack_3` y la respiración/altura de cadera).
   - Se exporta `game/assets/models/characters/durazno/durazno_combo_v2.glb` con la misma *rest pose*, escala `1u = 1m` y jerarquía `mixamorig:*`.

2. **Núcleo Puro de Combate y Locomoción (`game/src/core/`):**
   - `MeleeCombatCore` incorpora `STATE_DASH`, un contador de *cooldown* (`_dash_cooldown_frames_remaining`), cancelación de `FOLLOW_THROUGH` mediante Dash, salto corto determinista `FX32` al entrar en `STATE_ATTACK_3` (`consume_attack_3_jump_impulse()`), y modo frontal para `STATE_CHARGE_ATTACK` (`charge_attack_is_spin = false`) con frenado *anti-overshoot*.
   - `PlayerInputPort` suma el contrato `is_dash_just_pressed()` / `is_dash_held()` y `InputDeviceCore` registra los prompts `[Ctrl]` / `[LT/RT]` sin colisionar con ninguna tecla/botón existente.
   - `CharacterVisualCore` trata `STATE_DASH` como estado de combate a 60 Hz continuos (sin cuantización a 15 FPS) para preservar la fluidez de un desplazamiento de ~16 frames.

3. **Adaptadores Godot (`game/src/adapters/`):**
   - `GodotPlayerInputAdapter` lee `KEY_CTRL` y `JOY_AXIS_TRIGGER_LEFT`/`JOY_AXIS_TRIGGER_RIGHT` (`>= 0.5`) con soporte de bloqueo modal e *input latch* (`&"dash"`).
   - `GodotCharacterVisualAdapter` carga selectivamente `durazno_combo_v2.glb` sobre el `AnimationPlayer` de Durazno (sin romper el *early return* actual de `durazno_lowpoly.glb`) y desactiva el disco/giro 360° cuando `charge_attack_is_spin == false`.
   - `GodotPlayerController` aplica el impulso vertical de `ATTACK_3` y respeta `is_dash_invulnerable()` en `receive_enemy_hit()`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/models/characters/durazno/durazno_combo_v2.glb` | Crear | Paquete glTF 2.0 con los 6 clips v2 recortados, in-place y sin flip `f80`. |
| `game/src/core/ports/player_input_port.gd` | Modificar | Añadir contrato `is_dash_just_pressed()` y `is_dash_held()`. |
| `game/src/core/input/input_device_core.gd` | Modificar | Registrar prompts de `"dash"` (`[Ctrl]` / `[LT/RT]`). |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Calibrar timings 60 Hz de combo/carga, salto `ATTACK_3`, estocada frontal y parámetros `DASH`. |
| `game/src/core/combat/melee_combat_core.gd` | Modificar | Implementar `STATE_DASH`, i-frames, cooldown, cancel de `FOLLOW_THROUGH`, salto `ATTACK_3` y carga frontal. |
| `game/src/core/combat/combat_resolver_core.gd` | Modificar | Soportar alcance frontal `charge_attack_reach` cuando `CHARGE_ATTACK` no es spin 360°. |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir `STATE_DASH` y ruta `durazno_combo_v2_path`. |
| `game/src/core/character_visual_core.gd` | Modificar | Incluir `STATE_DASH` en `is_combat_state()`. |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Leer `KEY_CTRL` y `LT`/`RT` con *input latch* y simulación en tests. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Cargar `durazno_combo_v2.glb`, resolver `STATE_DASH` y adaptar VFX de estocada frontal. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Aplicar salto `ATTACK_3` y bloquear daño enemigo durante i-frames de Dash. |
| `game/tests/fakes/fake_player_input.gd` | Modificar | Simular `dash_just_pressed` y `dash_held`. |
| `game/tests/unit/test_melee_combat.gd` | Modificar | Pruebas de nuevo combo/salto `ATTACK_3`, estocada frontal `CHARGE_ATTACK` y mecánica completa de `DASH`. |
| `game/tests/unit/test_input_device_core.gd` / `test_player_input_adapter.gd` | Modificar | Pruebas de `Ctrl` / `LT` / `RT`, prompts e *input latch* sin regresiones. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar tabla canónica de controles (Sección 6) con `Dash` (`Ctrl` / `LT/RT`). |

## 3. Contratos, Modelos e Interfaces

### 3.1 Clips y Rangos en `durazno_combo_v2.glb` (60 fps, In-Place)
| Clip | Tramo origen (`PropB_FULL_COMBO_PREVIEW`) | Duración aprox. | Notas |
| :--- | :--- | :--- | :--- |
| `Durazno_Attack_1` | `f24 – f43` (o `f24 – f50`) | 20–27f | Tajo derecho cruzado + estocada izquierda. |
| `Durazno_Attack_2` | `f50 – f77` | 28f | Doble tajo cruzado rápido con recogida. |
| `Durazno_Attack_3` | `f77 – f103` | 27f | Flip `f80` corregido; conserva altura `Z` de salto. |
| `Durazno_Charge_Stance` | `f154 – f166` | 13f | Preparación agachada (brazos atrás). |
| `Durazno_Charge_Attack` | `f154 – f181` | 28f | Carga + estocada frontal doble. |
| `Durazno_Dash` | `f166 – f181` | 16f | Acelerón rasante evasivo in-place. |

### 3.2 Nuevos Contratos en `MeleeCombatCore` / `MeleeCombatConfig`
```gdscript
# En MeleeCombatCore:
const STATE_DASH: String = "DASH"
func is_dashing() -> bool
func is_dash_invulnerable() -> bool
func get_dash_cooldown_frames() -> int
func consume_attack_3_jump_impulse() -> float

# En MeleeCombatConfig:
var attack_3_jump_velocity: float = 4.8
var charge_attack_is_spin: bool = false
var charge_attack_step_frames: int = 15
var charge_attack_step_fx32: int = 420
var charge_attack_reach: float = 2.25
var dash_total_frames: int = 16
var dash_iframes_end_frame: int = 12
var dash_cooldown_frames: int = 27
var dash_speed_fx32: int = 620
```

### 3.3 Nuevo Contrato de Entrada (`PlayerInputPort`)
```gdscript
func is_dash_just_pressed() -> bool
func is_dash_held() -> bool
```
- **Teclado:** `KEY_CTRL`.
- **Gamepad:** `JOY_AXIS_TRIGGER_LEFT >= 0.5` o `JOY_AXIS_TRIGGER_RIGHT >= 0.5`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes requeridos:**
  - `FakePlayerInput`: añade `dash_just_pressed` y `dash_held` para probar determinísticamente `MeleeCombatCore` a 60 Hz sin depender de `Input`.
  - `FakeCombatFeedback` y `CombatTargetCore`: reutilizados para validar hitbox frontal de `CHARGE_ATTACK` y slam de `ATTACK_3`.
- **Casos de prueba unitarios:**
  1. `ATTACK_1 -> ATTACK_2 -> ATTACK_3` con salto corto determinista (`consume_attack_3_jump_impulse() > 0`) y transición limpia a `IDLE`.
  2. `CHARGE_ATTACK` frontal: dirección de impacto dentro del cono frontal (`melee_arc_dot_threshold`) con alcance `charge_attack_reach`, sin golpear detrás ni girar 360°, y frenado *anti-overshoot*.
  3. `DASH`: activación en suelo en 8 direcciones (y por *facing* sin input), bloqueo de hitbox, *i-frames* hasta `dash_iframes_end_frame`, cooldown de `dash_cooldown_frames`, cancelación de `FOLLOW_THROUGH` de `ATTACK_1/2/3/CHARGE_ATTACK` y rechazo cuando carga objeto o en `hitstop`.
  4. Input y no regresión: `GodotPlayerInputAdapter` (`KEY_CTRL`, `LT`, `RT`, latch al cerrar UI), `InputDeviceCore` (`[Ctrl]` / `[LT/RT]`) y auditoría completa con `test_keyboard_controls_redesign.gd` y `test_unified_ui_control_profile_and_all_levels_audit.gd`.
  5. Carga de `durazno_combo_v2.glb` en `GodotCharacterVisualAdapter` preservando `durazno_lowpoly.glb`.
- **Verificación manual / integración:**
  - Ejecutar `.\test.cmd` tras cada fase.
  - Validar visualmente en `animation_showroom_level.tscn` o `poc_sandbox.tscn` que Durazno ejecuta los 3 ataques, el ataque cargado frontal y el dash sin pops en el frame 80 ni colisión con `Ring Lock` (`Shift` / `LB`).

## 5. Riesgos y Consideraciones Técnicas

- **Early return en `GodotCharacterVisualAdapter._load_external_animations_if_present()`:** actualmente retorna al detectar `Durazno_Attack_1` y `Durazno_Idle` dentro de `durazno_lowpoly.glb`. Es obligatorio inyectar `durazno_combo_v2.glb` **antes** de ese `return` y reconstruir `Durazno_Charge_Walk` después.
- **Root motion residual en Blender:** si no se remueve el delta horizontal `X/Y` de `mixamorig:Hips`, el personaje se teletransportará hacia atrás al terminar cada clip en Godot. Se verificará por script en Blender que `Hips.x/y` arranque y permanezca centrado en el origen relativo al clip.
- **Tests existentes dependientes de `MeleeCombatConfig`:** algunos tests de `test_melee_combat.gd` pueden asumir `charge_attack` en 360° o timings previos; se ajustarán explícitamente a la nueva spec manteniendo intacta la cobertura de hitstop, knockback y *anti-overshoot*.
- **Gitflow (`feature/201-chest-baked-lowpoly`):** antes de iniciar `sdd-implement`, resolver el estado pendiente de `feature/201` y abrir `feature/202-durazno-combo-dash-animations-and-mechanics` desde `development`.
