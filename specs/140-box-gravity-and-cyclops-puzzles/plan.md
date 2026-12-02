# Plan Técnico: Gravedad en Cajas Empujables y Zona de Puzzles Cyclops en PoC Sandbox

- **Spec Asociada**: `specs/140-box-gravity-and-cyclops-puzzles/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
1. **Core (`PushableBoxCore` + `PushBoxInteractionCore`)**:
   - Añadir `_vertical_velocity: float`, `_is_falling: bool`, `gravity_mps2: float = 20.0`, `max_fall_speed_mps: float = 16.0` y `step_gravity(delta: float, support_ground_y: float) -> Dictionary` en `PushableBoxCore`.
   - En `PushBoxInteractionCore.step(...)`, si `_active_box.is_falling()`, llamar a `release()` para soltar al jugador al instante.
   - En `move_along_axis(...)`, usar `_position.y` actual (no forzar `_ground_y` fijo del spawn) para permitir que la caja se mueva en cualquier altura (`y = 2.0` o `y = 0.0`).
2. **Adaptadores (`GodotPushableBox` + `GodotPushBoxOrchestrator`)**:
   - `GodotPushableBox` añade `query_support_ground_y() -> float` usando `PhysicsDirectSpaceState3D.intersect_ray` desde `(pos.x, pos.y + 0.25, pos.z)` hacia abajo, excluyendo su propio `BoxBody` (`RID`) y al jugador.
   - `GodotPushableBox` añade `@export var use_cyclops_visual: bool = false` que construye un `CyclopsBlock` de tamaño `(-half_extent, 0, -half_extent)` a `(half_extent, box_height, half_extent)` con material retro/color configurable.
   - `GodotPushBoxOrchestrator` llama a `core.step_gravity(delta, view.query_support_ground_y())` en cada tick físico; si `landed_now` es verdadero, dispara partículas de polvo y micro-squash en `GodotPushableBox`.
3. **Zona de Puzzles Cyclops en `poc_sandbox.gd`**:
   - Añadir bloques `CyclopsBlock` en `Zone2_Puzzles` para la plataforma elevada de `2.0m` + escalones de subida (`0.5m`, `1.0m`, `1.5m`).
   - Registrar la segunda caja `poc_push_box_high` encima de la plataforma (`y = 2.0`) y activar `use_cyclops_visual = true` en las cajas de `poc_sandbox`.
   - Construir las vistas de baldosa de peso, pedestal y reja de `Zone2_Puzzles` usando `CyclopsBlock` proporcionales.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/interaction/pushable_box_core.gd` | Modificar | Añadir `step_gravity`, `is_falling()`, mantener `y` actual al mover en altura y reset completo. |
| `game/src/core/interaction/push_box_interaction_core.gd` | Modificar | Liberar agarre (`release()`) si la caja activa entra en caída (`is_falling()`). |
| `game/src/adapters/interaction/godot_pushable_box.gd` | Modificar | Añadir `query_support_ground_y()`, feedback de aterrizaje y soporte `use_cyclops_visual` (`CyclopsBlock`). |
| `game/src/adapters/interaction/godot_push_box_orchestrator.gd` | Modificar | Ejecutar `step_gravity()` por tick y liberar al jugador si la caja empieza a caer. |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Permitir estilo Cyclops en vistas de puzzle (baldosa de peso, pedestal, reja) y `use_cyclops_visual` en cajas. |
| `game/levels/poc_sandbox/poc_sandbox.gd` | Modificar | Construir plataforma `2.0m` + escalones Cyclops, segunda caja arriba y activar visuales Cyclops en zona de puzzles. |
| `game/tests/unit/test_push_pull_boxes.gd` | Modificar | Añadir pruebas de gravedad 60 Hz desde `y = 2.0` hasta `y = 0.0`, liberación al caer y reset a plataforma elevada. |
| `docs/contexto_proyecto.md` | Modificar | Documentar Spec 140. |

## 3. Estrategia de Pruebas
- Pruebas unitarias en `test_push_pull_boxes.gd` validando caída desde `y = 2.0` hasta `y = 0.0`, liberación automática del jugador y `reset_to_spawn()` a `y = 2.0`.
- Validación en `poc_sandbox` con `.\test.cmd` completo en verde.
