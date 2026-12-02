# Tareas: Sistema de Misiones y Diario (`117-quest-journal-system`)

- **Spec**: `specs/117-quest-journal-system/spec.md`
- **Plan**: `specs/117-quest-journal-system/plan.md`

## Lista de Tareas
- [x] **T-01**: Crear `spec.md`, `plan.md` y `tasks.md` en `specs/117-quest-journal-system/`.
- [x] **T-02**: Implementar `QuestJournalCore` (`game/src/core/quest/quest_journal_core.gd`) en `RefCounted` puro con estados (`AVAILABLE`, `ACTIVE`, `READY_TO_TURN_IN`, `COMPLETED`), objetivos (`KILL`, `COLLECT`, `TALK`, `REACH`), misión principal lineal + secundarias, recompensas e integración con `DialogueCore`, `ProgressionCore`/`PartyRosterCore` e `InventoryCore`.
- [x] **T-03**: Implementar `GodotQuestJournalHud` (`game/src/adapters/ui/godot_quest_journal_hud.gd`) con Tracker de misión activa + Panel de Diario usando `HudViewportHostHelper` para nitidez independiente de `SubViewport`.
- [x] **T-04**: Crear `game/tests/unit/test_quest_journal.gd` con fakes y cobertura completa de `QuestJournalCore` y `GodotQuestJournalHud`, y actualizar `docs/contexto_proyecto.md`.
- [x] **T-05**: Ejecutar `.\test.cmd` y verificar que todas las pruebas pasen con `0 failed` y sin fugas.
