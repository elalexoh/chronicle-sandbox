# Tareas: Stage Final con Easter Egg de Portal

- **Spec**: `specs/199-stage-final-portal-easter-egg/spec.md`
- **Plan**: `specs/199-stage-final-portal-easter-egg/plan.md`

- [x] **T01**: Generar textura `portal_cake_albedo.png` y crear prefab low-poly `game/src/scenes/props/portal_cake.tscn`.
- [x] **T02**: Actualizar `game/levels/poc_dungeon/stages/stage_05.tscn` con `NorthGate` en `Room_1`, `PlayerSpawn_Return` y `SOLVE_PUZZLES` (`require_pedestal = true`).
- [x] **T03**: Crear `game/levels/poc_dungeon/stages/stage_final.tscn` y registrarlo en `game/levels/poc_dungeon/poc_dungeon.tres`.
- [x] **T04**: Integrar `DialogueCore` + `GodotDialogueFloatingUI` para `GodotNpcInteractable` en `game/levels/poc_dungeon/poc_dungeon_level.gd`.
- [x] **T05**: Actualizar `game/tests/unit/test_poc_dungeon_stages.gd` y ejecutar `.\test.cmd`.
