# Especificación: Sistema de Diálogo Completo con Elecciones e Integración NPC

- **ID**: `116-complete-npc-dialogue-system`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Implementar el sistema completo de **Diálogo con NPCs** (`DialogueCore` + UI flotante sobre el NPC) con ramificación por **elecciones del jugador**, soporte de **condiciones** y emisión de **acciones/hooks** (`open_shop`, `open_forge`, `accept_quest`, `complete_quest`), integrado y jugable en **`hub_town_prototype`** con 3 NPCs de prueba.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Grafo de Diálogo en Core Puro)**:
  - `DialogueCore` (`RefCounted`) gestiona nodos con `id`, `speaker`, `text`, `next_id`, `choices` (lista de elecciones con `label`, `next_id`, `condition` opcional, `action_id` y `action_payload` opcionales) y `on_enter_action_id` opcional.
  - Si un nodo tiene `choices`, filtrar dinámicamente las elecciones cuya `condition` no se cumpla.
- **RN-02 (Hooks de Integración Desacoplados)**:
  - Al seleccionar una elección o entrar a un nodo con `action_id`, `DialogueCore` emite `action_triggered(action_id, payload)` (ej. `open_shop`, `open_forge`, `accept_quest`, `complete_quest`).
  - Mientras se implementan `ShopCore` y `QuestJournalCore`, `hub_town_prototype` muestra un feedback visual claro del hook disparado.
- **RN-03 (Texto y Elecciones en `Label3D` sobre la Cabeza del NPC)**:
  - Tanto el texto del diálogo actual como las elecciones (`▶ Opción`) se muestran directamente en el `Label3D` billboard sobre la cabeza del NPC (estética original de Cubito en el HUB, sin paneles 2D en pantalla), navegables con **Mando** y **Teclado**.
- **RN-04 (3 NPCs de Prueba en `hub_town_prototype`)**:
  - **Anciano (Dador de Misión)**: Diálogo con información y elección para aceptar misión (`accept_quest`).
  - **Mercader**: Elección para abrir tienda (`open_shop`) o despedirse.
  - **Herrero**: Elección para abrir forja (`open_forge`) o despedirse.
- **RN-05 (Retrocompatibilidad de `GodotNpcInteractable`)**:
  - Los NPCs existentes que solo configuran `dialogue_lines: Array[String]` (como en `hub_level`) siguen funcionando sin cambios convirtiendo sus líneas en nodos lineales automáticamente.

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Ramificación por Elecciones y Hooks
- **Dado** un NPC con un nodo inicial y 2 elecciones (`"Abrir Tienda"` con `action_id = "open_shop"` y `"Salir"`)
- **Cuando** el jugador abre el diálogo, selecciona `"Abrir Tienda"` y confirma
- **Entonces** `DialogueCore` emite `action_triggered("open_shop", ...)` y avanza o cierra según `next_id`.

### Escenario 2: Filtrado Condicional de Elecciones
- **Dado** una elección con `condition = {"flag": "quest_accepted", "equals": true}`
- **Cuando** el flag `quest_accepted` es `false`
- **Entonces** esa elección no se muestra; al cambiar el flag a `true`, la elección aparece disponible.

### Escenario 3: Interacción Jugable en `hub_town_prototype`
- **Dado** el jugador en `hub_town_prototype` cerca de uno de los 3 NPCs
- **Cuando** pulsa interactuar (`E` / `A`)
- **Entonces** la cámara enfoca al NPC (`ACTION`), el texto aparece sobre su cabeza y los botones flotantes permiten elegir opciones con Mando, Teclado o Ratón.

## 4. Casos Borde y Manejo de Errores
- **Grafo vacío o `start_id` inexistente**: `start()` retorna `false` sin bloquear al jugador.
- **NPC fuera del frustum al proyectar botones**: Clamp seguro dentro de los márgenes del viewport.

## 5. Fuera de Alcance (Out of Scope)
- Lógica interna de compra/venta (`ShopCore`), forja (`BlacksmithCore`) y diario (`QuestJournalCore`), que se conectarán en las siguientes specs de P1.
