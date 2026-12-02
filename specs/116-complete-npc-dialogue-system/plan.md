# Plan Técnico: Sistema de Diálogo Completo con Elecciones e Integración NPC

- **Spec Asociada**: `specs/116-complete-npc-dialogue-system/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
1. **Core Puro (`DialogueCore` en `game/src/core/dialogue/dialogue_core.gd`)**:
   - `RefCounted` puro con señales `dialogue_started`, `node_changed`, `choice_cursor_changed`, `action_triggered`, `dialogue_ended`.
   - Evalúa condiciones por diccionario de flags/contexto (`context_flags: Dictionary`) y permite `advance()`, `move_cursor(dir)`, `confirm()`, `select_choice(idx)`, `cancel()`.
2. **Adaptador NPC (`GodotNpcInteractable`)**:
   - Añade `@export var npc_id: String`, `set_dialogue_graph(nodes: Array[Dictionary], start_id: String)` y `get_dialogue_text_anchor_world_pos() -> Vector3`.
   - Mantiene `dialogue_lines` como fallback lineal automático.
3. **UI Flotante (`GodotDialogueFloatingUI` en `game/src/adapters/ui/godot_dialogue_floating_ui.gd`)**:
   - Control proyectado sobre la posición 2D de la cabeza del NPC (`camera.unproject_position(anchor_world)`), mostrando botones flotantes para elecciones (o `[Continuar]` si no hay elecciones) y toast temporal al dispararse `action_triggered`.
4. **Integración en `hub_town_prototype.gd`**:
   - `_setup_prototype_npcs()` instancia 3 `GodotNpcInteractable` (**Anciano**, **Mercader**, **Herrero**) con sus grafos de diálogo, conecta la interacción en `_unhandled_input` (`KEY_E` / `JOY_BUTTON_B` cerca del NPC cuando no hay diálogo) y delega el input activo a `GodotDialogueFloatingUI`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/dialogue/dialogue_core.gd` | Crear | Máquina de estados de diálogo, elecciones, condiciones y hooks |
| `game/src/adapters/ui/godot_dialogue_floating_ui.gd` | Crear | Botones flotantes sobre NPC y toast de acciones |
| `game/src/adapters/npc/godot_npc_interactable.gd` | Modificar | Soporte de grafo de diálogo y texto del nodo actual en `Label3D` |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | 3 NPCs de prueba, manejo de interacción y hooks |
| `game/tests/unit/test_dialogue_core_and_npcs.gd` | Crear | Tests unitarios de `DialogueCore` e integración en `hub_town_prototype` |

## 3. Estrategia de Pruebas
- `test_dialogue_core_and_npcs.gd`:
  - Navegación lineal y por elecciones en `DialogueCore`.
  - Filtrado condicional por `context_flags`.
  - Emisión de `action_triggered` (`open_shop`, `open_forge`, `accept_quest`).
  - Presencia de los 3 NPCs en `hub_town_prototype` y flujo de interacción sin errores.
