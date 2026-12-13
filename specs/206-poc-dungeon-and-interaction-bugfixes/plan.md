# Plan Técnico: Revisión de Bugs de Gameplay, Puzzles, Animación y Pantalla Final (PoC)

- **Spec**: `specs/206-poc-dungeon-and-interaction-bugfixes/spec.md`
- **Rama**: `feature/206-poc-dungeon-and-interaction-bugfixes`

## 1. Arquitectura y Diseño por Subsistema

### 1.1 Animación al Caminar Cargando y Bloqueo de Acciones (Bugs 1 y 2)
- **Model-First (Blender):**
  - En `blender/durazno_animations.blend`, crear la acción `Durazno_Carry_Walk` combinando el ciclo de locomoción inferior de `Durazno_Walking` con la pose de brazos elevados sosteniendo caja de `Durazno_Carry_Idle` (o pose equivalente).
  - Verificar continuidad de loop y ausencia de inversión articular en brazos, y exportar a `game/assets/models/characters/durazno/durazno_combo_v2.glb`.
- **Core (`CharacterVisualConfig` / `CharacterVisualCore`):**
  - Añadir `const STATE_CARRY_WALK: String = "CARRY_WALK"` en `game/src/core/character_visual_config.gd`.
  - En `CharacterVisualCore._resolve_target_state(...)` (`game/src/core/character_visual_core.gd`), evaluar `is_carrying` antes de retornar `STATE_RUN` / `STATE_WALK`: si `is_carrying` y `horizontal_speed > _config.walk_speed_threshold`, retornar `STATE_CARRY_WALK`; si está quieto, retornar `STATE_CARRY_IDLE`.
- **Adaptador Visual (`GodotCharacterVisualAdapter`):**
  - Mapear `CharacterVisualConfig.STATE_CARRY_WALK` a `"Durazno_Carry_Walk"` en la resolución de clips y loop de locomoción.
- **Bloqueo de Magia y Melee (`GodotPlayerController`):**
  - En `GodotPlayerController.step_physics(...)` (`game/src/adapters/godot_player_controller.gd`), bloquear `holding_y` (Target Ring) cuando `_is_carrying_object` es `true`, y mantener deshabilitado el disparo de `MeleeCombatCore` mientras `_is_carrying_object` es `true`.

### 1.2 Zarzas (Altura 2u) y Target Ring Configurable (Bugs 3 y 5)
- **Altura mínima 2u (`stage_03.tscn` / `GodotElementalReceptor`):**
  - Actualizar el obstáculo de zarzas en `game/levels/poc_dungeon/stages/stage_03.tscn` (y cualquier instancia equivalente) para que `block_size.y >= 2.0`.
- **Target Ring sobre interactuables (`GodotElementalReceptor` / `GodotMagicVisualAdapter`):**
  - Añadir `@export var allow_target_ring_snap_on_top: bool = true` en `GodotElementalReceptor` (con valor por defecto `false` o configurado en `false` en zarzas/obstáculos) y propagar metadata `"allow_target_ring_snap_on_top"` en su `StaticBody3D`.
  - En `GodotMagicVisualAdapter._resolve_ring_ground_y(...)` (`game/src/adapters/godot_magic_visual_adapter.gd`), realizar raycast iterativo excluyendo colisionadores cuyo dueño/ancestro tenga `allow_target_ring_snap_on_top == false`, de modo que el Target Ring atraviese el objeto interactuable y se proyecte al piso debajo, sin afectar paredes ni pisos elevados.

### 1.3 Cajas Empujables: Proximidad vs Agarre y Apilamiento (Bugs 4 y 7)
- **Proximidad vs Agarre (Bug 4):**
  - En `GodotPushBoxOrchestrator._physics_process(...)` (`game/src/adapters/interaction/godot_push_box_orchestrator.gd`), suprimir magia en `_magic_orchestrator` solo cuando `should_couple` es `true` (agarre/empuje/jale activo), no por `any_near`.
  - En `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`), eliminar `_push_box_near` de `suppress_magic_for_box` y `is_casting_visual`, conservando solo `_push_box_active`.
- **Bloqueo de caja inferior apilada (Bug 7):**
  - En `PushableBoxCore` (`game/src/core/interaction/pushable_box_core.gd`), añadir `has_box_on_top(boxes: Array[PushableBoxCore]) -> bool`.
  - En `PushBoxInteractionCore` (`game/src/core/interaction/push_box_interaction_core.gd`), filtrar candidatos y bloquear el movimiento si `_active_box.has_box_on_top(boxes)` es `true`, permitiendo mover la caja superior normalmente.

### 1.4 Recargador de Elementos con Botón B (Bug 6)
- En `GodotPlayerController`, añadir bandera `_interaction_suppresses_combat: bool` (con setter `set_interaction_suppresses_combat(suppressed: bool)`) que deshabilite ataque melee y magia sin alterar `combat_enabled` permanente.
- En `GodotPuzzleOrchestrator._physics_process(...)`, detectar si el jugador está sobre alguna `GodotNacarFountain` (`is_player_on_tile(p_pos)`), activando `set_interaction_suppresses_combat(on_fountain)` y coordinando la supresión de magia en `GodotMagicSystemOrchestrator`.
- En `PocDungeonLevel._unhandled_input(...)` y `_is_prop_interact_event(...)`, asegurar que al estar en rango de una fuente, pulsar `B` (`JOY_BUTTON_B`, `KEY_J` o `MOUSE_BUTTON_LEFT`) active la recarga y marque el input como manejado sin disparar ataque melee.

### 1.5 Salto sobre Apilamiento ~2u y Rechazo en Pedestal de Cristal (Bugs 8 y 9)
- **Glitch de salto a ~2u (Bug 8):**
  - Auditar y estabilizar `GodotPlayerController._update_dynamic_jump_collider(...)` y `PlayerLocomotionCore.compute_dynamic_collider_step(...)` junto con `CharacterVisualCore` para evitar micro-flickers de `STATE_LANDING` o saltos de `y_compensation` al rozar un bloque apilable sobre una caja pesada.
- **Rechazo en pedestal de cristal (Bug 9):**
  - En `GodotPuzzleOrchestrator.evaluate_now()` / `_physics_process(...)`, si un `CarryableEntityCore` con `kind != LiftCarryConfig.KIND_CRYSTAL_KEY` entra en la zona del `CrystalPedestalMarker` al aterrizar o estar cerca, rechazar el *snap* y aplicar un impulso de rebote radial hacia afuera del pedestal (`STATE_THROWN` con velocidad lateral y pequeña elevación) para que caiga fuera.

### 1.6 Pantalla Final Prod/Demo y Toggle Prod/Dev en Editor (Bug 10)
- En `PocDungeonLevel` (`game/levels/poc_dungeon/poc_dungeon_level.gd`):
  - Exponer `@export_group("Modo de Entorno (Dev / Prod)")` con `@export_enum("Auto (Export)", "Dev (Editor)", "Prod (Demo)") var environment_mode: int = 0` que sincronice `PlayerSessionCore.set_demo_mode_override(...)`.
  - Ocultar y deshabilitar cualquier `HubReturnPortal` (tanto el de escena como el de `stage_01.tscn` / `stage_final.tscn` y su celda contenedora) cuando `PlayerSessionCore.is_demo_mode()` sea `true`.
  - En `_show_thank_you_banner()` y `_handle_ending_banner_input(...)`, cuando `PlayerSessionCore.is_demo_mode()` sea `true`:
    - Mostrar un botón `"Cerrar el juego"` enfocado por defecto.
    - Impedir que `confirm_pressed` o `cancel_pressed` cierren el banner o reanuden el gameplay; solo el botón `"Cerrar el juego"` ejecuta `get_tree().quit()`.

## 2. Estrategia de Verificación
- **Pruebas Unitarias (`game/tests/unit/`):**
  - `test_carry_walk_and_action_blocking.gd` (o ampliar `test_lift_and_carry.gd` y `test_push_pull_boxes.gd`):
    - Verificar `STATE_CARRY_WALK` vs `STATE_CARRY_IDLE` en `CharacterVisualCore`.
    - Verificar `PushableBoxCore.has_box_on_top(...)` y bloqueo en `PushBoxInteractionCore` de la caja inferior mientras permite mover la superior.
    - Verificar estabilidad de `compute_dynamic_collider_step` cerca de `2.0u`.
    - Verificar rechazo de `CarryableEntityCore` no-llave en `CrystalPedestalMarker`.
    - Verificar `PlayerSessionCore.set_demo_mode_override(...)` y comportamiento Prod/Dev.
- **Suite Completa:** Ejecutar `.\test.cmd` tras cada bloque y al finalizar todos los cambios.
