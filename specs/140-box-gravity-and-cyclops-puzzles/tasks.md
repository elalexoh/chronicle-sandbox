# Tareas Atómicas: Gravedad en Cajas Empujables y Zona de Puzzles Cyclops

- **Spec**: `specs/140-box-gravity-and-cyclops-puzzles/spec.md`
- **Plan**: `specs/140-box-gravity-and-cyclops-puzzles/plan.md`

## Checklist de Implementación

- [x] **T1 — Gravedad determinista 60 Hz en `PushableBoxCore` y liberación en `PushBoxInteractionCore`**
  - Archivos: `game/src/core/interaction/pushable_box_core.gd`, `game/src/core/interaction/push_box_interaction_core.gd`

- [x] **T2 — Pruebas unitarias de gravedad y caída desde `2.0m` en `test_push_pull_boxes.gd`**
  - Archivo: `game/tests/unit/test_push_pull_boxes.gd`

- [x] **T3 — Detección de suelo (`query_support_ground_y`) y visual `CyclopsBlock` en `GodotPushableBox` y `GodotPushBoxOrchestrator`**
  - Archivos: `game/src/adapters/interaction/godot_pushable_box.gd`, `game/src/adapters/interaction/godot_push_box_orchestrator.gd`

- [x] **T4 — Vistas Cyclops proporcionales en zona de puzzles + plataforma `2.0m` con escalones y caja elevada en `poc_sandbox`**
  - Archivos: `game/src/adapters/godot_combat_arena_adapter.gd`, `game/levels/poc_sandbox/poc_sandbox.gd`

- [x] **T5 — Verificación final con `.\test.cmd` y cierre de Spec 140**
  - Actualizar `docs/contexto_proyecto.md`, `spec.md` y ejecutar `.\test.cmd`.
