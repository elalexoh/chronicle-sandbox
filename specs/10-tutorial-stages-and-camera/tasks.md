# Tareas: Mazmorra Tutorial por Stages con Retos, Puertas y Cámara Auténtica NDS (`10-tutorial-stages-and-camera`)

- **Spec**: `specs/10-tutorial-stages-and-camera/spec.md`
- **Plan**: `specs/10-tutorial-stages-and-camera/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Cámara Auténtica NDS y Director de Stages Core
- [x] **T01**: Actualizar `FollowCameraCore` (`offset = (0, 7.6, 6.4)`, `fov = 34.0`) y crear `TutorialStageDirectorCore` (`game/src/core/arena/tutorial_stage_director_core.gd`) con la lógica de retos y transiciones de los 5 Stages.

## Fase 2: Configuración de Sala por Stage y Adaptadores 3D
- [x] **T02**: Actualizar `ArenaLayoutConfig`, `GodotCombatArenaAdapter` y `main.gd` para cargar cada Stage en su propia habitación con Reja Norte bloqueada/abierta según el reto y mostrar el objetivo en el HUD.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T03**: Crear `game/tests/unit/test_tutorial_stages.gd`, actualizar `test_follow_camera.gd` y verificar toda la suite con `.\test.cmd`.
- [x] **T04**: Auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` y `specs/10-tutorial-stages-and-camera/spec.md` como Completado.
