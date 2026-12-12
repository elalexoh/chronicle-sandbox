# Tareas: Limpieza de Animaciones de Durazno e Integración de Clips Futuros

- **Spec**: `specs/205-durazno-animation-cleanup-and-future-clips/spec.md`
- **Plan**: `specs/205-durazno-animation-cleanup-and-future-clips/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación Gitflow y Limpieza en Blender
- [x] **T01**: Resolver estado del working tree en `development` y crear rama `feature/205-durazno-animation-cleanup-and-future-clips` con `.\gitflow.cmd feature start 205-durazno-animation-cleanup-and-future-clips`.
- [x] **T02**: Purgar `Durazno_Idle_Pack` de `blender/durazno_master.blend` y re-exportar `game/assets/models/characters/durazno/durazno_lowpoly.glb` limpio (16 clips); unificar `blender/durazno_animations.blend` eliminando Propuesta A (`Armature_PropA_Ref`, `*_PropA_Ref`, `PropA_*`, `DD_*`) y borrar los `.blend` duplicados (`durazno_daggers_*.blend*`).

## Fase 2: Limpieza de Assets y Referencias en Godot
- [x] **T03**: Redirigir referencias residuales de `Durazno_Walking.fbx` en `forest_level.gd`, `animation_showroom_level.gd`, `animation_showroom_level.tscn` y `CharacterVisualConfig` hacia `durazno_lowpoly.glb`; eliminar obsoletos en `game/assets/models/characters/durazno/` conservando intactos `archive/backup_durazno/`, `durazno_lowpoly.glb`, `durazno_animations.fbx` y `durazno_combo_v2.glb`.

## Fase 3: Implementación Core y Adaptadores (5 Clips Integrados)
- [x] **T04**: Extender `CharacterVisualConfig`, `CharacterVisualCore` y `MagicCasterCore` con `STATE_CAST_RELEASE`, `STATE_CARRY_IDLE`, `STATE_LIFT_THROW`, `STATE_HURT`, `STATE_DEATH`, sus temporizadores puros y `consume_cast_release_trigger()`.
- [x] **T05**: Integrar la resolución y reproducción de los 5 clips en `GodotCharacterVisualAdapter` y conectarlos desde `GodotPlayerController` y `GodotPuzzleOrchestrator`.

## Fase 4: Pruebas Unitarias, Documentación y Cierre
- [x] **T06**: Crear `game/tests/unit/test_durazno_animations_integration.gd` validando limpieza, integridad de backups, estados en `CharacterVisualCore` (con Fakes), trigger en `MagicCasterCore` y resolución en `GodotCharacterVisualAdapter`.
- [x] **T07**: Ejecutar `.\test.cmd` completo en verde, actualizar `docs/contexto_proyecto.md`, marcar `spec.md`/`tasks.md` completados y cerrar rama con `.\gitflow.cmd feature finish 205-durazno-animation-cleanup-and-future-clips`.
