# Plan Técnico: Controles Completos de Estilo de Follaje por Instancia

- **Spec Asociada**: `specs/161-tree-prop-full-foliage-controls/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
- **Core (`game/src/core/props/tree_canopy_config.gd`)**: Añadir `clamp_light_steps`, `clamp_leaf_bend` y `resolve_style_params`.
- **Adaptador (`game/src/adapters/props/godot_tree_prop.gd`)**: Añadir `@export_group("Estilo de Follaje (Instancia)")` y unificar la resolución de `_instance_leaves_material` cuando `override_canopy_density` o `override_foliage_style` estén activos, actualizando `sync_particle_color()` para leer el material efectivo.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/props/tree_canopy_config.gd` | Modificar | Validación pura de `light_steps` y `leaf_bend_amount` |
| `game/src/adapters/props/godot_tree_prop.gd` | Modificar | Exports `@tool` de estilo y sincronización de partículas |
| `game/tests/unit/test_tree_foliage_style_controls.gd` | Crear | Pruebas de aislamiento, estilo y partículas |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |
