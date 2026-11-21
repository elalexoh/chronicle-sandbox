# Tareas: Cámara Contextual Automática y NPC Cubito en HUB

- **Spec**: `specs/100-contextual-camera-presets/spec.md`
- **Plan**: `specs/100-contextual-camera-presets/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core y Adaptadores
- [x] **T01**: Crear `game/src/core/camera/contextual_camera_core.gd` (`ContextualCameraCore`) con resolución de prioridad (`ACTION` > `PANORAMIC` > `DEFAULT`) y detección de cambio de estado.
- [x] **T02**: Crear `game/src/adapters/npc/godot_npc_interactable.gd` (`GodotNpcInteractable`) `@tool` con modelo `kenney_character.glb`, `Label3D` *billboard* encima del modelo y ciclo de interacción/diálogo.
- [x] **T03**: Actualizar `game/src/adapters/camera/godot_follow_camera_adapter.gd` con `@export var auto_contextual_camera: bool = true` y evaluación automática de grupos `"wyvern_boss"` y `"npc_interactable"`.
- [x] **T04**: Actualizar `game/levels/hub/hub_level.gd` instanciando el NPC Cubito en `_world`.

## Fase 2: Pruebas Unitarias y Cierre
- [x] **T05**: Crear `game/tests/unit/test_contextual_camera.gd` cubriendo `ContextualCameraCore`, aggro/muerte del Wyvern (`PANORAMIC` ↔ `DEFAULT`), interacción con `GodotNpcInteractable` (`ACTION` ↔ `DEFAULT`), `auto_contextual_camera = false` y NPC en `hub_level`.
- [x] **T06**: Ejecutar `.\test.cmd`, marcar Spec 100 como `Completado` y actualizar `docs/contexto_proyecto.md`.
