# Tareas: Parches de Color de Pasto Seco en el Bosque

- **Spec**: `specs/101-dry-grass-patches/spec.md`
- **Plan**: `specs/101-dry-grass-patches/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Núcleo Puro y Presets
- [x] **T01**: Crear `game/src/core/forest/dry_grass_patches_core.gd` (`RefCounted`) con empaquetado seguro de parches (`MAX_PATCHES = 16`), validación de radios/intensidades, evaluación determinista `evaluate_patch_dryness` y cuantización `quantize_dryness`.
- [x] **T02**: Actualizar `game/src/core/forest/forest_colorimetry_core.gd` para incluir `dry_ground_color` y `dry_grass_color` en todos los presets (`noon`, `afternoon`, `golden_hour`, `sunset`).

## Fase 2: Shaders Compartidos y Adaptadores Editor-First
- [x] **T03**: Crear `game/src/shaders/forest/dry_grass_common.gdshaderinc` con uniforms compartidos y `compute_dryness(vec2 world_xz)` (ruido procedural 2D + parches explícitos + cuantización opcional).
- [x] **T04**: Integrar `dry_grass_common.gdshaderinc` en `game/src/shaders/forest/ground_shader.gdshader` y `game/src/shaders/forest/grass_billboard.gdshader` mezclando `dry_ground_color` y `dry_grass_color` antes de los *Target Rings* mágicos.
- [x] **T05**: Crear `game/src/adapters/props/godot_dry_grass_patch_marker.gd` (`@tool`, `Node3D`) con `@export` de radio/intensidad/suavidad, gizmo visual solo en editor y notificación reactiva al nivel.
- [x] **T06**: Actualizar `game/levels/forest/forest_level.gd` para exponer `@export_group("Parches de Pasto Seco")`, sincronizar presets con `ForestColorimetryCore`, recopilar marcadores `GodotDryGrassPatchMarker` y enviar uniforms a suelo y pasto (`_ground`, `_grass_mat`, `_grass_tall_mat`).

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T07**: Crear `game/tests/unit/test_dry_grass_patches.gd` validando `DryGrassPatchesCore` (0 parches, >16 parches, radio inválido, cuantización, evaluación), presets de `ForestColorimetryCore` e integración headless con `ForestLevel` y `GodotDryGrassPatchMarker`.
- [x] **T08**: Ejecutar `.\test.cmd` verificando 100% de tests en verde (sin fugas), pasar checklist de `godot-code-review` y actualizar `docs/contexto_proyecto.md` (Matriz Canónica e historial `101-dry-grass-patches`).
