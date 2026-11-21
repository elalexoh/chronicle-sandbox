# Tareas: Estandarización Métrica de Salto y Colisión Dinámica In-Place

- **ID**: `87-metric-jump-and-dynamic-collider-sync`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/87-metric-jump-and-dynamic-collider-sync/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/87-metric-jump-and-dynamic-collider-sync/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Anclar *In-Place* la pista `Hips` en `_trim_animation` (`godot_character_visual_adapter.gd`)**
  - [x] Eliminar la traslación vertical duplicada del hueso `Hips` en `Durazno_Jump` y `Annia_Jump` preservando las rotaciones esqueléticas.

- [x] **T2. Implementar Salto Métrico Basado en Unidades Cyclops (`player_locomotion_config.gd` y `godot_player_controller.gd`)**
  - [x] Añadir `use_metric_jump = true`, `target_jump_height = 1.20` y `jump_time_to_apex = 0.30` con cálculo cinemático automático de `jump_velocity` y `gravity`.

- [x] **T3. Implementar Cápsula Dinámica en Salto (*Jump Leg-Tuck*) en `godot_player_controller.gd`**
  - [x] Exponer `dynamic_jump_collider = true` y `jump_collider_tuck = 0.22`, contrayendo la base inferior del `CapsuleShape3D` en el aire y restaurándola al aterrizar.

- [x] **T4. Crear Pruebas Unitarias (`test_metric_jump_and_collider_sync.gd`) y Ejecutar `.\test.cmd`**
  - [x] Verificar anclaje Hips in-place, altura métrica de `1.20 m` y contracción dinámica de la cápsula.
  - [x] Ejecutar `.\test.cmd` al 100% en verde y actualizar `docs/contexto_proyecto.md`.
