# Tareas: Unificación del Menú START, Controles y Magia entre Mapas

- **Spec**: `specs/20-unified-start-menu-and-controls/spec.md`
- **Plan**: `specs/20-unified-start-menu-and-controls/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Extensión del Core del Menú START
- [x] **T01**: Extender `game/src/core/ui/start_menu_core.gd` para soportar acciones de salida al selector y navegación cíclica de opciones ambientales si aplica.

## Fase 2: Integración de Magia y Target Ring en el Bosque
- [x] **T02**: Integrar `InventoryCore` con consumibles y magicites iniciales (`ensure_starter_consumables_for_testing()`, `ensure_minimum_magicite_for_testing()`), `MagicCasterCore` y visual del Target Ring en `game/levels/forest/forest_level.gd`.
- [x] **T03**: Verificar que el jugador pueda canalizar magias con `(X)` / `Shift`, ciclar con `[RB]` / `[E]` y actualizar el resumen del HUD.

## Fase 3: Integración del Menú START Modal en el Nivel Bosque
- [x] **T04**: Construir la ventana modal del Menú START en `game/levels/forest/forest_level.gd` (Backdrop, Panel, pestañas de Equipamiento, Inventario, Estado y Opciones) con pausa del mundo en `_physics_process`.
- [x] **T05**: Implementar en la pestaña `[Opciones]` del Bosque los selectores para Pixelado, Colorimetría, Viento y botón "Salir al Selector de Escenas".
- [x] **T06**: Añadir la opción "Salir al Selector de Escenas" en la pestaña `[Opciones]` de la Mazmorra Tutorial (`game/src/scenes/main.gd`).

## Fase 4: Pruebas Unitarias y de Integración
- [x] **T07**: Actualizar `game/tests/unit/test_forest_level.gd` incorporando tests de apertura/pausa del Menú START, navegación de pestañas, modificación de opciones y canalización de magia.
- [x] **T08**: Ejecutar la suite completa mediante `.\test.cmd` y verificar que el 100% de las pruebas pasen al 100% en verde (128/128 PASS).

## Fase 5: Documentación y Cierre
- [x] **T09**: Actualizar `docs/contexto_proyecto.md` y marcar la especificación como `Completado`.
