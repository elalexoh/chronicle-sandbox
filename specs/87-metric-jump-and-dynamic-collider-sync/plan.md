# Plan de Implementación: Estandarización Métrica de Salto y Colisión Dinámica In-Place

- **ID**: `87-metric-jump-and-dynamic-collider-sync`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/87-metric-jump-and-dynamic-collider-sync/spec.md)
- **Fecha**: 2026-11-16

## 1. Diseño Técnico

### 1.1 `PlayerLocomotionConfig` (`game/src/core/locomotion/player_locomotion_config.gd`)
- Añadir propiedades métricas estándar:
  - `var use_metric_jump: bool = true`
  - `var target_jump_height: float = 1.20` (1 unidad Cyclops + 0.20m de margen)
  - `var jump_time_to_apex: float = 0.30`
- Añadir método `recalculate_jump_kinematics() -> void`:
  - Si `use_metric_jump`:
    - `var safe_t: float = maxf(0.05, jump_time_to_apex)`
    - `var safe_h: float = maxf(0.10, target_jump_height)`
    - `gravity = (2.0 * safe_h) / (safe_t * safe_t)`
    - `jump_velocity = (2.0 * safe_h) / safe_t`
- Invocar `recalculate_jump_kinematics()` en `_init()`.

### 1.2 `GodotCharacterVisualAdapter` (`game/src/adapters/godot_character_visual_adapter.gd`)
- En `_trim_animation(orig_anim: Animation, start_t: float, end_t: float, loop_mode: Animation.LoopMode, lock_hips_in_place: bool = true) -> Animation`:
  - Detectar si la pista es `Animation.TYPE_POSITION_3D` y su `track_path` contiene `"hips"` (case-insensitive).
  - Si `lock_hips_in_place` es `true`, capturar la posición inicial `base_pos: Vector3` del primer keyframe dentro del rango `[start_t, end_t]` (o interpolado en `start_t`) y fijar `val = base_pos` en todos los keyframes del recorte para erradicar el Root Motion vertical duplicado.

### 1.3 `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`)
- En `@export_group("Character Model & Collider")`:
  - Añadir `@export var dynamic_jump_collider: bool = true`
  - Añadir `@export_range(0.0, 0.50, 0.02) var jump_collider_tuck: float = 0.22`
- En `@export_group("Jump & Locomotion Tuning")`:
  - Añadir `@export var use_metric_jump: bool = true`
  - Añadir `@export_range(0.3, 4.0, 0.05) var target_jump_height: float = 1.20`
  - Añadir `@export_range(0.10, 1.0, 0.02) var jump_time_to_apex: float = 0.30`
  - Al cambiar `target_jump_height` o `jump_time_to_apex` con `use_metric_jump == true`, recalcular `jump_velocity` y `gravity` automáticamente y sincronizar con `_locomotion_config`.
- En `step_physics(delta)`:
  - Actualizar dinámicamente la cápsula mediante `_update_dynamic_jump_collider(on_floor_visual, delta)`:
    - Cuando el jugador está en el aire (`not on_floor_visual`), interpolar `_current_collider_tuck` hacia `jump_collider_tuck` y ajustar el `CapsuleShape3D`:
      - `effective_height = maxf(0.4, capsule_height - _current_collider_tuck)`
      - `collision.position.y = _current_collider_tuck + (effective_height * 0.5)` (el tope superior sigue en `capsule_height`, y la base inferior sube `+ _current_collider_tuck` acompañando las piernas encogidas).
    - En el suelo (`on_floor_visual`), restaurar `_current_collider_tuck = 0.0`, `capsule.height = capsule_height` y `collision.position.y = capsule_height * 0.5`.

## 2. Estrategia de Pruebas
- Crear `game/tests/unit/test_metric_jump_and_collider_sync.gd` validando:
  1. Que `Durazno_Jump` y `Annia_Jump` tienen la pista `Hips` anclada *in-place* (variación vertical $\Delta Y = 0.0$ entre el despegue y el ápice del clip).
  2. Que `PlayerLocomotionConfig` y `GodotPlayerController` alcanzan exactamente `1.20 m` de altura máxima por defecto (`target_jump_height = 1.20`, superando bloques de `1.0` unidad de Cyclops) y recalculan `jump_velocity` y `gravity` al cambiar `target_jump_height`.
  3. Que el `CollisionShape3D` aplica el *Jump Tuck* dinámico en el aire (elevando la base inferior de la cápsula sin bajar la cabeza) y restaura su altura en el suelo.
