# Plan Técnico: Colisión AABB Determinista y Apilamiento en Bordes

- **ID**: `196-aabb-throwable-box-stacking`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Archivos Afectados
1. **`game/src/core/interaction/carryable_entity_core.gd`**:
   - Añadir dimensiones AABB (`_half_extent`, `_height`) inicializadas por `_kind` (o configurables) con getters `get_half_extent()` y `get_height()`.
   - Añadir `mark_stacked_preserving_xz(base_entity: CarryableEntityCore, top_y: float)` para apilar conservando `(x, z)`.
   - Actualizar `step_thrown_physics(delta, config, arena_config = null, other_carryables = [], pushable_boxes = [])`:
     - Construir obstáculos AABB unificados (`CarryableEntityCore` estacionarios != `self` y `PushableBoxCore`).
     - Resolver por ejes en cada sub-tick a 60 Hz: primero `XZ` (contra paredes de `arena_config` y caras laterales de obstáculos cuando hay solape vertical estricto), luego `Y` (calculando `support_y` por huella completa en `XZ`).
     - Si el soporte es `CarryableEntityCore` con `stack_level < max_stack_height`, apilar conservando `XZ`. Si alcanzó `max_stack_height`, expulsar lateralmente por el eje de menor penetración para caer al lado.
     - Si el soporte es `PushableBoxCore`, aterrizar en `STATE_GROUNDED` con `_ground_y = obs_top` conservando `XZ`.
2. **`game/src/core/interaction/lift_and_carry_core.gd`**:
   - Pasar `_carryables` y `_pushable_boxes` a `item.step_thrown_physics(delta, _config, arena_config, _carryables, _pushable_boxes)`.
3. **`game/src/adapters/interaction/godot_puzzle_orchestrator.gd`**:
   - Sincronizar `_pushable_boxes` hacia `_lift_carry_core.set_pushable_boxes(...)` antes de `step_interaction`.
   - En `_resolve_thrown_carryable_collisions`: excluir `GroundBody` de todos los `_carryable_views` y `BoxBody` de todos los `_boxes` para las consultas de geometría estática del nivel, y usar 5 rayos (centro + 4 esquinas) para detectar suelo/repisas Cyclops con precisión.
4. **`game/tests/unit/test_lift_and_carry.gd`**:
   - Añadir pruebas unitarias headless para:
     - Apilamiento en el borde conservando `XZ` sin centrar.
     - Colisión lateral en vuelo contra otra `CarryableEntityCore` sin atravesarse.
     - Colisión y apilamiento en borde contra `PushableBoxCore` conservando `XZ`.
     - Rechazo de 4.º nivel sin atravesamiento (expulsión lateral).

## 2. Estrategia de Verificación
- Ejecutar `.\test.cmd` tras la implementación y verificar que toda la suite unitaria e integración pase en verde.
