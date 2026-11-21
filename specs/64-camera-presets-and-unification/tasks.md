# Tareas: Sistema Universal de Presets de Cámara y Unificación de Escenas

- **Spec**: `specs/64-camera-presets-and-unification/spec.md`
- **Plan**: `specs/64-camera-presets-and-unification/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Preparación, Contratos y Core Config

- [x] **T01**: Implementar `FollowCameraConfig` en `game/src/core/camera/follow_camera_config.gd` con enum agnóstico `Preset { DEFAULT, PANORAMIC, ACTION, CUSTOM }`, propiedades de encuadre/inercia y constructores de fábrica canónicos (`create_default`, `create_panoramic`, `create_action`, `for_preset`).
- [x] **T02**: Actualizar `FollowCameraCore` en `game/src/core/camera/follow_camera_core.gd` para admitir `apply_config()`, `get_config()`, transiciones suaves de distancia/FOV y preservación de retrocompatibilidad.
- [x] **T03**: Implementar suite de pruebas unitarias en `game/tests/unit/test_follow_camera_config.gd` validando valores canónicos de presets, clonación, serialización y cálculo de offsets con `.\test.cmd`.

---

## Fase 2: Adaptador Reutilizable y Menú de Opciones

- [x] **T04**: Implementar el adaptador universal `GodotFollowCameraAdapter` en `game/src/adapters/camera/godot_follow_camera_adapter.gd` en modo `@tool`, encapsulando `Camera3D`, enlace con `FollowCameraCore`, `@export` organizados para el Inspector y métodos `step()` y `snap_to_target()`.
- [x] **T05**: Implementar suite de pruebas unitarias en `game/tests/unit/test_follow_camera_adapter.gd` validando ciclo de vida, seguimiento inercial, cambios de preset en caliente y tolerancia ante target nulo.
- [x] **T06**: Actualizar `StartMenuCore` (`game/src/core/ui/start_menu_core.gd`) y `GodotClassicConfigMenuAdapter` (`game/src/adapters/ui/godot_classic_config_menu_adapter.gd`) para incluir la selección de tipo de cámara en la pestaña `[Opciones]`.

---

## Fase 3: Unificación de Escenas y Cierre

- [x] **T07**: Unificar `game/levels/forest/forest_level.gd`, eliminando el offset estático hardcodeado, integrando el adaptador universal de cámara con preset `DEFAULT` por defecto y exponiendo el selector en el Inspector.
- [x] **T08**: Unificar `game/levels/inicio/inicio_level.gd` y `game/src/scenes/main.gd` con el adaptador/configuración universal bajo el estándar `DEFAULT`.
- [x] **T09**: Ejecutar la suite completa de pruebas unitarias con `.\test.cmd` (mínimo 296 pruebas pasando al 100% en verde), auditar `git status` y actualizar la Matriz Canónica y registro de Spec 64 en `docs/contexto_proyecto.md`.
