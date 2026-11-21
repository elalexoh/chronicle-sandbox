# Tareas: Stage 2 Pure Cyclops 8x8 Arena

- **ID**: `82-stage-02-pure-cyclops-8x8-arena`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/82-stage-02-pure-cyclops-8x8-arena/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/82-stage-02-pure-cyclops-8x8-arena/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Reconstruir `game/levels/tutorial/stage_02_combat.tscn` en Cyclops puro 8x8m**
  - [x] Definir recursos `mesh_vector_data` para suelo 8x8m (`Resource_mvd_floor`), puente (`Resource_mvd_bridge`), pilar (`Resource_mvd_door_pillar`) y viga superior (`Resource_mvd_door_beam`).
  - [x] Configurar `Decor/CyclopsBlocks` con `Block_Floor_Main` (transform `(-4, -1, -4)`), `Block_South_Bridge`, `Block_Door_Pillar_Left`, `Block_Door_Pillar_Right` y `Block_Door_Beam_Top`.
  - [x] Eliminar `Decor/NorthDoorFrame` nativo (`MeshInstance3D`) y todos los muros perimetrales.
  - [x] Ajustar marcadores: `stage_floor_main` a `size_xz = Vector2(8, 8)`, `NorthGate` en `(0, 0, -3.9)`, `SouthGate` en `(0, 0, 3.9)`, spawns en `(0, 0, 3.2)` y `(0, 0, -3.2)`, y objetivos de combate en `(0, 0, 1.0)`, `(-2.0, 0, -1.0)` y `(2.0, 0, -1.0)`.

- [x] **T2. Actualizar fakes y builders en `game/tests/fakes/stage_definition_builder.gd`**
  - [x] Desacoplar `idx == 1` en `tutorial_stage(1)` para reflejar la arena 8x8m, sin muros perimetrales, puertas en $\pm 3.9$, spawns en $\pm 3.2$ y posiciones centradas de los 3 objetivos.

- [x] **T3. Crear y actualizar pruebas unitarias**
  - [x] Añadir `test_tutorial_stage_02_contains_cyclops_blocks_8x8_and_no_native_meshes()` en `game/tests/unit/test_cyclops_geometry_editor_friendly.gd`.
  - [x] Actualizar cotas esperadas en `game/tests/unit/test_tutorial_stages.gd` (spawn entry en `(0, 0, 3.2)`).

- [x] **T4. Ejecución y Verificación de Suite Completa**
  - [x] Ejecutar `.\test.cmd` y verificar que la suite completa pase en verde (363+ tests).
  - [x] Marcar spec como Completado y actualizar `docs/contexto_proyecto.md`.
