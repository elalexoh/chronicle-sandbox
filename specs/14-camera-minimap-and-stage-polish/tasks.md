# Tareas: Ajuste de Cámara Dinámica NDS, Orientación de Minimapa y Altura de Muros

- **Spec**: `specs/14-camera-minimap-and-stage-polish/spec.md`
- **Plan**: `specs/14-camera-minimap-and-stage-polish/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Preparación y Dominio Puro
- [x] **T01**: Crear clase pura `MinimapCore` (`game/src/core/ui/minimap_core.gd`) como `RefCounted` con cálculo de orientación de diamante, proyección normalizada de coordenadas y alineación Norte/Sur/Este/Oeste.

## Fase 2: Implementación Core y Adaptadores
- [x] **T02**: Modificar `FollowCameraCore` (`game/src/core/camera/follow_camera_core.gd`) implementando amortiguación desacoplada ($X/Z$ vs $Y$) para inercia sutil (*human-like delay*) y elevación reactiva a la altura del personaje.
- [x] **T03**: Actualizar `WallMarker` (`game/src/adapters/stage_map/markers/wall_marker.gd`), UV de textura en `godot_arena_builder_adapter.gd` y elevar muros perimetrales de `game/levels/tutorial/stage_01_movement.tscn` a `5.5m`.
- [x] **T04**: Conectar `MinimapCore` y la cámara dinámica en `game/src/scenes/main.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Implementar `test_minimap_core.gd` y ampliar `test_follow_camera.gd` para verificar RN-01 a RN-04.
- [x] **T06**: Ejecutar suite completa con `.\test.cmd` (cero fallos, cero regresiones) y actualizar `docs/contexto_proyecto.md`.
