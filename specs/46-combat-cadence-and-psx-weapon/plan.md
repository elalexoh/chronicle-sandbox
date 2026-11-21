# Plan Técnico: Cadencia de Combate Estilo Zelda / FFCC y Arma PSX Executioner

- **Spec**: `specs/46-combat-cadence-and-psx-weapon/spec.md`
- **Fase**: SDD Fase 2 (Planificación)

---

## 1. Arquitectura y Componentes Afectados

```mermaid
flowchart TD
    Config["MeleeCombatConfig\n(Timings Zelda/FFCC a 60 Hz)"] --> CombatCore["MeleeCombatCore\n(Buffer & Combo Cancel Windows)"]
    Config --> VisualAdapter["GodotCharacterVisualAdapter\n(Duraciones de latigazo elástico)"]
    Model["Executioner GLTF\n(1C.WEP.gltf)"] --> VisualAdapter
    VisualAdapter --> RightHand["RightHandSocket\n(Instancia de espada PSX)"]
    VisualAdapter --> LeftHand["LeftHandSocket\n(Escudo retirado/invisible)"]
```

---

## 2. Modificaciones Detalladas por Archivo

### 2.1 `game/src/core/combat/melee_combat_config.gd`
- **Tiempos de Ataque**:
  - `attack_1_total_frames = 26` (antes 18)
  - `attack_1_active_start = 6`
  - `attack_1_active_end = 16`
  - `attack_1_combo_cancel_frame = 16`
  - `attack_2_total_frames = 28` (antes 18)
  - `attack_2_active_start = 6`
  - `attack_2_active_end = 17`
  - `attack_2_combo_cancel_frame = 17`
  - `attack_2_step_frames = 10`
  - `attack_3_total_frames = 38` (antes 26)
  - `attack_3_active_start = 8`
  - `attack_3_active_end = 22`
  - `attack_3_step_frames = 14`
  - `charge_attack_total_frames = 36` (antes 24)
  - `charge_attack_active_start = 4`
  - `charge_attack_active_end = 26`

### 2.2 `game/src/adapters/godot_character_visual_adapter.gd`
- **Duraciones de Animación**:
  - Actualizar `_get_attack_duration_sec`:
    - `STATE_ATTACK_1`: `26.0 / MeleeCombatConfig.NDS_TICK_RATE`
    - `STATE_ATTACK_2`: `28.0 / MeleeCombatConfig.NDS_TICK_RATE`
    - `STATE_ATTACK_3`: `38.0 / MeleeCombatConfig.NDS_TICK_RATE`
    - `STATE_CHARGE_ATTACK`: `36.0 / MeleeCombatConfig.NDS_TICK_RATE`
  - En `_apply_combat_weapon_and_slash_pose`, usar las duraciones exactas de `_get_attack_duration_sec` para normalizar el progreso `t` de cada ataque.
- **Sustitución de Espada por Executioner PSX**:
  - En `_build_sword_and_shield_meshes`:
    - Cargar `res://assets/models/weapon/Executioner/1C.WEP.gltf`.
    - Instanciarlo en `_sword_pivot`.
    - Ajustar escala a `Vector3(0.0035, 0.0035, 0.0035)` (o calibrada tras prueba de dimensiones) y orientar para que empuñe de forma ergonómica en la mano derecha.
    - Asegurar que la textura pixel art original use `filter_nearest`.
    - En caso de fallback si el archivo no existe, mantener la malla procedural previa.
- **Eliminación del Escudo**:
  - En `_build_sword_and_shield_meshes` y `_attach_equipment_sockets`, ocultar o no crear el escudo (`_shield_mesh.visible = false` o `Round_Shield.visible = false`), dejando la mano izquierda despejada.

---

## 3. Estrategia de Pruebas y Verificación

1. **Pruebas de Combate Existentes**:
   - Revisar `game/tests/unit/test_melee_combat.gd` y actualizar las aserciones de frames de combo a los nuevos valores Zelda/FFCC.
2. **Nueva Suite de Pruebas**:
   - Crear `game/tests/unit/test_combat_cadence_and_psx_weapon.gd`:
     - Verificar duraciones exactas de cada eslabón del combo en `MeleeCombatCore`.
     - Verificar que no se pueda cancelar el ataque 1 antes del frame 16.
     - Verificar que el adaptador visual cargue e instancie el nodo de arma PSX `Executioner`.
     - Verificar que el escudo esté ausente/oculto.
3. **Verificación Headless**:
   - Ejecutar `.\test.cmd` garantizando 0 errores y 100% de tests pasando.
