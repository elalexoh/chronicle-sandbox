# Tareas Atómicas: Auditoría Automatizada Editor-First de Escenarios

- **Spec**: `specs/141-editor-first-scene-audit/spec.md`
- **Plan**: `specs/141-editor-first-scene-audit/plan.md`

## Checklist de Implementación

- [x] **T1 — Crear prueba `test_editor_first_scenes_audit.gd` y ejecutarla para listar violaciones**
  - Archivo: `game/tests/unit/test_editor_first_scenes_audit.gd`

- [x] **T2 — Refactorizar violaciones detectadas en `poc_sandbox`**
  - Archivos: `game/levels/poc_sandbox/poc_sandbox.gd`, `game/levels/poc_sandbox/poc_sandbox.tscn`

- [x] **T3 — Refactorizar violaciones detectadas en `hub_level` y `hub_town_prototype`**
  - Archivos: `game/levels/hub/*`, `game/levels/hub_town_prototype/*`

- [x] **T4 — Refactorizar violaciones detectadas en `forest_level` y `tutorial_level`**
  - Archivos: `game/levels/forest/*`, `game/levels/tutorial/*`

- [x] **T5 — Verificación final con `.\test.cmd` y cierre de Spec 141**
  - Actualizar `docs/contexto_proyecto.md`, `spec.md` y ejecutar `.\test.cmd`.
