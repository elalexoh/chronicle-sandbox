# Plan Técnico: Sincronización de Collider de Salto y Recuperación de Aterrizaje

- **Spec Asociada**: `specs/93-jump-collider-and-landing-sync/spec.md`
- **Fecha**: 2026-11-18

## 1. Arquitectura y Diseño de Solución
El problema raíz en [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd) se origina porque `_update_dynamic_jump_collider()` restauraba `_current_collider_tuck` a `0.0` de forma anticipada mientras el personaje aún descendía en el aire (`dist_to_ground <= jump_collider_tuck + 0.14`, es decir, `0.36 m` sobre el suelo). Al extender la cápsula `0.22 m` hacia abajo antes del contacto real, `move_and_slide()` reportaba `is_on_floor() == true` prematuramente, disparando `STATE_LANDING` (`Durazno_Land`) y `trigger_landing_squash()` con el modelo aún suspendido en el aire.

### Solución (Opción A — Desacoplamiento y Restauración al Contacto Real)
1. **Lógica Pura de Sincronización (`JumpColliderSync` / `PlayerLocomotionCore`)**:
   - Extraer el cálculo determinista del estado del collider de salto en un método puro dentro de `PlayerLocomotionCore` (ej. `compute_dynamic_collider_state(...) -> Dictionary`) que reciba: `dynamic_jump_collider`, `jump_collider_tuck`, `capsule_height`, `current_tuck`, `on_floor_state`, `current_y`, `ground_y`, `has_ground`.
   - **Regla en el aire (`not on_floor_state`)**: Si `dynamic_jump_collider` está activo, `target_tuck` se mantiene en `clampf(jump_collider_tuck, 0.0, maxf(0.0, capsule_height - 0.5))` durante **toda** la fase aérea (sin restauración anticipada). `y_compensation = 0.0`.
   - **Regla al aterrizar (`on_floor_state == true`)**: `target_tuck = 0.0`. Si `current_tuck > 0.0`, se calcula la compensación vertical `y_compensation` para que la base de la cápsula restaurada quede exactamente sobre la superficie de apoyo sin hundirse ni rebotar:
     - Si `has_ground` es válido (`ground_y > -9000.0`) y `current_y < ground_y`, se alinea a `ground_y` (`y_compensation = minf(current_tuck, ground_y - current_y)` o snap directo a `ground_y` cuando la diferencia es `<= current_tuck + 0.05`).
     - Si no hay `ground_y` (por ejemplo, en pruebas unitarias sin árbol de escena), `y_compensation = 0.0` si `_force_floor_for_testing` mantiene `y`, o `+current_tuck` cuando hubo contacto físico real en árbol (`is_inside_tree()`).
2. **Validación de Aterrizaje Visual en `GodotPlayerController.step_physics()`**:
   - Mantener `current_on_floor` basado en `is_on_floor()` (que ahora solo se activa cuando la cápsula encogida toca realmente el suelo o bloque).
   - Al detectar transición de aire a suelo (`_was_airborne_prev and current_on_floor`), restaurar el collider con compensación vertical **antes** de evaluar `current_y` para `_visual_core.update_visuals(...)` y disparar `trigger_landing_squash(_prev_vertical_velocity)` y `STATE_LANDING` en el frame exacto del contacto.
   - Exponer en el Inspector bajo `Character Model & Collider` el parámetro `@export var snap_y_on_tuck_restore: bool = true` para permitir ajuste Editor-First.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/locomotion/player_locomotion_core.gd` | Modificar | Añadir método puro `compute_dynamic_collider_step(...)` para calcular `target_tuck` y `y_compensation` de forma determinista y testeable sin `SceneTree`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Reemplazar la restauración anticipada en `_update_dynamic_jump_collider()` por el uso de `compute_dynamic_collider_step(...)`, aplicar compensación vertical al aterrizar y sincronizar `on_floor_visual` / `STATE_LANDING`. |
| `game/tests/unit/test_jump_collider_and_landing_sync.gd` | Crear | Validar RN-01 a RN-04 con `PlayerLocomotionCore` y `GodotPlayerController` (descenso sin disparo prematuro, aterrizaje exacto en suelo y bloques, desactivación de `dynamic_jump_collider`). |
| `docs/contexto_proyecto.md` | Modificar | Registrar la Spec `93-jump-collider-and-landing-sync` en la Matriz Canónica y en el Historial. |

## 3. Contratos, Modelos e Interfaces
En `PlayerLocomotionCore`:
```gdscript
func compute_dynamic_collider_step(
	dynamic_enabled: bool,
	configured_tuck: float,
	capsule_height: float,
	current_tuck: float,
	on_floor_state: bool,
	current_y: float,
	ground_y: float,
	has_ground: bool,
	in_scene_tree: bool
) -> Dictionary
```
Retorna `{ "target_tuck": float, "y_compensation": float }`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - Uso de `GodotPlayerController` con `_force_floor_for_testing` e inyección de entrada simulada (`GodotPlayerInputAdapter.set_simulated_key`) y pruebas puras sobre `PlayerLocomotionCore` sin dependencias de `SceneTree`.
- **Casos de prueba unitarios (`test_jump_collider_and_landing_sync.gd`)**:
  - **RN-01**: En descenso (`velocity.y = -4.0`, `on_floor = false`) a `0.30 m` y `0.10 m` sobre el suelo, `target_tuck` permanece igual a `jump_collider_tuck` (`0.22 m`) y no entra a `STATE_LANDING`.
  - **RN-02 / RN-03**: Al pasar a `on_floor = true` con `current_y = ground_y - 0.22` (contacto real de cápsula encogida en suelo plano `y=0` o bloque `y=1.0`, `2.0`, `3.0`), `target_tuck` vuelve a `0.0` y `y_compensation` alinea exactamente a `ground_y` (`+0.22 m`), disparando `STATE_LANDING` y `landing_squash` en ese instante.
  - **RN-04**: Con `dynamic_jump_collider = false`, `target_tuck = 0.0` y `y_compensation = 0.0` en todo momento.
- **Regresión**: Ejecutar `.\test.cmd` completo y verificar que `test_metric_jump_and_collider_sync.gd` y `test_durazno_transitions_and_landing.gd` siguen pasando en verde.

## 5. Riesgos y Consideraciones Técnicas
- **Aterrizaje en bordes (Ledges)**: Si el jugador toca apenas el borde de un bloque con la cápsula encogida y el raycast central (`detect_ground_y`) apunta al vacío o a un nivel inferior, `has_ground` o `ground_y < current_y` podría diferir. Por ello la compensación vertical usa `minf(restored_tuck, maxf(0.0, ground_y - current_y))` cuando `has_ground` y `ground_y >= current_y`, o `restored_tuck` acotado cuando `is_on_floor()` confirma apoyo físico real.
- **Pruebas headless fuera del árbol**: Cuando `in_scene_tree == false` (`_force_floor_for_testing`), no se altera `position.y` artificialmente para mantener compatibilidad con los tests existentes.
