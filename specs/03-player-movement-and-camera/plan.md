# Plan Técnico: Movimiento 3D y Cámara con Setup 1:1 de FFCC: Ring of Fates (NDS)

- **Spec Asociada**: `specs/03-player-movement-and-camera/spec.md`
- **Fecha**: 2026-10-25

## 1. Arquitectura y Diseño de Solución
1. **Contrato de Entrada NDS (`game/src/core/ports/player_input_port.gd`)**:
   - Modela el hardware de Nintendo DS usado por *Ring of Fates*:
     - `get_dpad_vector() -> Vector2`
     - `is_button_b_just_pressed() -> bool` (Saltar)
     - `is_button_a_just_pressed() -> bool` (Atacar / Interactuar)
     - `is_button_x_just_pressed() -> bool` (Levantar / Lanzar)
     - `is_button_y_held() -> bool` (Mantener *Target Ring*)
     - `is_button_l_held() -> bool` (Lock-On / Pile)
     - `is_button_r_held() -> bool` (Habilidad de Tribu)
2. **Matemática `FX32` y Configuración (`game/src/core/locomotion/player_locomotion_config.gd`)**:
   - Define `FX32_ONE: int = 4096` (`0x1000`) y `NDS_TICK_RATE: float = 60.0`.
   - Métodos estáticos/puros:
     - `fx32_to_float(fx32_value: int) -> float`
     - `fx32_per_frame_to_mps(fx32_step: int) -> float` (convierte desplazamiento por frame de 60 Hz en la NDS a metros por segundo en Godot).
     - `quantize_to_8_directions(raw_input: Vector2, deadzone: float) -> Vector2`: Cuantiza cualquier vector 2D al múltiplo más cercano de `45°` (`PI / 4`), devolviendo un vector unitario en una de las 8 direcciones de la cruceta NDS o `Vector2.ZERO`.
3. **Núcleo de Locomoción (`game/src/core/locomotion/player_locomotion_core.gd`)**:
   - Aplica la cuantización de 8 direcciones sobre `get_dpad_vector()`.
   - Si `is_button_y_held()` está activo estando en el suelo, anula el desplazamiento horizontal (`velocity.x = 0`, `velocity.z = 0`), pero permite que el personaje rote hacia la dirección apuntada.
   - Si `is_button_b_just_pressed()` y `is_on_floor`, aplica `jump_velocity`.
4. **Núcleo de Cámara (`game/src/core/camera/follow_camera_core.gd`)**:
   - Offset estilo *Ring of Fates* (`Vector3(0.0, 9.0, 8.0)`), `look_offset = Vector3(0.0, 0.8, 0.0)`, `fov = 40.0`.
   - Interpolación suave e independiente del framerate basada en el tick de 60 Hz.
5. **Adaptadores Godot 4 (`game/src/adapters/`)**:
   - `GodotPlayerInputAdapter`: Mapea Teclado y Gamepad al esquema NDS:
     - **D-Pad**: `WASD` / Flechas / Stick Izquierdo / D-Pad de mando.
     - **Botón `B` (Salto)**: `Espacio` / `J` / `JOY_BUTTON_A` (Botón Sur).
     - **Botón `A` (Ataque)**: `K` / `Enter` / `JOY_BUTTON_B` (Botón Este).
     - **Botón `X` (Lift)**: `I` / `JOY_BUTTON_Y` (Botón Norte).
     - **Botón `Y` (Target Ring)**: `U` / `Shift` / `JOY_BUTTON_X` (Botón Oeste).
     - **Botones `L` / `R`**: `Q` / `E` / `JOY_BUTTON_LEFT_SHOULDER` / `JOY_BUTTON_RIGHT_SHOULDER`.
   - `GodotPlayerController` (`CharacterBody3D`): Reemplaza el placeholder de spawn con un cuerpo físico jugable con cápsula y visor frontal de dirección, conectado en `main.gd` con `FollowCameraCore` y telemetría en vivo en el HUD.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/player_input_port.gd` | Crear | Contrato de entrada con cruceta y botones `A/B/X/Y/L/R` de Nintendo DS. |
| `game/src/core/locomotion/player_locomotion_config.gd` | Crear | Configuración física con conversores `FX32` (NitroSDK) y cuantizador de 8 direcciones. |
| `game/src/core/locomotion/player_locomotion_core.gd` | Crear | Lógica pura de movimiento en 8 direcciones, postura `Y`, salto con `B` y gravedad. |
| `game/src/core/camera/follow_camera_core.gd` | Crear | Cámara en ángulo fijo estilo *Ring of Fates* con seguimiento suave. |
| `game/src/adapters/godot_player_input_adapter.gd` | Crear | Adaptador de Teclado y Gamepad al layout NDS. |
| `game/src/adapters/godot_player_controller.gd` | Crear | Nodo `CharacterBody3D` con colisión `CapsuleShape3D`, malla y visor frontal. |
| `game/src/adapters/godot_arena_builder_adapter.gd` | Modificar | Instanciar `GodotPlayerController` en el punto de spawn y exponerlo a la escena. |
| `game/src/scenes/main.gd` | Modificar | Conectar `FollowCameraCore` al jugador y mostrar estado de controles/posición en el HUD. |
| `game/tests/fakes/fake_player_input.gd` | Crear | Doble de prueba (`FakePlayerInput`) que simula el D-Pad y los botones `A/B/X/Y/L/R`. |
| `game/tests/unit/test_player_locomotion.gd` | Crear | Pruebas unitarias de cuantización 8-direcciones, conversión `FX32`, postura `Y` y salto `B`. |
| `game/tests/unit/test_follow_camera.gd` | Crear | Pruebas unitarias de posicionamiento, seguimiento suave y ángulo constante de cámara. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakePlayerInput` (`game/tests/fakes/fake_player_input.gd`).
- **Casos de prueba unitarios**:
  - `test_player_locomotion.gd`:
    1. `test_fx32_conversion_matches_nitrosdk_fixed_point` (`0x1000 == 1.0`).
    2. `test_dpad_quantizes_any_input_to_8_discrete_directions`.
    3. `test_holding_button_y_locks_horizontal_movement_on_ground`.
    4. `test_button_b_jumps_from_floor_and_blocks_air_jump`.
    5. `test_facing_angle_snaps_to_45_degree_multiples_and_persists`.
  - `test_follow_camera.gd`:
    1. `test_snap_to_target_positions_camera_with_rof_offset`.
    2. `test_step_camera_smoothly_follows_player_across_axes`.
    3. `test_look_target_preserves_fixed_pitch_and_yaw`.
