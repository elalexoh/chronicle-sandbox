# Plan Técnico: Sistema de Misiones y Diario (`117-quest-journal-system`)

- **Spec**: `specs/117-quest-journal-system/spec.md`
- **Fecha**: 2026-11-25

## 1. Arquitectura y Diseño Clean Core
Siguiendo la arquitectura hexagonal del proyecto:

1. **Núcleo Puro (`game/src/core/quest/quest_journal_core.gd`)**:
   - Clase `QuestJournalCore extends RefCounted`, tipado estático estricto (`:=`, tipos explícitos en firmas y retornos), cero dependencias de `Node` o `SceneTree`.
   - Constantes públicas:
     - Estados: `STATE_AVAILABLE`, `STATE_ACTIVE`, `STATE_READY_TO_TURN_IN`, `STATE_COMPLETED`.
     - Tipos de objetivo: `OBJ_KILL`, `OBJ_COLLECT`, `OBJ_TALK`, `OBJ_REACH`.
   - API principal:
     - Configuración/Inyección: `bind_progression(progression: RefCounted)`, `bind_inventory(inventory: InventoryCore)`, `bind_dialogue(dialogue: DialogueCore)`.
     - Registro y consultas: `register_quest(quest_def: Dictionary) -> bool`, `get_quest(quest_id: String) -> Dictionary`, `get_quest_state(quest_id: String) -> String`, `get_quests_by_state(state: String) -> Array[Dictionary]`, `get_all_quests() -> Array[Dictionary]`, `get_main_quests() -> Array[Dictionary]`, `get_side_quests() -> Array[Dictionary]`.
     - Ciclo de vida: `can_accept_quest(quest_id: String) -> bool`, `accept_quest(quest_id: String) -> bool`, `complete_quest(quest_id: String) -> bool`.
     - Progreso de objetivos: `record_enemy_killed(enemy_id: String, amount: int = 1) -> int`, `record_item_collected(item_id: String, amount: int = 1) -> int`, `record_npc_talked(npc_id: String) -> int`, `record_zone_reached(zone_id: String) -> int`.
     - Seguimiento (Tracker): `set_tracked_quest(quest_id: String) -> bool`, `get_tracked_quest_id() -> String`, `get_tracked_quest() -> Dictionary`.
     - Hooks de diálogo: `handle_dialogue_action(action_id: String, payload: Dictionary) -> bool`, `build_dialogue_context_flags() -> Dictionary`.
   - Señales:
     - `quest_accepted(quest_id: String)`
     - `quest_objective_updated(quest_id: String, objective_id: String, current: int, target: int)`
     - `quest_ready_to_turn_in(quest_id: String)`
     - `quest_completed(quest_id: String, rewards: Dictionary)`
     - `tracked_quest_changed(quest_id: String)`

2. **Adaptador UI / HUD (`game/src/adapters/ui/godot_quest_journal_hud.gd`)**:
   - Clase `GodotQuestJournalHud extends CanvasLayer`.
   - Usa `HudViewportHostHelper.attach_hud_layer(owner_node, self)` en `attach_to_owner(owner_node: Node)` y `HudViewportHostHelper.detach_hud_layer(self)` en `_exit_tree()` para evitar el pixelado de `SubViewport`.
   - Contiene:
     - **Tracker compacto** (esquina superior derecha): muestra la misión seguida (`tracked_quest_id`) y sus objetivos.
     - **Panel de Diario** (centrado, oculto por defecto, toggleable con `toggle_journal()`, `J` o botón): pestañas `Activas`, `Completadas`, `Todas`, lista de misiones y detalle de objetivos + recompensas.
   - Se conecta reactivamente a las señales de `QuestJournalCore`.

3. **Pruebas Unitarias con Fakes (`game/tests/unit/test_quest_journal.gd`)**:
   - `FakeQuestRewardReceiver` / `FakeQuestDialogueHost` (dobles de prueba puros) + pruebas reales contra `DialogueCore`, `ProgressionCore`, `PartyRosterCore` e `InventoryCore`.
   - Pruebas de `GodotQuestJournalHud` en modo headless:
     - Independencia de escala de píxeles (`SubViewportContainer` con `stretch_shrink = 4`).
     - Actualización reactiva del Tracker al aceptar/progresar/completar.
     - Apertura/cierre y filtrado de pestañas del Diario.
     - Limpieza sin fugas de memoria (`free()`).

## 2. Archivos Afectados
- `specs/117-quest-journal-system/spec.md` (Nuevo)
- `specs/117-quest-journal-system/plan.md` (Nuevo)
- `specs/117-quest-journal-system/tasks.md` (Nuevo)
- `game/src/core/quest/quest_journal_core.gd` (Nuevo)
- `game/src/adapters/ui/godot_quest_journal_hud.gd` (Nuevo)
- `game/tests/unit/test_quest_journal.gd` (Nuevo)
- `docs/contexto_proyecto.md` (Actualización de Matriz Canónica e historial)
