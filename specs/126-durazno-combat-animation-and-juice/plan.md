# Plan Técnico: Mejora de Animaciones de Combate y Game Feel (Juice) de Durazno

- **Spec Asociada**: `specs/126-durazno-combat-animation-and-juice/spec.md`
- **Fecha**: 2026-11-29

## 1. Arquitectura y Diseño de Solución
Se mantiene estrictamente el aislamiento **Clean Core**:
1. **Capa Core (`game/src/core/`)**:
   - `MeleeCombatConfig`: Añadir `attack_3_jump_cancel_frame: int = 29` y `jump_buffer_frames: int = 6`.
   - `MeleeCombatCore`: Registrar `_jump_buffer_frames` al detectar pulsación de `[B]` durante `STATE_ATTACK_3` / `STATE_ATTACK_1/2`, y permitir cancelación de `is_in_attack_lock()` cuando `_state == STATE_ATTACK_3` y `_state_frame >= _config.attack_3_jump_cancel_frame` ante `consume_jump_cancel_request()`.
2. **Capa Shaders (`game/assets/shaders/`)**:
   - `retro_nds.gdshader`: Añadir `uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;` y aplicarlo en `ALBEDO` / `EMISSION` de forma análoga a `painterly_character.gdshader`.
3. **Capa Adaptadores (`game/src/adapters/`)**:
   - `GodotCharacterVisualAdapter`:
     - Detectar huesos de columna (`mixamorig_Spine`, `mixamorig_Spine1`) en `_mixamo_skeleton` y aplicarles fracción de `torso_rad` durante combate y recuperación.
     - Extender `_apply_mixamo_arm_bone_overrides` a `STATE_JUMP_ATTACK` y activar `SwordRibbonTrailMesh` en la fase de descenso.
     - Corregir condición de `_is_recovering` en `STATE_IDLE` para permitir interpolación suave incluso cuando `_right_hand_bone_attachment != null`.
     - Añadir micro-shake lateral en `_character_root.position` cuando `is_hitstopped == true` durante combate.
     - Añadir `trigger_combat_squash(target_scale: Vector3, duration: float)` con `Tween` seguro (`kill()` previo e `is_inside_tree()`).
     - Unificar `trigger_impact_shake()` delegando al grupo `"follow_camera"` (`trigger_shake`) en lugar de crear tweens directos sobre `cam.h_offset/v_offset`.
     - Añadir `trigger_damage_flash(duration: float)` sobre materiales con `damage_flash` y hooks opcionales de SFX con variación de `pitch_scale`.
   - `GodotPlayerController`:
     - Exponer en `@export_group("Combat Game Feel & Audio")` los parámetros de squash, micro-shake, trauma y `AudioStream`s opcionales.
     - Conectar `consume_jump_cancel_request()` con el ciclo de salto de `PlayerLocomotionCore`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Parámetros `attack_3_jump_cancel_frame` y `jump_buffer_frames` |
| `game/src/core/combat/melee_combat_core.gd` | Modificar | Cancelación de `ATTACK_3` con salto y buffer determinista |
| `game/assets/shaders/retro_nds.gdshader` | Modificar | Uniform `damage_flash` para parpadeo de impacto |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Fix `JUMP_ATTACK` Mixamo, recuperación suave, torsión `Spine`, micro-shake en hitstop, squash & stretch en ataques, trauma unificado y hooks SFX |
| `game/src/adapters/godot_player_controller.gd` | Modificar | `@export` de tuning de Game Feel/Audio y conexión de jump-cancel |
| `game/tests/unit/test_durazno_combat_juice_and_animations.gd` | Crear | Pruebas unitarias de todas las RN-01..RN-05 |
| `game/tests/run_tests.gd` | Modificar | Registrar la nueva suite de tests |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica y Roadmap con Spec 126 |

## 3. Contratos, Modelos e Interfaces
- `MeleeCombatCore.notify_jump_pressed_during_combat() -> void`
- `MeleeCombatCore.consume_jump_cancel_request() -> bool`
- `GodotCharacterVisualAdapter.trigger_combat_squash(target_scale: Vector3, duration: float = 0.14) -> void`
- `GodotCharacterVisualAdapter.trigger_damage_flash(duration: float = 0.06) -> void`
- `GodotCharacterVisualAdapter.play_combat_sfx(event_name: String) -> void`

## 4. Estrategia de Pruebas y Mocks
- **Fakes utilizados**: `FakePlayerInput` para simular pulsaciones de `[A]` y `[B]` en frames exactos de `MeleeCombatCore`; `GodotCharacterVisualAdapter` instanciado en headless con `Skeleton3D` mockeado o rig fallback verificando rotaciones, `_is_recovering`, `SwordRibbonTrailMesh` y ausencia de errores en `is_inside_tree() == false`.
- **Casos de prueba**:
  1. `ATTACK_3` libera `is_in_attack_lock()` en `frame >= attack_3_jump_cancel_frame` si hay jump buffer `[B]`.
  2. `JUMP_ATTACK` en rig Mixamo aplica rotación de brazos y activa trail en descenso.
  3. Transición `ATTACK_1 -> IDLE` mantiene `_is_recovering == true` con `_right_hand_bone_attachment` y decae a `0` en `0.0833s`.
  4. `is_hitstopped == true` aplica micro-shake en `_character_root.position` sin avanzar `stepped_time`.
  5. `play_combat_sfx` sin streams asignados y `trigger_combat_squash` fuera de `SceneTree` no generan errores en headless.

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad con `test_combo_attack_pose_and_trail_sync.gd` y `test_durazno_full_animation_lifecycle.gd`**: Se ejecutará toda la suite `.\test.cmd` para garantizar cero regresiones en tests existentes de pose, trails y aterrizaje.
