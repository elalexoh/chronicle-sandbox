# Plan de Implementación: Pulido de Combate, Transiciones Suaves, Líneas Cinéticas y Ataque Aéreo en Picada

- **Spec ID**: `specs/47-combat-polish-and-aerial-slam`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura Técnica y Objetivos

Este plan aborda los 5 aspectos de pulido del combate cuerpo a cuerpo manteniendo la separación de arquitectura limpia (Core `RefCounted` vs Adaptadores Godot):

```
+-------------------------------------------------------------+
|                     MeleeCombatCore                         |
|  - Rediseño de STATE_JUMP_ATTACK:                           |
|    * Fase de Picada (Plunge): velocidad vertical negativa y |
|      avance hacia adelante.                                 |
|    * Fase de Aterrizaje (Landing Recovery): 8 frames tras   |
|      tocar suelo con ventana activa de impacto sísmico.     |
+------------------------------+------------------------------+
                               |
                               v
+-------------------------------------------------------------+
|               GodotCharacterVisualAdapter                   |
|  - RN-01: Rediseño cinemático de ATTACK_2 (revés horizontal)|
|  - RN-02: Amortiguación inercial hacia IDLE (5 frames)      |
|  - RN-03: Clamping vertical de ATTACK_3 (Y >= 0.02m)        |
|  - RN-04: Pose de estocada en picada y choque con el suelo  |
|  - RN-05: Malla procedural de líneas cinéticas (SpeedLines) |
+-------------------------------------------------------------+
```

---

## 2. Componentes Afectados y Cambios Detallados

### 2.1 Core de Combate (`game/src/core/combat/melee_combat_core.gd` y `melee_combat_config.gd`)
- **`MeleeCombatConfig`**:
  - `jump_attack_plunge_speed_fx32: int = 24576` (equivale a $\approx -6.0\text{ m/s}$ vertical).
  - `jump_attack_forward_step_fx32: int = 12288` (equivale a $\approx +3.0\text{ m/s}$ frontal).
  - `jump_attack_landing_recovery_frames: int = 8`.
  - `jump_attack_total_air_frames: int = 40` (límite máximo de caída).
- **`MeleeCombatCore`**:
  - `STATE_JUMP_ATTACK` distingue entre caída aérea (`_is_plunging`) y recuperación de impacto (`_is_landing_recovery`).
  - Al detectar `is_on_floor`:
    - Si venía en caída, entra en impacto/recuperación durante `jump_attack_landing_recovery_frames`.
    - La hitbox de impacto sísmico se activa en el aterrizaje.
    - Concluidos los frames de aterrizaje, transiciona a `STATE_IDLE`.
  - Métodos nuevos:
    - `is_jump_attack_plunging() -> bool`
    - `is_jump_attack_landing() -> bool`
    - `get_jump_attack_vertical_velocity() -> float`

### 2.2 Adaptador de Jugador (`game/src/adapters/godot_player_controller.gd`)
- Al procesar `STATE_JUMP_ATTACK`:
  - Si está en picada aérea, inyecta velocidad vertical de descenso rápido y velocidad horizontal frontal según el ángulo de encaramiento `facing_angle_rad`.
  - Si está en recuperación de aterrizaje, frena el avance horizontal para asentar el golpe.

### 2.3 Adaptador Visual (`game/src/adapters/godot_character_visual_adapter.gd`)
1. **RN-01: ATTACK_2 (Revés Horizontal Limpio)**:
   - Partida ($t=0$): Brazo derecho recogido a la izquierda del torso ($X \approx -0.45$, rotación $Y \approx 0.95$, $X \approx 0.15$), espada horizontal a la altura del pecho, torso girado $+0.40$ rad.
   - Término ($t=1$): Barrido horizontal hacia la derecha ($X \approx 0.45$, rotación $Y \approx -1.0$), torso girado a $-0.45$ rad.
   - `SlashArcMesh`: Orientado horizontalmente a la altura del pecho ($Y \approx 0.48\text{m}$, rotación `(deg_to_rad(-8.0), 0.0, deg_to_rad(-180.0))`).
2. **RN-02: Transición Amortiguada a IDLE**:
   - Variables de recuperación: `_recovery_blend_frames: int = 0`, `_last_combat_state: String = ""`.
   - Cuando el estado de combate pasa a `IDLE`, se activa un contador de recuperación de 5 frames (o ~0.083s) que interpola las rotaciones del brazo y espada con `lerp` exponencial suave hacia reposo, impidiendo el chasquido abrupto de 1 frame.
3. **RN-03: Límite de Suelo en ATTACK_3**:
   - Calibrar rotación máxima descendente: `_right_arm_node.rotation.x = lerpf(-2.05, 0.35, w3)` y `_sword_pivot.rotation.x = lerpf(-1.60, 0.45, w3)`.
   - Con la longitud de la espada Executioner ($1.02\text{m}$), la punta permanece en $Y \ge 0.02\text{m}$ en todo momento.
   - En el instante de impacto ($t3 \approx 0.40$), emitir un anillo de choque plano y chispas a ras de suelo ($Y \approx 0.03\text{m}$).
4. **RN-04: Animación y VFX de Ataque Aéreo en Picada**:
   - En caída: Brazo derecho tenso vertical hacia abajo (`_right_arm_node.rotation.x = -1.45`, `_sword_pivot.rotation.x = -1.55`), torso inclinado adelante `_character_root.rotation.x = 0.35`.
   - En aterrizaje: Clavat agachado en pose de impacto contra el suelo con onda de choque expansiva.
5. **RN-05: Líneas Cinéticas Procedurales (Speed Lines)**:
   - Nuevo nodo `_speed_lines_mesh` (`MeshInstance3D`) con geometría procedural de rayos triangulares estrechos (*needles*) orientados tangencialmente al plano del tajo.
   - Material unshaded con `BLEND_MODE_ADD` y alfa reactivo sincronizado con la fase de velocidad máxima del corte ($t \in [0.18, 0.55]$).

---

## 3. Estrategia de Pruebas Unitarias

Nuevo archivo de pruebas: `game/tests/unit/test_combat_polish_and_aerial_slam.gd`:
1. `test_attack_2_horizontal_sweep_direction_and_bounds`: Comprueba que las rotaciones del brazo y torso en `ATTACK_2` barren de izquierda a derecha sin inversiones extrañas.
2. `test_idle_recovery_smooth_transition`: Valida que al volver a IDLE tras un ataque, las rotaciones de miembros se interpolan suavemente durante 5 frames en vez de resetearse a cero en 1 tick.
3. `test_attack_3_sword_tip_never_penetrates_floor`: Verifica geométricamente que la punta de la espada Executioner permanece siempre a $Y \ge 0.02\text{m}$.
4. `test_aerial_slam_plunge_and_landing_recovery`: Comprueba en `MeleeCombatCore` que `STATE_JUMP_ATTACK` genera velocidad de descenso, detecta suelo, transiciona a aterrizaje (8 frames) y luego vuelve a IDLE.
5. `test_speed_lines_mesh_instantiated_and_synced`: Comprueba que `SpeedLinesMesh` está presente, configurado con blend add y se activa en la fase de impacto del ataque.

---

## 4. Matriz Canónica y Cero Regresiones
- Ejecutar `.\test.cmd` para garantizar que los 230 tests anteriores y los nuevos pasen con 0 fallos.
- Actualizar `docs/contexto_proyecto.md` en la matriz y roadmap.