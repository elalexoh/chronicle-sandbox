# Tareas: Control de Frondosidad de Copa por Instancia en Editor

- **Spec**: `specs/159-tree-canopy-density-editor-control/spec.md`
- **Plan**: `specs/159-tree-canopy-density-editor-control/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core y Shader
- [x] **T01**: Crear `game/src/core/props/tree_canopy_config.gd` con clamping y resolución pura de parámetros.
- [x] **T02**: Añadir `uniform float alpha_cutout` en `game/src/shaders/forest/tree_leaves.gdshader`.

## Fase 2: Adaptador `GodotTreeProp`
- [x] **T03**: Exponer `@export_group("Frondosidad (Copa)")` en `game/src/adapters/props/godot_tree_prop.gd` con duplicado de material por instancia y Live Preview `@tool`.

## Fase 3: Pruebas y Documentación
- [x] **T04**: Crear `game/tests/unit/test_tree_canopy_density_controls.gd` y ejecutar `.\test.cmd`.
- [x] **T05**: Actualizar `docs/contexto_proyecto.md`.
