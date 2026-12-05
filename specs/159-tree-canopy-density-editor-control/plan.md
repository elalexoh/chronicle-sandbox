# Plan Técnico: Control de Frondosidad de Copa por Instancia en Editor

- **Spec Asociada**: `specs/159-tree-canopy-density-editor-control/spec.md`
- **Fecha**: 2026-12-04

## 1. Arquitectura y Diseño de Solución
- **Core Puro (`game/src/core/props/tree_canopy_config.gd`)**: Clase `RefCounted` `TreeCanopyConfig` que encapsula los límites (`MIN_LEAVES_SCALE = 0.3`, `MAX_LEAVES_SCALE = 2.5`, `MIN_ALPHA_CUTOUT = 0.1`, `MAX_ALPHA_CUTOUT = 0.95`, `DEFAULT_ALPHA_CUTOUT = 0.5`) y resuelve parámetros efectivos.
- **Shader (`game/src/shaders/forest/tree_leaves.gdshader`)**: Exponer `uniform float alpha_cutout : hint_range(0.1, 0.95, 0.01) = 0.5;` y usarlo en `ALPHA_SCISSOR_THRESHOLD = alpha_cutout;`.
- **Adaptador (`game/src/adapters/props/godot_tree_prop.gd`)**: Exponer `@export_group("Frondosidad (Copa)")` con `override_canopy_density`, `canopy_leaves_scale` y `canopy_alpha_cutout`. Al activar `override_canopy_density`, instanciar un duplicado único de `leaves_material` en `_instance_leaves_material` y aplicar ambos uniforms.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/props/tree_canopy_config.gd` | Crear | Validación y clamping puro de densidad de copa |
| `game/src/shaders/forest/tree_leaves.gdshader` | Modificar | Exponer `alpha_cutout` en `ALPHA_SCISSOR_THRESHOLD` |
| `game/src/adapters/props/godot_tree_prop.gd` | Modificar | Exports `@tool` y aislamiento de material por instancia |
| `game/tests/unit/test_tree_canopy_density_controls.gd` | Crear | Pruebas unitarias de core y aislamiento por instancia |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
- `TreeCanopyConfig.resolve_params(override_enabled: bool, scale_val: float, cutout_val: float, base_scale: float, base_cutout: float) -> Dictionary`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- Pruebas unitarias puras sobre `TreeCanopyConfig` (clamping y fallback).
- Pruebas de adaptador sobre `sakura_tree.tscn` y `oak_tree.tscn` verificando aislamiento de `ShaderMaterial` entre dos instancias y no mutación del `.tres` original.
- Ejecución completa de `.\test.cmd`.

## 5. Riesgos y Consideraciones Técnicas
- Si el usuario cambia `leaves_material` en el Inspector mientras `override_canopy_density == true`, `_instance_leaves_material` debe invalidarse y regenerarse desde el nuevo `leaves_material`.
