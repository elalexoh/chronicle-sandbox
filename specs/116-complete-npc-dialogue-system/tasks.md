# Tareas: Sistema de Diálogo Completo con Elecciones e Integración NPC

- **Spec**: `specs/116-complete-npc-dialogue-system/spec.md`
- **Plan**: `specs/116-complete-npc-dialogue-system/plan.md`

## Lista de Tareas
- [x] **T-01**: Crear `DialogueCore` (`game/src/core/dialogue/dialogue_core.gd`) con nodos, elecciones, condiciones y emisión de `action_triggered`.
- [x] **T-02**: Extender `GodotNpcInteractable` (`game/src/adapters/npc/godot_npc_interactable.gd`) para soportar grafos de diálogo y mostrar la línea activa en su `Label3D`.
- [x] **T-03**: Crear `GodotDialogueFloatingUI` (`game/src/adapters/ui/godot_dialogue_floating_ui.gd`) con botones flotantes sobre el NPC y navegación por Mando/Teclado/Ratón.
- [x] **T-04**: Integrar los 3 NPCs de prueba (**Anciano**, **Mercader**, **Herrero**) y el ciclo de interacción en `hub_town_prototype.gd`.
- [x] **T-05**: Crear `game/tests/unit/test_dialogue_core_and_npcs.gd`, actualizar `docs/contexto_proyecto.md` y validar `.\test.cmd` + Forward+ Vulkan.
