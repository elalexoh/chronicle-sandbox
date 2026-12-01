# Especificación: Sistema de Misiones y Diario (`QuestJournalCore` + UI/HUD)

- **ID**: `117-quest-journal-system`
- **Estado**: Aprobado
- **Fecha**: 2026-11-25

## 1. Objetivo y Resumen
Implementar el sistema completo de **Misiones y Diario** (`QuestJournalCore` en `src/core/quest/` + `GodotQuestJournalHud` en `src/adapters/ui/`) para el Vertical Slice (PoC) de `clone-ffcc`. Soporta **1 misión principal lineal** y **misiones secundarias**, con estados de ciclo de vida, objetivos de tipo `KILL`, `COLLECT`, `TALK` y `REACH`, recompensas (`xp`, `guiles`, `items`), e integración desacoplada con `DialogueCore`, `ProgressionCore`/`PartyRosterCore` e `InventoryCore`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Estados de Misión)**:
  - Toda misión registrada en `QuestJournalCore` transita por 4 estados explícitos:
    - `AVAILABLE`: Disponible para aceptar (cumple prerequisitos si los tiene).
    - `ACTIVE`: Aceptada por el jugador y con objetivos en progreso.
    - `READY_TO_TURN_IN`: Todos los objetivos requeridos alcanzaron su cantidad meta; lista para entregar al NPC o cerrar.
    - `COMPLETED`: Entregada/completada y recompensas otorgadas (estado terminal).
- **RN-02 (Tipos de Objetivos)**:
  - `KILL`: Incrementa al derrotar enemigos cuyo `enemy_id` / arquetipo coincida (`record_enemy_killed(enemy_id, count)`).
  - `COLLECT`: Incrementa al recolectar ítems cuyo `item_id` coincida (`record_item_collected(item_id, count)`) o sincronizando con `InventoryCore`.
  - `TALK`: Se completa al interactuar/hablar con el `npc_id` objetivo (`record_npc_talked(npc_id)`).
  - `REACH`: Se completa al alcanzar la zona/stage `zone_id` objetivo (`record_zone_reached(zone_id)`).
  - Cuando todos los objetivos de una misión `ACTIVE` alcanzan `current >= target`, la misión pasa automáticamente a `READY_TO_TURN_IN`.
- **RN-03 (Misión Principal Lineal + Secundarias)**:
  - Cada misión tiene `is_main: bool` (Principal vs Secundaria) y opcionalmente `prereq_quest_ids: Array[String]` (para encadenar pasos lineales de la misión principal) y `turn_in_npc_id: String`.
  - Solo puede haber una misión principal activa/en seguimiento prioritario a la vez; las misiones secundarias pueden coexistir activas en paralelo.
  - El sistema mantiene un `tracked_quest_id` (seleccionando automáticamente la misión principal activa o la primera activa si no hay ninguna fijada).
- **RN-04 (Recompensas e Integración con Core Existente)**:
  - Al completar (`complete_quest(quest_id)`), si está en `READY_TO_TURN_IN` (o `ACTIVE` sin objetivos pendientes), pasa a `COMPLETED` y otorga:
    - `xp`: vía `PartyRosterCore.grant_party_xp(xp)` o `ProgressionCore.add_xp(xp)` (o puerto/callback inyectado).
    - `guiles`: vía `InventoryCore.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, guiles)`.
    - `items`: cada entrada `{"category", "item_id", "amount"}` vía `InventoryCore.add_item(...)`.
  - Integración con `DialogueCore`:
    - `handle_dialogue_action(action_id, payload)` procesa `accept_quest`, `complete_quest` y `talk_npc` (y puede conectarse directamente a `DialogueCore.action_triggered`).
    - `build_dialogue_context_flags()` genera flags booleanos/string (`quest_<id>_state`, `quest_<id>_available`, `quest_<id>_active`, `quest_<id>_ready`, `quest_<id>_completed`) para filtrar elecciones condicionales en `DialogueCore`.
- **RN-05 (HUD Tracker + Panel de Diario Pixel-Scale Independent)**:
  - `GodotQuestJournalHud` muestra:
    1. **Tracker Activo** en esquina superior derecha: título de la misión seguida, etiqueta `[PRINCIPAL]` / `[SECUNDARIA]` y progreso de sus objetivos (`[2/3]`).
    2. **Panel/Pestaña de Diario** desplegable: lista de misiones filtrable (`Activas`, `Completadas`, `Todas`), descripción, objetivos y recompensas (`XP`, `Guiles`, `Ítems`).
  - Se adjunta al árbol usando `HudViewportHostHelper.attach_hud_layer()` para garantizar nitidez independiente de `stretch_shrink` en `SubViewport`.
  - No se crean nuevos modelos 3D.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Ciclo Completo de Misión (`AVAILABLE -> ACTIVE -> READY_TO_TURN_IN -> COMPLETED`)
- **Dado** una misión registrada en `AVAILABLE` con objetivo `KILL` (`goblin`, meta `2`) y recompensas (`100 XP`, `50 Guiles`, `1 Poción`)
- **Cuando** se acepta la misión, se registran 2 bajas de `goblin` y luego se completa la misión
- **Entonces** transita `AVAILABLE -> ACTIVE -> READY_TO_TURN_IN -> COMPLETED`, y `ProgressionCore`/`InventoryCore` reciben exactamente `100 XP`, `50 Guiles` y `1 Poción`.

### Escenario 2: Objetivos `COLLECT`, `TALK`, `REACH` y Misión Principal Lineal
- **Dado** una misión principal de 2 pasos encadenados por `prereq_quest_ids` y una misión secundaria paralela
- **Cuando** se completan objetivos `TALK`, `REACH` y `COLLECT`
- **Entonces** la secundaria puede avanzar en paralelo sin bloquear la principal, y el paso 2 de la principal solo acepta tras completar el paso 1.

### Escenario 3: Integración Bidireccional con `DialogueCore`
- **Dado** un `DialogueCore` conectado a `QuestJournalCore`
- **Cuando** el jugador elige `"Aceptar Misión"` (`action_id = "accept_quest"`) y luego tras cumplir objetivos vuelve a hablar (`"Entregar"` con `action_id = "complete_quest"`)
- **Entonces** `QuestJournalCore` acepta y completa la misión automáticamente y `build_dialogue_context_flags()` refleja los estados actualizados.

### Escenario 4: HUD Independiente de Escala de Píxeles
- **Dado** una entidad 3D dentro de un `SubViewportContainer` con `stretch_shrink = 4`
- **Cuando** `GodotQuestJournalHud` se adjunta mediante `attach_to_owner(entity)`
- **Entonces** el `CanvasLayer` queda adjunto al nodo anfitrión externo (fuera del `SubViewport`) y muestra el tracker y panel de diario correctamente.

## 4. Casos Borde y Manejo de Errores
- Aceptar una misión inexistente, ya `ACTIVE`, `COMPLETED`, o con prerequisitos sin completar retorna `false`.
- Completar una misión que no está en `READY_TO_TURN_IN` retorna `false` y no duplica recompensas.
- Progreso de objetivos sobre misiones que no están `ACTIVE` se ignora de forma segura; el contador nunca excede `target`.
- Desconexión/liberación limpia de `CanvasLayer` al salir del árbol (`_exit_tree`) vía `HudViewportHostHelper.detach_hud_layer`.

## 5. Fuera de Alcance (Out of Scope)
- Creación de nuevos modelos 3D o NPCs físicos adicionales.
- Persistencia en disco (Save/Load JSON), que corresponde a una spec posterior de guardado.
