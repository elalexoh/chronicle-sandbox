# Tareas: Gameplay Scene-Agnostic y Portales Editables

- **Spec**: `specs/134-scene-agnostic-gameplay-bootstrap/spec.md`
- **Plan**: `specs/134-scene-agnostic-gameplay-bootstrap/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Fortalecer Bootstrap y Portales Editables
- [x] **T01**: Extender `GodotLevelGameplayBootstrap` (`KEY_P`, atajos cámara `C`/`Z`/`DPAD`, `step_for_player`, `set_has_active_party`, `show_debug_hitbox`).
- [x] **T02**: Convertir `ReturnCrystalPortal` en `@tool` con `@export_group`, setters reactivos y `GodotScreenTransitionAdapter`.

## Fase 2: Migración de Niveles Hub y Sandbox
- [x] **T03**: Limpiar `hub_town_prototype.gd` y `hub_level.gd` delegando 100% al bootstrap.
- [x] **T04**: Migrar `poc_sandbox.gd` a `GodotLevelGameplayBootstrap`.

## Fase 3: Migración de Tutorial, Bosque y Main
- [x] **T05**: Migrar `tutorial_level.gd` a `GodotLevelGameplayBootstrap`.
- [x] **T06**: Migrar `forest_level.gd` a `GodotLevelGameplayBootstrap` (conservando atajos de ambiente).
- [x] **T07**: Migrar `main.gd` a `GodotLevelGameplayBootstrap`.

## Fase 4: Pruebas, Documentación y Cierre Gitflow
- [x] **T08**: Ampliar `test_universal_level_bootstrap.gd` / `test_return_crystal_portal.gd` y verificar `.\test.cmd` completo en verde.
- [x] **T09**: Actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 134-scene-agnostic-gameplay-bootstrap`.
