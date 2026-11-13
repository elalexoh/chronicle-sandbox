# Plan Técnico: Mecánica `[X]` Lift & Carry, Apilamiento en Torre e Interruptores de Puzzle (`07-lift-and-carry-mechanics`)

- **Spec Asociada**: `specs/07-lift-and-carry-mechanics/spec.md`
- **Fecha**: 2026-11-07

### 1.3 Zonificación Visual en 4 Cuartos de Actividad (`RN-06`)
- **`ArenaLayoutConfig`**:
  - Define `get_activity_rooms() -> Array[Dictionary]` con los **4 Cuartos de Prueba** (`room_1_combat`, `room_2_loot`, `room_3_weight_switch`, `room_4_crystal_pedestal`), incluyendo color de suelo, muretes bajos divisores e instrucciones paso a paso en el letrero 3D de cada cuarto.
  - Reubica los spawns de cada actividad dentro de su cuarto respectivo, colocando los **2 Barriles (`barrel_1`, `barrel_2`) inmediatamente al lado de la Baldosa de Peso (`weight_switch`)** en el Cuarto 3, y la **Llave de Cristal (`crystal_key_orb`) inmediatamente al lado del Pedestal (`crystal_pedestal`)** en el Cuarto 4.
- **`LiftAndCarryCore`**:
  - Si el jugador presiona `[X]` mientras mira hacia la **Baldosa de Peso** o el **Pedestal de Cristal** dentro del alcance (`<= stack_reach`), coloca suavemente el objeto cargado en el centro del mecanismo (`STATE_GROUNDED`) en lugar de lanzarlo lejos, facilitando enormemente la prueba de la baldosa y del pedestal.
- **`GodotCombatArenaAdapter`**:
  - Construye visualmente los 4 cuartos con pisos coloreados, muretes bajos perimetrales (con puerta abierta hacia el pasillo central) y carteles 3D explicativos en cada entrada.

## 1. Arquitectura y Diseño de Solución
Siguiendo las skills `action-rpg-combat-and-physics`, `godot-headless-and-gdscript` y `nds-retro-3d-and-shaders`, toda la lógica de levantar, cargar, apilar en torre, lanzar objetos/enemigos en parábola `FX32` y evaluar los puzzles de mazmorra vive en `game/src/core/interaction/` como clases `RefCounted` 100% desacopladas del `SceneTree`.

### 1.1 Módulos de Dominio Puro (`game/src/core/interaction/`)
1. **`LiftCarryConfig` (`RefCounted`)**:
   - Define constantes de tipos (`KIND_BARREL`, `KIND_CRYSTAL_KEY`, `KIND_ENEMY`), estados de entidad (`STATE_GROUNDED`, `STATE_CARRIED`, `STATE_STACKED`, `STATE_THROWN`) y parámetros `FX32` a `60 Hz`:
     - `lift_reach = 1.65` m, `lift_arc_dot_threshold = 0.10`, `stack_reach = 1.55` m, `max_stack_height = 3`, `stack_vertical_step = 0.72` m, `carry_height_offset = 1.75` m.
     - `carry_move_speed_multiplier = 0.80`.
     - `throw_horizontal_fx32 = 420` (`~6.15 m/s`), `throw_vertical_fx32 = 360` (`~5.27 m/s`), `throw_gravity_per_frame_fx32 = 34`, `throw_impact_damage = 20`, `throw_impact_knockback_fx32 = 1843`, `throw_impact_hitstop_frames = 4`, `throw_hit_radius = 0.85` m.
     - `weight_switch_radius = 0.95` m, `crystal_pedestal_radius = 1.05` m.

2. **`CarryableEntityCore` (`RefCounted`)**:
   - Modela cualquier objeto levantable del escenario (Barril, Llave de Cristal) o envuelve un `CombatTargetCore` vivo (`linked_combat_target: CombatTargetCore`):
     - Propiedades: `entity_id: String`, `display_name: String`, `kind: String`, `position: Vector3`, `ground_y: float`, `state: String`, `velocity: Vector3`, `stack_base_id: String`, `stack_level: int` (`1` en suelo, `2` o `3` apilado), `linked_combat_target: CombatTargetCore`.
     - `sync_from_combat_target() -> void` y `sync_to_combat_target() -> void`: Si envuelve a un Esqueleto vivo, sincroniza su posición 3D con el `CombatTargetCore`.

3. **`DungeonPuzzleCore` (`RefCounted`)**:
   - Gestiona el estado puro de los elementos de puzzle del *Test Arena*:
     - **Interruptor de Peso (`switch_position: Vector3`)**: `is_switch_pressed() -> bool` se activa cuando al menos un `CarryableEntityCore` en suelo (`STATE_GROUNDED` / `STATE_STACKED`), un `CombatTargetCore` vivo o el propio jugador está a distancia horizontal `<= weight_switch_radius`.
     - **Pedestal de Llave de Cristal (`pedestal_position: Vector3`)**: `is_pedestal_unlocked() -> bool` se activa cuando una entidad de tipo `KIND_CRYSTAL_KEY` aterriza o se coloca a distancia `<= crystal_pedestal_radius`, encajándola sobre el centro del pedestal (`pedestal_position + Vector3(0.0, 0.75, 0.0)`).
     - **Reja de Mazmorra (`gate_position: Vector3`)**: `is_gate_open() -> bool` es `true` cuando `is_switch_pressed() or is_pedestal_unlocked()`, y `is_gate_fully_unlocked() -> bool` cuando ambos están activos.

4. **`LiftAndCarryCore` (`RefCounted`) y `InteractionFeedbackPort` (`RefCounted`)**:
   - Orquesta la interacción del jugador con `[X]` (`is_button_x_just_pressed()`):
     - Si el jugador no lleva nada (`_carried_entity == null`) y presiona `[X]` fuera de un ataque de espada:
       - Busca la entidad válida más cercana en el cono frontal (`<= lift_reach`). Si hay una torre apilada en ese punto, toma el elemento de mayor `stack_level` de esa pila.
       - Pasa la entidad a `STATE_CARRIED`, la posiciona sobre la cabeza del jugador y emite `on_entity_lifted(entity_id, display_name)`.
     - Si el jugador ya lleva una entidad (`_carried_entity != null`):
       - Actualiza en cada frame la posición de `_carried_entity` sobre `player_pos + Vector3(0.0, carry_height_offset, 0.0)`.
       - Si presiona `[X]`:
         - Busca primero si justo al frente (`<= stack_reach`) hay otra entidad estacionaria con `stack_level < max_stack_height` (`3`). Si existe, apila `_carried_entity` encima (`STATE_STACKED`, `stack_level = target.stack_level + 1`) y emite `on_entity_stacked`.
         - En caso contrario, lanza `_carried_entity` en `STATE_THROWN` con impulso parabólico `FX32` en la dirección `facing_rad` del jugador y emite `on_entity_thrown`.
     - En cada tick (`step_interaction`):
       - Simula el vuelo parabólico a `60 Hz` de todas las entidades en `STATE_THROWN`.
       - Si una entidad en `STATE_THROWN` pasa dentro de `throw_hit_radius` de un `CombatTargetCore` vivo (distinto de sí misma si lo lanzado es un enemigo), le aplica `throw_impact_damage` (`20`), *knockback*, *hitstop*, rebota/aterriza en el suelo y emite el número de daño flotante a través de `CombatFeedbackPort`.
       - Evalúa `DungeonPuzzleCore.evaluate_puzzles(...)` y notifica cambios de estado en la Reja/Interruptor/Pedestal.

### 1.2 Integración con Controles, Locomoción, Modelos CC0 KayKit y Escena
1. **`GodotPlayerInputAdapter`**:
   - `[X]` responde a `I`, `C`, `Clic Derecho` (`MOUSE_BUTTON_RIGHT`) y `JOY_BUTTON_Y` (Botón Norte).
2. **`GodotPlayerController` y `CharacterVisualCore`**:
   - Mientras `LiftAndCarryCore.is_carrying()` sea `true`:
     - El multiplicador de velocidad de locomoción se multiplica por `0.80` (`carry_move_speed_multiplier`).
     - Se bloquea el inicio de ataques de espada `[A]` en `MeleeCombatCore` (`RN-02`).
     - Se añaden las poses/clips de `PickUp` / `Throw` en `GodotCharacterVisualAdapter`.
3. **`ArenaLayoutConfig`, `GodotCombatArenaAdapter` y `tools/fetch_cc0_models.ps1`**:
   - Descarga e importa `barrel_small.gltf.glb` (`kaykit_barrel_small.glb`) desde **KayKit Dungeon Remastered**.
   - Se pueblan en el *Test Arena*:
     - `2` Barriles levantables/apilables (`barrel_1`, `barrel_2`) usando `kaykit_barrel_small.glb`.
     - `1` Llave/Orbe de Cristal levantable (`crystal_key_orb`) usando `kaykit_key.glb` con halo cian.
     - `1` Interruptor de Peso en el suelo (`weight_switch_1`).
     - `1` Pedestal de Cristal (`crystal_pedestal_1`).
     - `1` Reja/Puerta de Mazmorra (`dungeon_gate_north`) que baja suavemente al abrirse.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/interaction/lift_carry_config.gd` | Crear | Parámetros `FX32` de alcance, velocidad al cargar (`80%`), torre de `3` niveles, lanzamiento y radios de puzzle. |
| `game/src/core/interaction/interaction_feedback_port.gd` | Crear | Puerto abstracto para eventos de levantar, apilar, lanzar y activar puzzles. |
| `game/src/core/interaction/carryable_entity_core.gd` | Crear | Entidad pura levantable (Barril, Llave de Cristal o Enemigo vivo enlazado). |
| `game/src/core/interaction/dungeon_puzzle_core.gd` | Crear | Evaluador puro del Interruptor de Peso, Pedestal de Cristal y Reja de Mazmorra. |
| `game/src/core/interaction/lift_and_carry_core.gd` | Crear | Máquina de estados de `[X]` *Lift & Carry*, apilamiento en torre, vuelo parabólico e impacto contra enemigos. |
| `game/src/core/arena/arena_layout_config.gd` | Modificar | Añadir coordenadas de spawns de barriles, llave de cristal, interruptor de peso, pedestal y reja. |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Añadir soporte de tecla `C` y `Clic Derecho` además de `I` y `JOY_BUTTON_Y` para `[X]`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Integrar `LiftAndCarryCore` con velocidad al `80%` al cargar y bloqueo de ataque `[A]`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Renderizar los Barriles KayKit, Llave de Cristal, Interruptor de Peso, Pedestal y Reja en el *Test Arena*. |
| `game/src/scenes/main.gd` | Modificar | Conectar `LiftAndCarryCore` y `DungeonPuzzleCore` en el loop de `60 Hz` y mostrar estado de carga/puzzle en el HUD. |
| `tools/fetch_cc0_models.ps1` | Modificar | Incluir `kaykit_barrel_small.glb` del pack KayKit Dungeon Remastered. |
| `game/tests/fakes/fake_interaction_feedback.gd` | Crear | Doble de prueba (`FakeInteractionFeedback`) para tests unitarios headless. |
| `game/tests/unit/test_lift_and_carry.gd` | Crear | Suite de pruebas unitarias para `RN-01` a `RN-05` y casos borde. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar arquitectura y marcar `07-lift-and-carry-mechanics` como Completado al cerrar. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeInteractionFeedback`: Registra eventos `on_entity_lifted`, `on_entity_stacked`, `on_entity_thrown` y `on_puzzle_state_changed`.
- **Casos de prueba unitarios (`game/tests/unit/test_lift_and_carry.gd`)**:
  1. `test_lift_barrel_with_button_x_reduces_move_speed_to_80_percent_and_blocks_sword_attack` (`RN-01`, `RN-02`).
  2. `test_throw_barrel_parabola_hits_skeleton_for_impact_damage_and_lands_on_ground` (`RN-03`).
  3. `test_stack_barrels_up_to_three_levels_and_reject_fourth_level_with_throw` (`RN-03`, Caso borde).
  4. `test_lift_live_skeleton_enemy_and_throw_it_across_arena` (`RN-01`, `RN-03`).
  5. `test_weight_switch_and_crystal_key_pedestal_open_dungeon_gate` (`RN-04`).
  6. `test_combat_arena_adapter_renders_carryables_and_puzzle_nodes_safely_in_headless` (`RN-05`).
- **Verificación CLI**: Ejecución de `.\test.cmd` con `0` fallos y `0` fugas de memoria.
