# Plan Técnico: Rediseño de Mecánica y Game Feel de Cajas Empujables (Push & Pull)

- **Spec Asociada**: `specs/139-push-pull-box-game-feel/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución

Seguimos la arquitectura **Clean Core (`RefCounted`) + Adaptadores Godot 4 + Scene-Agnostic Gameplay**:

1. **Núcleo Puro (`game/src/core/interaction/`)**:
   - **`PushableBoxCore` (refactorizado)**:
     - Mantiene estado de cada caja (`_box_id`, `_spawn_position`, `_position`, `_half_extent`, `_push_speed_fx32`, `_is_moving`, `_blocked_this_tick`, `_snapped_switch_id`).
     - Reemplaza `quantize_direction_8way` por **cuantización cardinal estricta (`quantize_direction_4way`)** basada en la cara de contacto dominante (`±X` o `±Z`).
     - Añade detección de cara de contacto (`detect_contact_face(player_pos)`), verificación de alineación lateral y soporte tanto para **empuje** (`move_box_in_axis`) como para **jale / pull** (validando también el espacio libre detrás del jugador mediante `can_player_step_back`).
     - Añade **snap magnético suave** (`apply_switch_snap_step(switch_positions, snap_radius, delta)`) hacia `WeightSwitchMarker` cuando la caja entra en el radio de captura y deja de ser empujada o se acerca al centro.
   - **`PushBoxInteractionCore` (nuevo, `RefCounted`)**:
     - Máquina de estados pura para el jugador respecto a las cajas:
       - `IDLE`: sin contacto activo.
       - `ENGAGING`: el jugador camina contra una cara válida sin `[X]`; acumula `engage_timer_sec` hasta `push_engage_delay_sec` (`~0.18s`). Si se aleja o cambia de cara, vuelve a `IDLE`.
       - `PUSHING`: empuje activo por contacto o con `[X]` sostenido.
       - `PULLING`: agarre con `[X]` sostenido retrocediendo en el eje opuesto de la cara.
     - Calcula y devuelve un `PushStepResult` (diccionario/struct tipado) con:
       - `state` (`IDLE`, `ENGAGING`, `PUSHING`, `PULLING`)
       - `box_moved: bool`
       - `blocked: bool` (dispara micro-feedback de tope)
       - `player_target_velocity: Vector3` / `player_locked_pos: Vector3` (acople **1:1** con el movimiento de la caja + asistencia suave de centrado lateral al eje de la cara)
       - `facing_dir: Vector3` (el personaje mira hacia la caja tanto al empujar como al jalar).
   - **`CharacterVisualConfig` & `CharacterVisualCore`**:
     - Nuevas constantes `STATE_PUSH` (`"PUSH"`) y `STATE_PULL` (`"PULL"`).
     - Transición desde `GodotPlayerController` cuando `PushBoxInteractionCore` está en `PUSHING` o `PULLING`.

2. **Capa de Adaptadores Scene-Agnostic (`game/src/adapters/`)**:
   - **`GodotPushableBox` (`@tool`, `Node3D`)**:
     - Expone `@export_group("Pushable Box")` y `@export_group("Game Feel & VFX")` en el Inspector (`push_engage_delay_sec`, `push_speed_fx32`, `switch_snap_radius`, `dust_particles_enabled`, `wall_bump_shake_amp`).
     - Añade `GPUParticles3D` / `CPUParticles3D` retro (cuadros pixel/low-poly de polvo) en la base que se emiten únicamente cuando `is_moving` es verdadero.
     - Añade micro-tilt/shake visual de tope cuando `blocked` pasa a `true` (sin alterar la posición lógica del Core) y feedback visual/sonoro al encajar en `WeightSwitchMarker`.
     - Desactiva o evita colisión redundante contra el jugador durante `PUSHING`/`PULLING` o sincroniza el desplazamiento 1:1 antes de `move_and_slide()` para eliminar rebotes.
   - **`GodotPushBoxOrchestrator` (nuevo adaptador universal `Node`, integrado en `GodotLevelGameplayBootstrap`)**:
     - Descubre automáticamente los nodos `GodotPushableBox` y marcadores `WeightSwitchMarker` (o grupo `"pushable_boxes"` / `"weight_switches"`) en la escena activa, **desacoplándose de `GodotCombatArenaAdapter`**.
     - Ejecuta `PushBoxInteractionCore.step(...)` en cada tick de física para el líder activo y resetea el estado limpiamente al cambiar de líder en `PartyRosterCore`.
     - Expone `reset_all_boxes()` para botones/interruptores de reinicio de sala.
   - **`GodotCombatArenaAdapter`**:
     - Mantiene compatibilidad delegando o registrando cajas en el grupo universal para no romper tests existentes de arenas previas.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/interaction/pushable_box_core.gd` | Modificar | Cuantización 4 direcciones, detección de cara, empuje/jale, colisión trasera del jugador, snap magnético a switch y `reset_to_spawn()`. |
| `game/src/core/interaction/push_box_interaction_core.gd` | Crear | Máquina de estados `IDLE/ENGAGING/PUSHING/PULLING`, umbral `0.18s`, agarre `[X]`, acople 1:1 y centrado lateral suave. |
| `game/src/core/character_visual_config.gd` | Modificar | Constantes `STATE_PUSH` y `STATE_PULL`. |
| `game/src/core/character_visual_core.gd` | Modificar | Soporte de estados `STATE_PUSH` y `STATE_PULL` en evaluación visual. |
| `game/src/adapters/interaction/godot_pushable_box.gd` | Modificar | Exports Editor-First (`@tool`), partículas de polvo en base, micro-feedback de tope contra muro y feedback de snap en switch. |
| `game/src/adapters/interaction/godot_push_box_orchestrator.gd` | Crear | Orquestador agnóstico a la escena para cajas empujables, detección de `WeightSwitchMarker` y reset de sala. |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Instanciar y conectar `GodotPushBoxOrchestrator` de forma universal y limpiar agarre al cambiar de líder. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Integrar `PushBoxInteractionCore` / override de velocidad 1:1 y pose `PUSH`/`PULL` en `step_physics`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Reproducir postura/animación procedural o clip para `STATE_PUSH` y `STATE_PULL`. |
| `game/tests/unit/test_push_pull_boxes.gd` | Crear | Suite de pruebas unitarias headless (umbral 0.18s, 4 ejes, `[X]` pull, bloqueo trasero, snap switch, reset y acople 1:1). |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica con los nuevos módulos y tests. |

## 3. Contratos, Modelos e Interfaces

### `PushableBoxCore` (métodos clave)
- `static func quantize_direction_4way(dir_xz: Vector2) -> Vector2`
- `func detect_contact_face(player_pos: Vector3, max_dist: float = 0.95) -> Vector3` (retorna normal cardinal desde la caja hacia el jugador o `Vector3.ZERO`)
- `func move_along_axis(axis_dir: Vector3, delta: float, arena_config: ArenaLayoutConfig, other_boxes: Array[PushableBoxCore], player_pos: Vector3 = Vector3.ZERO, check_player_back: bool = false, player_radius: float = 0.35) -> Dictionary` (`{ "moved": bool, "blocked": bool, "displacement": Vector3 }`)
- `func step_switch_snap(switch_positions: Array[Vector3], snap_radius: float, delta: float) -> bool`

### `PushBoxInteractionCore` (métodos clave)
- `func step(player_pos: Vector3, move_dir_xz: Vector2, grab_pressed: bool, is_grounded: bool, is_busy: bool, boxes: Array[PushableBoxCore], delta: float, arena_config: ArenaLayoutConfig = null) -> Dictionary`
  - Retorna: `{ "state": String, "active_box": PushableBoxCore, "displacement": Vector3, "blocked": bool, "facing_dir": Vector3, "aligned_player_pos": Vector3 }`
- `func release() -> void`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes / Dobles de Prueba**: Se reutilizan `ArenaLayoutConfig` en memoria (muros sintéticos) y `FakePlayerInput` / vectores de entrada simulados en `GutTestLite` sin `SceneTree`.
- **Casos de prueba unitarios (`test_push_pull_boxes.gd`)**:
  1. Roce `< 0.18s` no mueve la caja; contacto sostenido `>= 0.18s` activa `PUSHING` y mueve la caja en 4 direcciones cardinales (nunca diagonal).
  2. Mantener `[X]` entra inmediatamente en `GRAB` y permite **jalar (*pull*)** en sentido opuesto manteniendo distancia constante 1:1.
  3. Bloqueo contra muro frontal al empujar (`blocked == true`, posición detenida) y bloqueo contra muro trasero al jalar (`check_player_back == true`).
  4. Colisión caja-contra-caja sin solapamiento.
  5. *Snap* magnético suave hacia `WeightSwitchMarker` dentro de `switch_snap_radius` y activación en `DungeonPuzzleCore`.
  6. `reset_to_spawn()` devuelve todas las cajas a su origen y limpia estado.
  7. `test_bestiary_and_push_boxes.gd` existente sigue pasando sin regresiones.
- **Verificación**: Ejecutar `.\test.cmd` tras cada bloque de implementación.

## 5. Riesgos y Consideraciones Técnicas
- **Colisión física `StaticBody3D` vs desplazamiento Core**: Si `GodotPushableBox` mantiene su `BoxBody` (`StaticBody3D`) activo mientras `GodotPlayerController` ejecuta `move_and_slide()`, el cuerpo del jugador puede chocar antes de sincronizar. **Mitigación**: Durante `PUSHING` o `PULLING`, desacoplar la velocidad del jugador en `GodotPlayerController` usando el `displacement` exacto de `PushBoxInteractionCore` y sincronizar la posición de `GodotPushableBox` en el mismo tick físico.
- **Prioridad de `[X]`**: Evitar conflicto con `LiftAndCarryCore` cuando hay un barril cerca y una caja cerca; se resuelve por distancia más cercana o prioridad de interacción activa.
