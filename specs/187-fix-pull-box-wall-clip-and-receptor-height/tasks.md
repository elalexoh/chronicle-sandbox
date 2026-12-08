# Tareas: Bloqueo de Paredes al Jalar Cajas y Límite Vertical de Receptor (`187-fix-pull-box-wall-clip-and-receptor-height`)

- [x] **T-01**: Actualizar `PushableBoxCore` y `PushBoxInteractionCore` para soportar `player_world_blocker_fn` en `_player_blocked_behind` al jalar (`STATE_PULLING`).
- [x] **T-02**: Implementar `is_player_position_blocked` en `GodotPushableBox` y conectarlo desde `GodotPushBoxOrchestrator`.
- [x] **T-03**: Añadir `max_vertical_dist: float = 1.25` configurable en `ElementalReceptorCore` y expuesto con `@export` en `GodotElementalReceptor`, y limitar `ring_max_step_height = 0.75` en `GodotMagicVisualAdapter` para que el Target Ring no escale repisas de `2.0u` desde el suelo o bloques de `1u`.
- [x] **T-04**: Añadir pruebas unitarias en `test_push_pull_boxes.gd` y `test_elemental_puzzles_and_graph.gd` (y actualizar aserción en `test_poc_dungeon_stages.gd`).
- [x] **T-05**: Ejecutar `.\test.cmd` y verificar 0 fallos.
