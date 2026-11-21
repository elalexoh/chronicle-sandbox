# Tareas: HUB Central 3D, Extracción Canónica de Tutorial y Unificación Universal de Cámara

- **Spec**: `specs/66-central-hub-and-tutorial-extraction/spec.md`
- **Plan**: `specs/66-central-hub-and-tutorial-extraction/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Core de Sesión y Blindaje de Perspectiva Universal de Cámara

- [x] **T01**: Implementar `PlayerSessionCore` en `game/src/core/player/player_session_core.gd` con catálogo de modelos, gestión de modelo activo y suite de pruebas unitarias en `game/tests/unit/test_player_session_core.gd`.
- [x] **T02**: Actualizar `GodotFollowCameraAdapter` (`game/src/adapters/camera/godot_follow_camera_adapter.gd`) forzando `camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE`, y purgar `projection = 1` y `size = 12.0` de `game/levels/forest/forest_level.tscn`.

---

## Fase 2: Extracción Canónica de la Mazmorra Tutorial

- [x] **T03**: Crear `game/levels/tutorial/tutorial_level.tscn` y `tutorial_level.gd` integrando la orquestación de los 5 stages modulares con `SubViewportContainer`, sincronización con `PlayerSessionCore` y `GodotFollowCameraAdapter`, manteniendo `game/src/scenes/main.gd` como puente de compatibilidad.

---

## Fase 3: Construcción del HUB Central 3D y Portales de Viaje

- [x] **T04**: Crear `game/levels/hub/hub_level.tscn` y `hub_level.gd` con suelo, iluminación, `SubViewportContainer`, `GodotFollowCameraAdapter`, pedestal interactivo para ciclar modelos 3D y 4 portales de viaje (Tutorial, Bosque, Inicio, Showroom).
- [x] **T05**: Implementar suite de pruebas unitarias en `game/tests/unit/test_central_hub_level.gd` y conectar el HUB Central como acceso destacado en `game/src/scenes/boot_selector.gd`.

---

## Fase 4: Verificación Integral y Cierre

- [x] **T06**: Ejecutar suite completa con `.\test.cmd` (mínimo 315+ pruebas en verde), auditar paridad de zoom 1:1, actualizar Matriz Canónica y registrar Spec 66 en `docs/contexto_proyecto.md`.
