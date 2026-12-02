# Tareas: Paridad Model-First de Durazno en Blender ↔ Godot

- **Spec**: `specs/137-durazno-model-first-blender-parity/spec.md`
- **Plan**: `specs/137-durazno-model-first-blender-parity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Normalización en Blender
- [x] **T01**: Importar `archive/backup_durazno/durazno_lowpoly.glb` y las animaciones (`Durazno_Breathing_Idle.fbx`, `Durazno_Walking.fbx`, `durazno_animations.fbx`) en Blender, unificar escala (`0.68` aplicada -> `1.0`), pies en `Z=0` y guardar `blender/durazno_master.blend`.
- [x] **T02**: Exportar `game/assets/models/characters/durazno/durazno_lowpoly.glb` limpio con todas las animaciones en NLA tracks.

## Fase 2: Limpieza de Parches en GDScript
- [x] **T03**: Actualizar `durazno_model_scale = 1.0` en `CharacterVisualConfig` y `GodotPlayerController`, y simplificar la carga en `GodotCharacterVisualAdapter` para usar los clips nativos de `durazno_lowpoly.glb`.

## Fase 3: Pruebas y Cierre Gitflow
- [x] **T04**: Crear `game/tests/unit/test_durazno_model_first_parity.gd`, ejecutar `.\test.cmd` completo y verificar todos los tests de Durazno.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar con `.\gitflow.cmd feature finish 137-durazno-model-first-blender-parity`.
