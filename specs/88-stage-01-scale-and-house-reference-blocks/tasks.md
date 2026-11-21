# Tareas: Zona de Referencia de Escalas Cyclops y Casa de 2 Pisos en Stage 1

- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/88-stage-01-scale-and-house-reference-blocks/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/88-stage-01-scale-and-house-reference-blocks/plan.md)

## Lista de Tareas

- [x] **T1. Construir la Zona de Referencia de Escalas y Casa de 2 Pisos en `stage_01_movement.tscn`**
  - [x] Añadir `Block_Floor_East_Patio`, escalones `1u/2u/3u`, casa de 2 pisos (`1F 3u`, puerta `2u`, `2F 6u`, escalones a azotea `4u/5u`, tejado `7u/8u`) y expandir `stage_floor_main` a `17x8` centrado en `(6.5, 0, 0)`.

- [x] **T2. Actualizar Pruebas Unitarias (`test_cyclops_geometry_editor_friendly.gd`) y Ejecutar `.\test.cmd`**
  - [x] Verificar en `test_tutorial_stage_01_contains_cyclops_blocks_for_all_terrain_elements` la presencia de todos los bloques de escala y que `ArenaLayoutConfig` permita caminar hasta `X = 14.0` sin colisión de borde invisible.
  - [x] Ejecutar `.\test.cmd` al 100% en verde y actualizar `docs/contexto_proyecto.md`.
