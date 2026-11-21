# Tareas: Migración Integral de Stages de Mazmorra Tutorial a Geometría Cyclops y Enlace Canónico de Secuencia

- **Spec**: `specs/77-cyclops-geometry-tutorial-stages/spec.md`
- **Plan**: `specs/77-cyclops-geometry-tutorial-stages/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Enlace Canónico de Secuencia
- [x] **T01**: Actualizar `game/levels/tutorial/tutorial_dungeon.tres` eliminando PackedScenes embebidas y enlazando los 5 archivos `.tscn` externos como `ExtResource`.

## Fase 2: Geometría Cyclops en Stages 02 y 03
- [x] **T02**: Actualizar `game/levels/tutorial/stage_02_combat.tscn` sustituyendo mallas `BoxMesh` (`CliffSkirtMesh`, `SouthBridgeMesh`) por `CyclopsBlocks` y bloques `CyclopsBlock` (suelo, puente, muros y bordillos).
- [x] **T03**: Actualizar `game/levels/tutorial/stage_03_loot.tscn` sustituyendo mallas `BoxMesh` por `CyclopsBlocks` y bloques `CyclopsBlock`.

## Fase 3: Geometría Cyclops en Stages 04 y 05
- [x] **T04**: Actualizar `game/levels/tutorial/stage_04_puzzles.tscn` sustituyendo mallas `BoxMesh` por `CyclopsBlocks` y bloques `CyclopsBlock`.
- [x] **T05**: Actualizar `game/levels/tutorial/stage_05_magic.tscn` sustituyendo mallas `BoxMesh` por `CyclopsBlocks` y bloques `CyclopsBlock`.

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [x] **T06**: Crear suite de pruebas unitarias `game/tests/unit/test_all_tutorial_stages_cyclops.gd` verificando que los 5 stages de la secuencia contienen `CyclopsBlocks` y no poseen mallas primitivas.
- [x] **T07**: Ejecutar la suite completa con `.\test.cmd` garantizando que todos los tests pasen en verde (360/360 tests pasando).
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` y marcar como completada la Spec 77.
