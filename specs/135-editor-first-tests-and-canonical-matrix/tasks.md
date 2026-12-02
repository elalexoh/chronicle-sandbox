# Tareas: Editor-First (@tool/@export), Tests Faltantes y Matriz Canónica

- **Spec**: `specs/135-editor-first-tests-and-canonical-matrix/spec.md`
- **Plan**: `specs/135-editor-first-tests-and-canonical-matrix/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Editor-First (`@tool` / `@export_group`)
- [x] **T01**: Re-exponer `@export_group("Shader Painterly (Durazno)")` en `GodotPlayerController` y propagar a `_visual_adapter`.
- [x] **T02**: Añadir `@tool` y `@export_group` en `GodotMagicSystemOrchestrator`, `RetroVFXSprite3D`, `GodotPartyOrchestrator` y `GodotWyvernProjectile`.

## Fase 2: Cobertura de Pruebas Faltantes
- [x] **T03**: Crear `game/tests/unit/test_adapter_coverage_and_editor_exports.gd` cubriendo `GodotWyvernProjectile`, `GodotClockAdapter`, `GodotDialogueFloatingUI`, `GodotStageLoader`, `FoliageChunkData` y propagación Painterly.
- [x] **T04**: Ejecutar `.\test.cmd` y verificar que toda la suite pase en verde.

## Fase 3: Matriz Canónica y Cierre Gitflow
- [x] **T05**: Actualizar `docs/contexto_proyecto.md` con los 16 archivos faltantes de `core/` y corregir las rutas desincronizadas.
- [x] **T06**: Marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 135-editor-first-tests-and-canonical-matrix`.
