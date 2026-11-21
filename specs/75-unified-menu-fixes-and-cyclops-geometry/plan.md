# Plan Técnico: Corrección Universal de Menú y Geometría Cyclops Editor-Friendly

- **Spec Asociada**: `specs/75-unified-menu-fixes-and-cyclops-geometry/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución

### A. Corrección de Navegación de 11 Opciones (`StartMenuCore`)
- Por diseño actual, `_active_tab` se inicializaba en `TAB_EQUIPMENT` (tamaño 6), provocando que `set_cursor_index()` hiciese wrap en 6.
- Se configurará por defecto `_active_tab = TAB_OPTIONS` y `_custom_options_count = 11`.
- En `get_tab_item_count(TAB_OPTIONS)`, se asegura que retorne 11 cuando `_custom_options_count` sea 11 (o por defecto si estamos en modo tabla de configuración clásica).

### B. Centrado Simétrico Universal de Menú
- En `TutorialLevel`, `HubLevel` y `AnimationShowroomLevel`:
  - `_config_menu_adapter` (o su panel contenedor) se configura idénticamente con:
    ```gdscript
    anchor_left = 0.5
    anchor_top = 0.5
    anchor_right = 0.5
    anchor_bottom = 0.5
    offset_left = -340.0
    offset_top = -210.0
    offset_right = 340.0
    offset_bottom = 210.0
    grow_horizontal = Control.GROW_DIRECTION_BOTH
    grow_vertical = Control.GROW_DIRECTION_BOTH
    custom_minimum_size = Vector2(680.0, 420.0)
    ```
  - Se erradica el contenedor estrecho de 560 px que empujaba la tabla hacia la derecha.

### C. Erradicación del Bug de Congelamiento en Tutorial
- En `TutorialLevel`, se elimina la dependencia de `step_menu()` en `_physics_process()`.
- Se traslada el procesamiento de navegación de menú a `_unhandled_input(event: InputEvent)` (exactamente como en `HubTownPrototype` y `AnimationShowroomLevel`):
  - Arriba/Abajo: actualiza `set_cursor_index()` y refresca UI.
  - Izquierda/Derecha: invoca `_config_menu_adapter.adjust_current_option(dir)`.
  - Enter / A: invoca `_config_menu_adapter.activate_current_option()`.
  - ESC / Start / B: cierra el menú con `set_start_menu_open(false)` y reanuda físicas sin bloquear el juego.

### D. Geometría Cyclops Editor-Friendly (Prioridad Tutorial)
- En `game/levels/tutorial/stage_01_movement.tscn`:
  - Se sustituyen los marcadores visuales `BoxMesh` nativos de suelo por nodos nativos `CyclopsBlocks` y `CyclopsBlock` con recursos `MeshVectorData` serializados.
  - El diseñador puede abrir la escena `.tscn` en el editor de Godot y disponer de los bloques editables de Cyclops de forma nativa.
  - Se adapta `GodotStageMapReader` y `GodotArenaBuilderAdapter` para detectar y respetar bloques `CyclopsBlocks` en los stages sin sobrescribirlos ni duplicar colisiones.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Fijar `_active_tab = TAB_OPTIONS` y soportar conteo canónico de 11 opciones para navegación sin truncamiento. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Migrar navegación de menú a `_unhandled_input`, centrar panel modal a 680x420 y eliminar bug de freeze. |
| `game/levels/hub/hub_level.gd` | Modificar | Centrar simétricamente el menú a 680x420 px y sincronizar 11 opciones. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Sincronizar inicialización de `StartMenuCore` a `TAB_OPTIONS` y 11 opciones. |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Incorporar bloques Cyclops nativos de suelo y rampa para edición visual directa en el editor 3D. |
| `game/src/adapters/stage_map/godot_stage_map_reader.gd` | Modificar | Reconocer bloques Cyclops (`CyclopsBlocks`) dentro de las escenas de stage. |
| `game/tests/unit/test_unified_menu_fixes_and_cyclops.gd` | Crear | Tests unitarios para navegación 0-10, centrado y no-bloqueo en tutorial. |
| `docs/contexto_proyecto.md` | Modificar | Documentar corrección de menú, centrado y migración a Cyclops. |

## 3. Estrategia de Pruebas
1. Verificar que `StartMenuCore.set_cursor_index(10)` fija el cursor en 10 y no en 0.
2. Verificar que pulsar 11 veces abajo en el menú modal recorre del 0 al 10 y regresa al 0.
3. Verificar que al abrir el menú en `TutorialLevel`, el menú responde a eventos de input sin congelarse.
4. Verificar que las coordenadas de los paneles de menú en `HubLevel`, `TutorialLevel` y `Showroom` están centradas (`anchor = 0.5`, `offset_left = -340`, `offset_right = 340`).
5. Ejecutar la suite completa con `.\test.cmd` (350+ tests pasando).
