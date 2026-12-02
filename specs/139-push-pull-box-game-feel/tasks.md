# Tareas Atómicas: Rediseño de Mecánica y Game Feel de Cajas Empujables (Push & Pull)

- **Spec**: `specs/139-push-pull-box-game-feel/spec.md`
- **Plan**: `specs/139-push-pull-box-game-feel/plan.md`

## Checklist de Implementación

- [x] **T1 — Refactorizar `PushableBoxCore` (4 ejes, detección de cara, Pull y Snap a Switch)**
  - Archivo: `game/src/core/interaction/pushable_box_core.gd`
  - Implementar `quantize_direction_4way`, `detect_contact_face`, `move_along_axis` (incluyendo validación trasera del jugador para *pull* y detección de `blocked`), `step_switch_snap` y limpieza completa en `reset_to_spawn()`.

- [x] **T2 — Crear `PushBoxInteractionCore` (Máquina de estados Push/Pull 1:1)**
  - Archivo: `game/src/core/interaction/push_box_interaction_core.gd`
  - Implementar estados `IDLE`, `ENGAGING` (`0.18s`), `PUSHING` y `PULLING` con agarre `[X]`, acople de velocidad/desplazamiento 1:1, centrado lateral suave y cancelación si el jugador está en el aire, atacando o canalizando magia.

- [x] **T3 — Añadir estados `STATE_PUSH` y `STATE_PULL` en `CharacterVisualCore` y `CharacterVisualConfig`**
  - Archivos: `game/src/core/character_visual_config.gd`, `game/src/core/character_visual_core.gd`
  - Declarar constantes y permitir transición limpia desde locomoción hacia `PUSH` / `PULL`.

- [x] **T4 — Crear suite de pruebas unitarias `test_push_pull_boxes.gd` y validar `.\test.cmd`**
  - Archivo: `game/tests/unit/test_push_pull_boxes.gd`
  - Cubrir: umbral `0.18s`, 4 ejes cardinales, `[X]` *pull*, bloqueo contra muro frontal/trasero, colisión caja-caja, *snap* magnético en switch y `reset_to_spawn()`. Verificar que `test_bestiary_and_push_boxes.gd` siga pasando.

- [x] **T5 — Mejorar `GodotPushableBox` (`@tool`, partículas de polvo, micro-shake de tope y feedback de snap)**
  - Archivo: `game/src/adapters/interaction/godot_pushable_box.gd`
  - Exponer `@export` de tuning y VFX, añadir `CPUParticles3D` de polvo en la base al deslizar, micro-feedback visual al topar con muro y brillo/clack visual al encajar en `WeightSwitchMarker`.

- [x] **T6 — Crear `GodotPushBoxOrchestrator` e integrar en `GodotLevelGameplayBootstrap` (Scene-Agnostic)**
  - Archivos: `game/src/adapters/interaction/godot_push_box_orchestrator.gd`, `game/src/adapters/level/godot_level_gameplay_bootstrap.gd`, `game/src/adapters/godot_combat_arena_adapter.gd`
  - Descubrir cajas y `WeightSwitchMarker` en cualquier escena, ejecutar `PushBoxInteractionCore` por tick, soportar `reset_all_boxes()` y liberar estado al cambiar de líder.

- [x] **T7 — Integrar acople 1:1 y poses `PUSH`/`PULL` en `GodotPlayerController` y `GodotCharacterVisualAdapter`**
  - Archivos: `game/src/adapters/godot_player_controller.gd`, `game/src/adapters/godot_character_visual_adapter.gd`
  - Aplicar desplazamiento acoplado 1:1 sin rebotes contra el `StaticBody3D` de la caja y reproducir postura/animación de empuje y jale.

- [x] **T8 — Verificación final, Matriz Canónica y `.\test.cmd`**
  - Actualizar `docs/contexto_proyecto.md` (Matriz Canónica), ejecutar `.\test.cmd` completo y confirmar cero regresiones.
