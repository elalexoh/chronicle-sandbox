# Tareas: Importación de Animaciones Híbridas de Durazno desde Blender a Godot

- **Spec**: `specs/102-durazno-blender-animations-import/spec.md`
- **Plan**: `specs/102-durazno-blender-animations-import/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Exportación desde Blender
- [x] **T01**: Exportar las 13 Actions de Durazno desde Blender a `game/assets/models/characters/durazno/durazno_animations.fbx`.

## Fase 2: Integración en Godot
- [x] **T02**: Añadir `durazno_animations_path` y `get_durazno_animations_path()` en `game/src/core/character_visual_config.gd`.
- [x] **T03**: Fusionar clips de `durazno_animations.fbx`, actualizar `_resolve_clip_name` / `_has_native_attack_anim` y mantener seguimiento de `mixamorig_RightHand` + VFX en `game/src/adapters/godot_character_visual_adapter.gd`.

## Fase 3: Pruebas y Cierre
- [x] **T04**: Crear `game/tests/unit/test_durazno_blender_animations_import.gd` cubriendo RN-01..RN-04.
- [x] **T05**: Ejecutar `.\test.cmd`, actualizar `docs/contexto_proyecto.md` y marcar `spec.md` como Completado.
