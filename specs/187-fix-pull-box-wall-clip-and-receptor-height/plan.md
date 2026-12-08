# Plan Técnico: Bloqueo de Paredes al Jalar Cajas y Límite Vertical de Receptor (`187-fix-pull-box-wall-clip-and-receptor-height`)

## 1. Archivos Afectados
- **Core Puro (`game/src/core/`):**
  - `game/src/core/interaction/pushable_box_core.gd`: añadir parámetro opcional `player_world_blocker_fn: Callable = Callable()` a `move_along_axis(...)` y `_player_blocked_behind(...)`.
  - `game/src/core/interaction/push_box_interaction_core.gd`: añadir parámetro opcional `player_world_blocker_fn: Callable = Callable()` a `step(...)` y reenviarlo en `STATE_PULLING`.
  - `game/src/core/interaction/elemental_receptor_core.gd`: añadir propiedad `max_vertical_dist: float = 1.25` (y parámetro opcional en `_init`), reemplazando el literal `2.8` en `try_activate_by_spell(...)`.
- **Adaptadores (`game/src/adapters/`):**
  - `game/src/adapters/interaction/godot_pushable_box.gd`: añadir `is_player_position_blocked(candidate_player_pos: Vector3, player_radius: float = 0.35) -> bool` usando `PhysicsShapeQueryParameters3D` con `CapsuleShape3D` / `CylinderShape3D` sobre `collision_mask = 1` excluyendo caja y jugador.
  - `game/src/adapters/interaction/godot_push_box_orchestrator.gd`: construir `player_world_blocker_fn` y pasarlo a `_interaction_core.step(...)`.
  - `game/src/adapters/interaction/godot_elemental_receptor.gd`: exponer `@export_range(0.4, 4.0, 0.05) var max_vertical_dist: float = 1.25` y sincronizarlo con `ElementalReceptorCore`.
- **Pruebas (`game/tests/unit/`):**
  - `game/tests/unit/test_push_pull_boxes.gd`: agregar test unitario de pull bloqueado por `player_world_blocker_fn` (sin movimiento, `blocked == true`, mantiene agarre).
  - `game/tests/unit/test_elemental_puzzles_and_graph.gd`: agregar test unitario de rechazo desde el suelo (`y = 0.15`) y activación desde repisa (`y = 2.0`) para receptor en `y = 2.6`.

## 2. Estrategia de Verificación
- Ejecutar `.\test.cmd` tras implementar los cambios y verificar que todos los tests pasen sin errores.
