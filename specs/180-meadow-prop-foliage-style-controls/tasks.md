# Tareas: Controles de Estilo y Color por Instancia en Props de Prado (`GodotMeadowProp`)

- **Spec**: `specs/180-meadow-prop-foliage-style-controls/spec.md`
- **Plan**: `specs/180-meadow-prop-foliage-style-controls/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Core Puro
- [x] **T01**: Crear `game/src/core/props/meadow_prop_foliage_config.gd` (`MeadowPropFoliageConfig` `RefCounted`) con constantes, clamping y `resolve_params()`.

## Fase 2: Implementación en Adaptador `@tool`
- [x] **T02**: Actualizar `game/src/adapters/props/godot_meadow_prop.gd` para exponer los `@export` de estilo/color/shader por instancia y duplicar el material base de forma aislada cuando `override_foliage_style` está activo.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T03**: Crear `game/tests/unit/test_meadow_prop_foliage_style_controls.gd` cubriendo validación Core, aislamiento de instancia en `bush_green.tscn` (sin mutar `leaves_bush_mat.tres`) y restauración del material por defecto.
- [x] **T04**: Ejecutar `.\test.cmd` para verificar toda la suite en verde y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
