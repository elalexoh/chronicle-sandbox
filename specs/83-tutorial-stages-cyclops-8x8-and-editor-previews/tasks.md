# Tareas: Tutorial Stages 3, 4 y 5 Cyclops 8x8 y Marcadores Editor-Friendly

- **ID**: `83-tutorial-stages-cyclops-8x8-and-editor-previews`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/83-tutorial-stages-cyclops-8x8-and-editor-previews/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/83-tutorial-stages-cyclops-8x8-and-editor-previews/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Implementar Previsualización 3D en Editor para Marcadores**
  - [x] En `StageMarkerBase`, implementar `_refresh_editor_visual()` y `_cleanup_editor_helpers()` con soporte `@tool` para instanciar `__EditorPreview` únicamente cuando `Engine.is_editor_hint()` es verdadero.
  - [x] Proveer implementaciones de `_create_helper_mesh()` y offsets en `CombatTargetMarker`, `CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `MagicAltarMarker`, `GateMarker` y `PlayerSpawnMarker`.

- [x] **T2. Reconstruir `stage_03_loot.tscn` en Cyclops puro 8x8m**
  - [x] Reemplazar suelo 13x11m por `Block_Floor_Main` 8x8m en Cyclops y `stage_floor_main` en `Vector2(8, 8)`.
  - [x] Añadir puente sur Cyclops y marco norte en Cyclops (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`).
  - [x] Eliminar `Decor/NorthDoorFrame` nativo y todos los muros perimetrales.
  - [x] Ajustar puertas ($\pm 3.9$), spawns ($\pm 3.2$) y cofre en `(0, 0, 0)`.

- [x] **T3. Reconstruir `stage_04_puzzles.tscn` en Cyclops puro 8x8m**
  - [x] Aplicar suelo 8x8m, puente sur, marco norte y eliminación de muros perimetrales y marco nativo.
  - [x] Posicionar puertas en $\pm 3.9$, spawns en $\pm 3.2$.
  - [x] Reubicar switch en `(2.0, 0, -1.0)`, pedestal en `(-2.0, 0, -1.0)`, barriles en `(2.0, 0, 1.2)` y `(3.0, 0, 1.2)`, y llave en `(-2.0, 0, 1.2)`.

- [x] **T4. Reconstruir `stage_05_magic.tscn` en Cyclops puro 8x8m**
  - [x] Aplicar suelo 8x8m, puente sur, marco norte y eliminación de muros perimetrales y marco nativo.
  - [x] Posicionar puertas en $\pm 3.9$, spawns en $\pm 3.2$.
  - [x] Reubicar altar en `(0, 0, 0.0)` y dianas en `(-2.0, 0, -1.0)` y `(2.0, 0, -1.0)`.

- [x] **T5. Actualizar Fakes, Builders y Pruebas Unitarias**
  - [x] En `StageDefinitionBuilder`, actualizar `tutorial_stage(2)`, `tutorial_stage(3)` y `tutorial_stage(4)` con las cotas 8x8m y nuevas posiciones.
  - [x] En `test_cyclops_geometry_editor_friendly.gd`, asegurar que la auditoría reconozca `__EditorPreview` y valide la pureza de todos los stages del tutorial.
  - [x] Actualizar aserciones en `test_stage_map_reader.gd` y `test_all_tutorial_stages_cyclops.gd`.

- [x] **T6. Verificación de Suite Completa**
  - [x] Ejecutar `.\test.cmd` y validar que los 364+ tests pasen en verde.
  - [x] Marcar spec como Completada y actualizar `docs/contexto_proyecto.md`.
