# Tareas: Stage 5 Básico de Mazmorra PoC (`16×10` con Combate)

- **Spec**: `specs/194-poc-dungeon-stage-05/spec.md`
- **Plan**: `specs/194-poc-dungeon-stage-05/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 0: Gitflow
- [x] **T00**: Iniciar rama `.\gitflow.cmd feature start 194-poc-dungeon-stage-05` desde `development`.

## Fase 1: Escena y Secuencia
- [x] **T01**: Crear `game/levels/poc_dungeon/stages/stage_05.tscn` (`16×10`, suelo `CyclopsBlock`, cubo `1×1×1`, `SouthGate`, `PlayerSpawn_Entry`, `HubReturnPortal`).
- [x] **T02**: Registrar `stage_05.tscn` en `game/levels/poc_dungeon/poc_dungeon.tres`.

## Fase 2: Pruebas y Cierre
- [x] **T03**: Actualizar `game/tests/unit/test_poc_dungeon_stages.gd` y `docs/contexto_proyecto.md`.
- [x] **T04**: Ejecutar `.\test.cmd`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 194-poc-dungeon-stage-05`.
