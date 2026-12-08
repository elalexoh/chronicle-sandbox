# Plan Técnico: Color Elemental del Magic Ring, Toggle de Empuje de Cajas y Baldosas Interactuables

- **Spec Asociada**: `specs/188-magic-ring-color-push-toggle-and-tiles/spec.md`
- **Fecha**: 2026-12-08

## 1. Arquitectura y Diseño de Solución

1. **Magia: Colores Elementales, Fusión, Aura Simplificada y HUD**:
   - En `GodotMagicVisualAdapter`:
     - Añadir constante/método `resolve_fusion_color(spell_data: Dictionary)` (o en `resolve_element_color`) para devolver el color especial de fusión cuando `stacked_count >= 2` (ej. `Color(0.88, 0.42, 1.0, 1.0)`).
     - Eliminar la anulación a blanco en `_active_floor_ring_mat` y `lfloor_mat` cuando `explosion_style == MagicExplosionStyle.PROTOTYPE_WHITE_AURA` para que siempre reflejen el color del elemento (o fusión) activo.
     - Simplificar `_player_aura_vfx` bajo los pies de Durazno: reemplazar el sprite ruidoso de 60 frames por un anillo plano limpio (`_create_floor_ring_mesh` de radio compacto `~0.68`, rotación suave y pulso sutil) tintado en cada frame con el color del elemento/fusión activo.
   - En `PocDungeonLevel._update_magic_hud()` (y cualquier HUD de magia equivalente):
     - Obtener el `selected_id` actual del `MagicCasterCore` y aplicar `GodotMagicVisualAdapter.resolve_element_color(selected_id)` como `font_color` en `_magic_hud_label`.

2. **Cajas: Modo Toggle Reversible (`PushBoxInteractionCore` + `GodotPushBoxOrchestrator`)**:
   - En `PushBoxInteractionCore`:
     - Añadir `@export`/`var toggle_grab_mode: bool = true` para poder revertir a *hold* en 1 línea si la prueba no convence.
     - Añadir `step_toggle(...)` o adaptar `step(player_pos, move_dir_xz, grab_input, ...)` recibiendo `grab_just_pressed: bool` cuando `toggle_grab_mode == true`:
       - Si `_is_grabbing == false` y `grab_just_pressed == true` y hay caja candidata en `grab_surface_margin`: enganchar (`_is_grabbing = true`, `_state = STATE_ENGAGING`).
       - Si `_is_grabbing == true` y `grab_just_pressed == true`: soltar (`release()`).
       - Mientras `_is_grabbing == true`: mantener enganche con la caja activa y mover (`STATE_PUSHING` / `STATE_PULLING`) según `move_dir_xz`.
       - Si `not is_grounded or is_busy or _active_box.is_falling()`: `release()`.
   - En `GodotPushBoxOrchestrator`:
     - Detectar flanco de subida de `E` / `JOY_BUTTON_Y` (`is_button_x_just_pressed()` o latch de frame previo en el orquestador) y pasarlo a `_interaction_core`.
     - Bloquear ataque, salto y magia en `GodotPlayerController` / `GodotMagicSystemOrchestrator` mientras `is_push_box_engaged()` sea `true`.
     - Liberar el toggle automáticamente cuando la caja hace *snap* a un interruptor.

3. **Baldosas Interactuables (`GodotNacarFountain` y `GodotBoxResetTile` / `ResetBoxesPoint`)**:
   - **`GodotNacarFountain` (`@tool`)**:
     - Cambiar la malla de `CylinderMesh` (altura 0.75) a una baldosa plana (`BoxMesh` de `1.35 x 0.10 x 1.35`, rasante al suelo en `y = 0.05`) con borde/emisión suave del color del elemento y `DebugLabel` mostrando `[E] Recargar <Elemento>` cuando el jugador está encima.
     - En `GodotPuzzleOrchestrator`: dejar de llamar `try_refill_player` en cada tick de física; invocarla únicamente cuando el jugador pulsa `E` (flanco de subida de `interact`) y está sobre la baldosa.
   - **Baldosa de Reinicio de Cajas**:
     - Crear un adaptador `@tool` reutilizable `GodotBoxResetTile` (o construir la geometría de baldosa plana `1.35 x 0.10 x 1.35` en `GodotStageMapReader` / `PocDungeonLevel` sobre `ResetBoxesPoint`) con color distintivo (ej. azul/ámbar técnico), material `SHADING_MODE_PER_VERTEX` y label `[E] Reiniciar cajas`.
     - Mantener la activación únicamente al pulsar `E` estando encima de la baldosa, evitando activar baldosas en el mismo frame en que se suelta una caja con `E`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_magic_visual_adapter.gd` | Modificar | Color elemental/fusión en anillos, simplificación del aura bajo los pies y helper de color de fusión. |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Color del texto en `_magic_hud_label` y baldosa física para `ResetBoxesPoint` + prioridad al soltar caja. |
| `game/src/core/interaction/push_box_interaction_core.gd` | Modificar | Soporte `toggle_grab_mode` reversible por flanco de subida (`E`/`Y`). |
| `game/src/adapters/interaction/godot_push_box_orchestrator.gd` | Modificar | Detección de flanco de subida de interactuar, bloqueo de acciones mientras está enganchado y liberación al hacer snap. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Bloquear salto/ataque mientras el jugador está enganchado en modo toggle a una caja. |
| `game/src/adapters/interaction/godot_nacar_fountain.gd` | Modificar | Geometría `@tool` de baldosa plana rasante al suelo y prompt `[E] Recargar <Elemento>`. |
| `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` | Modificar | Recarga de fuente de Nácar solo al pulsar `E` encima de la baldosa (no automática por proximidad). |
| `game/tests/unit/test_magic_visual_adapter.gd` | Modificar | Tests de color elemental/fusión en anillo y aura simplificada. |
| `game/tests/unit/test_push_pull_boxes.gd` | Modificar | Tests unitarios del modo toggle (`E` engancha, mover empuja/jala sin mantener `E`, `E` suelta). |
| `game/tests/unit/test_elemental_puzzles_and_graph.gd` | Modificar | Tests de `GodotNacarFountain` por interacción explícita (no pasiva) y `ResetBoxesPoint`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar notas si cambian rutas/contratos en la Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces
- `GodotMagicVisualAdapter.resolve_fusion_color() -> Color` (color especial para stacks `>= 2`).
- `PushBoxInteractionCore.toggle_grab_mode: bool = true` (permite revertir instantáneamente a *hold* si la prueba no convence).
- `GodotNacarFountain.is_player_on_tile(player_pos: Vector3) -> bool` y `try_refill_player(player_pos: Vector3, inventory: InventoryCore) -> int` invocada solo bajo acción `interact`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes**: Uso de `InventoryCore`, `PushableBoxCore` y `MagicCasterCore` en memoria sin `SceneTree` para validar transiciones deterministas a 60 Hz.
- **Pruebas unitarias (`.\test.cmd`)**:
  - `test_magic_visual_adapter.gd`: Verificar que el material del Target Ring y del aura usan el color del elemento (incluso en `PROTOTYPE_WHITE_AURA`) y el color especial de fusión cuando `stacked_count >= 2`.
  - `test_push_pull_boxes.gd`: Verificar ciclo completo de toggle (pulso 1 engancha, soltar tecla mantiene enganche, movimiento empuja/jala, pulso 2 libera, caída/busy libera).
  - `test_elemental_puzzles_and_graph.gd` y `test_poc_dungeon_stages.gd`: Verificar que la fuente de Nácar es baldosa plana y solo recarga con interacción explícita.
- **Verificación en vivo**: Probar en `poc_dungeon` los 4 puntos (colores por elemento y stack, aura simplificada, toggle de caja con `E`, baldosa de Nácar y baldosa de reinicio de cajas).

## 5. Riesgos y Consideraciones Técnicas
- **Colisión de tecla `E`**: `E` se usa tanto para enganchar/soltar cajas como para interactuar con baldosas. Se debe consumir/priorizar la liberación de la caja si ya está enganchado para que no dispare una baldosa en el mismo frame.
- **Reversibilidad del Toggle**: Mantener `toggle_grab_mode` como booleano limpio en `PushBoxInteractionCore` garantiza rollback en 1 línea sin romper tests existentes (los tests antiguos de *hold* pueden probar `toggle_grab_mode = false` y los nuevos `toggle_grab_mode = true`).
