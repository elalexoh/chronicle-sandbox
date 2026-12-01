# Tareas: Remapeo Dinámico de Pistas y Esqueleto para Durazno (FBX Blender)

- **Spec**: `specs/100-durazno-fbx-skeleton-track-remapping/spec.md`
- **Plan**: `specs/100-durazno-fbx-skeleton-track-remapping/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Core Puro
- [x] **T01**: Crear `game/src/core/visual/skeleton_track_remap_core.gd` (`RefCounted`) con `resolve_target_bone_name` y `build_remapped_track_path` cubriendo RN-01 y RN-02.

## Fase 2: Integración en Adaptador Godot
- [x] **T02**: Actualizar `game/src/adapters/godot_character_visual_adapter.gd` en `_load_external_animations_if_present()` para detectar clips `Walk` exportados desde Blender (RN-03).
- [x] **T03**: Actualizar `game/src/adapters/godot_character_visual_adapter.gd` en `_inject_cloned_animation()` para remapear pistas de Durazno usando `SkeletonTrackRemapCore` (RN-01, RN-02, RN-04).

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T04**: Crear `game/tests/unit/test_durazno_skeleton_track_remapping.gd` con tests unitarios puros y de integración sobre `Durazno_Walking.fbx`.
- [x] **T05**: Ejecutar `.\test.cmd` completo en verde y verificar en los logs que desaparecen los warnings de `Durazno_Idle` (`couldn't resolve track: 'Skeleton3D:mixamorig_Hips'`).
- [x] **T06**: Actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
