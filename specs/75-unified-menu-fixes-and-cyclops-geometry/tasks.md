# Tareas: Corrección Universal de Menú y Geometría Cyclops Editor-Friendly

- **Spec**: `specs/75-unified-menu-fixes-and-cyclops-geometry/spec.md`
- **Plan**: `specs/75-unified-menu-fixes-and-cyclops-geometry/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Lógica Core de Menú (Navegación 11 Opciones)
- [x] **T01**: Configurar en `StartMenuCore` (`start_menu_core.gd`) el valor predeterminado `_active_tab = TAB_OPTIONS` y `_custom_options_count = 11`, garantizando que `get_tab_item_count(TAB_OPTIONS)` soporte las 11 opciones (0 a 10) sin truncamiento en 6.

## Fase 2: Menús Centrados y Desacoplamiento de Input
- [x] **T02**: Actualizar `TutorialLevel` (`tutorial_level.gd`) para manejar la navegación modal exclusivamente en `_unhandled_input()`, desvinculando la entrada del polling de físicas del jugador para erradicar el bug de congelamiento.
- [x] **T03**: Estandarizar las dimensiones y anclajes del menú de configuración en `TutorialLevel`, `HubLevel` y `Showroom` a 680x420 px simétricos (`anchor = 0.5`, `offset_left = -340.0`, `offset_right = 340.0`, `GROW_DIRECTION_BOTH`), corrigiendo la desalineación visual hacia la derecha.
- [x] **T04**: Sincronizar en todos los niveles la apertura del menú con `_start_menu_core.set_active_tab(StartMenuCore.TAB_OPTIONS)` y `_start_menu_core.set_custom_options_count(11)`.

## Fase 3: Geometría Cyclops Editor-Friendly en Tutorial
- [x] **T05**: Integrar nodos nativos `CyclopsBlocks` y `CyclopsBlock` en `stage_01_movement.tscn` en sustitución de las mallas visuales de Godot, habilitando la edición directa por diseñadores en el editor 3D de Godot.
- [x] **T06**: Actualizar `GodotStageMapReader` y `GodotArenaBuilderAdapter` para detectar y respetar bloques `CyclopsBlocks` existentes en la escena sin generar mallas de caja duplicadas.

## Fase 4: Verificación y Documentación
- [x] **T07**: Crear suite de pruebas unitarias `game/tests/unit/test_unified_menu_fixes_and_cyclops.gd` validando la navegación del 0 al 10, centrado visual y ausencia de freeze.
- [x] **T08**: Ejecutar la suite completa con `.\test.cmd` garantizando 100% de tests en verde.
- [x] **T09**: Actualizar `docs/contexto_proyecto.md` y cerrar la Spec 75.
