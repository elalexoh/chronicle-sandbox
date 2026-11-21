# Tareas: Corrección de UVs Triplanares 1:1 y Bloques en Unidades Enteras de Cyclops (Stages 1 a 5)

- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/89-cyclops-unit-grid-uv-and-block-fix/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/89-cyclops-unit-grid-uv-and-block-fix/plan.md)

## Lista de Tareas

- [x] **T1. Reconstruir `stage_01_movement.tscn` con UVs 1:1 y bloques de unidades enteras**
  - [x] Asignar recursos `uv0` exactos para cada dimensión `(sx, sy, sz)` y eliminar cualquier dimensión o posición decimal en `CyclopsBlocks`.

- [x] **T2. Actualizar `stage_02_combat.tscn`, `stage_03_loot.tscn`, `stage_04_puzzles.tscn` y `stage_05_magic.tscn` con UVs 1:1 y unidades enteras**
  - [x] Corregir `uv0` del suelo `8×1×8`, puente `2×1×2` y marco Norte (`1×3×1` y `4×1×1`) en los Stages 2 al 5.

- [x] **T3. Añadir Auditoría Automatizada de UVs 1:1 y Grilla Entera en `test_cyclops_geometry_editor_friendly.gd` y Ejecutar `.\test.cmd`**
  - [x] Verificar matemáticamente que cada cara de cada `CyclopsBlock` en los 5 Stages tenga relación `1 unidad 3D == 1 unidad UV` y coordenadas enteras.
  - [x] Ejecutar `.\test.cmd` al 100% en verde y actualizar `docs/contexto_proyecto.md`.
