# Tareas: Escena de Crónica Mística Editor-Friendly (.tscn)

- **ID**: `specs/38-editor-friendly-chronicle-prop-scene`
- **Estado**: Completado

- [x] **T1: Crear la escena empaquetada `chronicle_prop.tscn`**:
  - Crear `game/src/scenes/props/chronicle_prop.tscn` con script `GodotChronicleProp`.
- [x] **T2: Integrar `chronicle_prop.tscn` en `forest_level.tscn`**:
  - Añadir la instancia de `chronicle_prop.tscn` bajo `World` en `forest_level.tscn` en la posición del claro (`Vector3(3.5, 0.0, 3.0)` o donde el diseñador la coloque).
- [x] **T3: Refactorizar `forest_level.gd` para usar el nodo de escena**:
  - Exponer `@export var chronicle_prop_node: GodotChronicleProp` o enlazar `_world.get_node_or_null("ChronicleProp")`.
  - Suprimir la creación dinámica por código `GodotChronicleProp.new()`.
- [x] **T4: Crear suite de pruebas unitarias `test_chronicle_prop_scene.gd`**:
  - Verificar carga de `.tscn`, jerarquía de nodos, y resolución en `ForestLevel`.
  - Ejecutar `.\test.cmd` y validar que todo el proyecto pase en verde (197/197 exitosos).
- [x] **T5: Actualizar documentación**:
  - Actualizar `docs/contexto_proyecto.md` con la nueva escena y arquitectura editor-friendly.
