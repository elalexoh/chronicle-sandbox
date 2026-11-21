# Tareas: Sombras de Nubes en Movimiento sobre el Bosque

- **Spec**: `specs/102-cloud-shadows/spec.md`
- **Plan**: `specs/102-cloud-shadows/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo Puro
- [x] **T01**: Crear `game/src/core/environment/cloud_shadow_core.gd` (`RefCounted`) con `resolve_direction_xz` y `step_position_xz` (deriva continua + wrap toroidal + guardas de borde).

## Fase 2: Proyector 3D Editor-First e Integración
- [x] **T02**: Crear `game/src/adapters/props/godot_cloud_shadow_caster.gd` (`@tool`, `Node3D`) con siluetas (`LOBED`, `ELLIPSE`, `DISC`) en `SHADOW_CASTING_SETTING_SHADOWS_ONLY` y gizmo visible solo en el editor.
- [x] **T03**: Actualizar `game/levels/forest/forest_level.gd` con `@export_group("Sombras de Nubes")`, `sync_cloud_shadows()` (`@tool` Live Preview) y `step_cloud_shadows(delta)` en `_process(delta)`.
- [x] **T04**: Añadir 3 instancias iniciales `CloudShadow_1`..`CloudShadow_3` en `game/levels/forest/forest_level.tscn`.

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T05**: Crear `game/tests/unit/test_cloud_shadows.gd` cubriendo `CloudShadowCore`, `GodotCloudShadowCaster` y `ForestLevel`.
- [x] **T06**: Ejecutar `.\test.cmd` verificando tests en verde, pasar checklist de `godot-code-review` y actualizar `docs/contexto_proyecto.md` y `specs/102-cloud-shadows/spec.md`.
