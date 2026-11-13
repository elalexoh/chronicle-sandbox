# Plan Técnico: Mazmorra Tutorial por Stages con Retos, Puertas y Cámara Auténtica NDS (`10-tutorial-stages-and-camera`)

- **Spec Asociada**: `specs/10-tutorial-stages-and-camera/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
1. **Calibración de `FollowCameraCore` (`game/src/core/camera/follow_camera_core.gd`)**:
   - Ajustamos los valores por defecto al encuadre teleobjetivo isométrico de *Ring of Fates*:
     - `offset = Vector3(0.0, 7.6, 6.4)`
     - `look_offset = Vector3(0.0, 0.75, 0.0)`
     - `fov = 34.0`
     - `smooth_speed = 11.0`
2. **Núcleo de Progresión por Salas (`TutorialStageDirectorCore` en `game/src/core/arena/tutorial_stage_director_core.gd`)**:
   - Clase `RefCounted` pura que administra las **5 Salas del Tutorial (`stage_index` de `0` a `4`)**:
     - `STAGE_1_MOVEMENT = 0`: Se completa cuando el jugador realiza al menos un salto (o sube a un escalón `y >= 0.35`) y llega a la zona norte de la sala (`z <= -1.2`).
     - `STAGE_2_COMBAT = 1`: Se completa cuando los 2 Orcos de la sala (`goblin_left` y `goblin_right`) han sido derrotados al menos una vez.
     - `STAGE_3_LOOT = 2`: Se completa cuando el Cofre (`treasure_chest_center`) ha sido abierto y el jugador ha recogido al menos `1` ítem/moneda.
     - `STAGE_4_PUZZLES = 3`: Se completa cuando tanto `is_switch_pressed()` (Baldosa de Peso) como `is_pedestal_unlocked()` (Pedestal de Llave de Cristal) están activos en `DungeonPuzzleCore`.
     - `STAGE_5_MAGIC = 4`: Se completa cuando el Altar Elemental Central ha sido activado con cualquier hechizo (`get_altar_active_element() != "NONE"`).
   - Evalúa también los portales de transición Norte (`z <= -4.4`, `abs(x) <= 1.8` cuando la puerta está abierta) y Sur (`z >= 4.7`, `abs(x) <= 1.8` cuando `stage_index > 0`), devolviendo un diccionario de transición `{"changed": true, "new_stage": idx, "spawn_pos": Vector3(...)}` para que la escena reconstruya limpiamente los objetos del nuevo Stage y posicione al jugador y la cámara al instante.
3. **Geometría de Habitación Única sin Obstrucción Sur (`ArenaLayoutConfig` y `GodotCombatArenaAdapter`)**:
   - Actualizamos `ArenaLayoutConfig` y `GodotCombatArenaAdapter` para que construyan la habitación activa centrada en `(0, 0, 0)` con muros `PSX_Dungeon` al Norte (con vano central para la Reja Norte en `(0, 0, -5.0)`), Oeste y Este, dejando el borde Sur despejado para la cámara.
   - `GodotCombatArenaAdapter.load_tutorial_stage(stage_index, layout_config)` instancia únicamente los enemigos, cofres, barriles, baldosas o altar que corresponden al Stage activo, manteniendo la escena limpia, enfocada y fácil de entender.
   - El HUD superior de *Ring of Fates* muestra en la segunda línea el **Reto Actual del Stage** (`[Stage 1/5: Movimiento y Salto — Reto: Salta los escalones hacia la Puerta Norte]`) y se pinta de verde cuando la puerta Norte se desbloquea.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/camera/follow_camera_core.gd` | Modificar | Ajustar `offset = (0, 7.6, 6.4)` y `fov = 34.0` al encuadre de *Ring of Fates*. |
| `game/src/core/arena/tutorial_stage_director_core.gd` | Crear | Máquina de estados de los 5 Stages del Tutorial, evaluación de retos y transiciones Norte/Sur. |
| `game/src/core/arena/arena_layout_config.gd` | Modificar | Soportar colisión de la Reja Norte cerrada y devolver spawns filtrados por `stage_index`. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Añadir `load_tutorial_stage(stage_index)` y sincronizar la apertura visual de la Reja Norte de cada Stage. |
| `game/src/scenes/main.gd` | Modificar | Integrar `TutorialStageDirectorCore`, mostrar el objetivo del Stage en el HUD y ejecutar transiciones entre salas. |
| `game/tests/unit/test_follow_camera.gd` | Modificar | Actualizar aserción del nuevo offset `(0, 7.6, 6.4)`. |
| `game/tests/unit/test_tutorial_stages.gd` | Crear | Pruebas unitarias de los 5 Stages, sus retos de desbloqueo y las transiciones Norte/Sur. |

## 3. Estrategia de Pruebas y Mocks
- **Pruebas unitarias (`test_tutorial_stages.gd`)**:
  1. `test_stage_1_movement_locks_north_gate_until_player_jumps_and_reaches_beacon`
  2. `test_crossing_unlocked_north_door_transitions_to_stage_2_and_south_door_returns`
  3. `test_stage_2_combat_and_stage_3_loot_unlock_only_after_completing_their_challenges`
  4. `test_stage_4_puzzles_and_stage_5_magic_complete_full_tutorial_progression`
