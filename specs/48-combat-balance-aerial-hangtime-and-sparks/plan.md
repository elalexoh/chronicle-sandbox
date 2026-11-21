# Plan de Implementación: Rebalanceo de Impulso de Combate, Ataque Aéreo con Hangtime, Chispas Retro y Retiro de SpeedLines

- **Spec ID**: `specs/48-combat-balance-aerial-hangtime-and-sparks`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura Técnica y Objetivos

```
+-------------------------------------------------------------+
|                     MeleeCombatConfig                       |
|  - attack_2_step_fx32 = 450                                 |
|  - attack_3_step_fx32 = 950                                 |
|  - jump_attack_hangtime_frames = 5                          |
|  - jump_attack_plunge_speed_fx32 = 330 (~4.8 m/s)           |
|  - jump_attack_forward_step_fx32 = 170 (~2.5 m/s)           |
+------------------------------+------------------------------+
                               |
                               v
+-------------------------------------------------------------+
|                     MeleeCombatCore                         |
|  - is_jump_attack_hangtime() -> bool                        |
|  - is_jump_attack_plunging() -> bool (post-hangtime)        |
+------------------------------+------------------------------+
                               |
                               v
+-------------------------------------------------------------+
|               GodotCharacterVisualAdapter                   |
|  - Eliminación total de SpeedLinesMesh                      |
|  - CPUParticles3D direccionales de Chispas Retro (Sparks)   |
|  - Pose de Hangtime con espada levantada y descenso parabólico|
|  - Micro-Screen Shake en Finisher y aterrizaje de picada    |
+-------------------------------------------------------------+
```

---

## 2. Componentes Afectados y Cambios Detallados

### 2.1 Core de Combate (`melee_combat_config.gd` y `melee_combat_core.gd`)
- En `MeleeCombatConfig`:
  - `attack_2_step_fx32 = 450` (en vez de 650).
  - `attack_3_step_fx32 = 950` (en vez de 1800, eliminando el exceso desproporcionado).
  - `attack_3_step_frames = 12` (en vez de 14).
  - `jump_attack_hangtime_frames: int = 5`.
  - `jump_attack_plunge_speed_fx32: int = 330` ($\approx -4.8\text{ m/s}$ en vez de $-8.78\text{ m/s}$).
  - `jump_attack_forward_step_fx32: int = 170` ($\approx +2.49\text{ m/s}$).
- En `MeleeCombatCore`:
  - `is_jump_attack_hangtime() -> bool`: Verdadero mientras `STATE_JUMP_ATTACK` esté en `_state_frame <= _config.jump_attack_hangtime_frames` y no esté en `_is_landing_recovery`.
  - `is_jump_attack_plunging() -> bool`: Verdadero si `_state == STATE_JUMP_ATTACK and _state_frame > _config.jump_attack_hangtime_frames and not _is_landing_recovery`.
  - Durante el hangtime, `get_step_forward_velocity` retorna `Vector3.ZERO`.

### 2.2 Controlador de Jugador (`godot_player_controller.gd`)
- Si `_combat_core.is_jump_attack_hangtime()`:
  - `velocity.y = 0.0`
  - `velocity.x = 0.0`
  - `velocity.z = 0.0`
- Si `_combat_core.is_jump_attack_plunging()`:
  - `velocity.x = step_vel.x`
  - `velocity.z = step_vel.z`
  - `velocity.y = -_combat_core.get_jump_attack_plunge_speed()`

### 2.3 Adaptador Visual (`godot_character_visual_adapter.gd`)
- **Remover SpeedLines**:
  - Eliminar `_speed_lines_mesh`, `_speed_lines_material`, `_build_speed_lines_mesh()`, `_generate_speed_lines_mesh()` y `get_speed_lines_mesh()`.
- **Integrar Chispas Retro (`_sparks_particles`)**:
  - `CPUParticles3D` con emisión de conos direccionales rápidos (10 partículas, vida $0.15\text{s}$, velocidad $4.5\text{ m/s}$, material aditivo amarillo/blanco `Color(1.0, 0.95, 0.5)`).
  - Se disparan al entrar en la ventana activa de corte de cada golpe (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`).
- **Pose de Hangtime en Ataque Aéreo**:
  - Si $tj < 0.25$ (fase de hangtime): pose con espada en alto sobre el hombro (`_right_arm_node.rotation.x = -1.8`, `_sword_pivot.rotation.x = -1.6`).
  - Si $tj \ge 0.25$: espada apuntando al suelo en descenso.

### 2.4 Micro-Screen Shake en Finisher y Aterrizaje
- En `FollowCameraCore` / `GodotPlayerController`:
  - Añadir soporte para `trigger_impact_shake(amplitude: float = 0.04, duration: float = 0.05)` disparado al conectar el suelo en `ATTACK_3` y al aterrizar en `STATE_JUMP_ATTACK`.

---

## 3. Estrategia de Pruebas Unitarias
- Archivo: `game/tests/unit/test_combat_balance_and_hangtime.gd`:
  1. `test_combat_combo_forward_step_proportions`: Verifica que `attack_1_step_fx32 == 0`, `attack_2_step_fx32 == 450`, `attack_3_step_fx32 == 950`.
  2. `test_jump_attack_hangtime_suspends_vertical_velocity`: Valida que los primeros 5 frames de `JUMP_ATTACK` están en hangtime con velocidad vertical contenida.
  3. `test_speed_lines_mesh_is_completely_removed`: Verifica que `_speed_lines_mesh` no existe en la jerarquía del Clavat.
  4. `test_sparks_particles_instantiated_and_emitted_on_slash`: Verifica que el emisor de chispas retro existe y se dispara en la fase activa de ataque.

---

## 4. Matriz Canónica y Cero Regresiones
- Ejecutar `.\test.cmd` garantizando que los 235 tests anteriores y los nuevos pasen al 100%.
- Actualizar `docs/contexto_proyecto.md`.