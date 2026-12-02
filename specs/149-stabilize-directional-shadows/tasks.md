# Tareas: Estabilización de Sombras Direccionales

- **Spec**: `specs/149-stabilize-directional-shadows/spec.md`
- **Plan**: `specs/149-stabilize-directional-shadows/plan.md`

## Tareas
- [x] **T01**: Configurar `soft_shadow_filter_quality=2` en `game/project.godot`.
- [x] **T02**: Configurar `DirectionalLight3D` (`directional_shadow_mode = 0`, `directional_shadow_max_distance`, `shadow_bias`, `shadow_normal_bias`) en los 7 niveles jugables (`.tscn`).
- [x] **T03**: Crear `game/tests/unit/test_directional_shadows_stability.gd` auditando `project.godot` y los 7 niveles.
- [x] **T04**: Ejecutar `.\test.cmd` en verde, actualizar `docs/contexto_proyecto.md` y cerrar `feature/149-stabilize-directional-shadows` con `.\gitflow.cmd feature finish`.
