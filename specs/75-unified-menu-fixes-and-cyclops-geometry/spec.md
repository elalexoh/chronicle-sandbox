# Especificación: Corrección Universal de Menú y Geometría Cyclops Editor-Friendly

- **ID**: `75-unified-menu-fixes-and-cyclops-geometry`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Esta especificación resuelve integralmente las discrepancias críticas de interfaz y la deuda técnica de geometría identificadas por el usuario:
1. **Navegación Completa de Menú**: Corregir la limitación en `StartMenuCore` que impedía navegar por las opciones 6 a 10 (debido a que iniciaba en la pestaña de equipamiento con 6 ítems en lugar de la pestaña de opciones con 11).
2. **Centrado Simétrico Universal**: Estandarizar el diseño, anclajes y dimensiones de la ventana modal de configuración (`GodotClassicConfigMenuAdapter`) en todos los mapas (`Hub`, `Tutorial`, `Forest`, `HubTownPrototype`, `Showroom`), eliminando el contenedor asimétrico de 560 px que desplazaba el menú hacia la derecha y aplicando 680x420 px centrados con `anchor = 0.5` y `grow_horizontal = GROW_DIRECTION_BOTH`.
3. **Resolución de Congelamiento en Tutorial**: Eliminar el bloqueo mutuo en `TutorialLevel` donde la pausa de físicas del jugador (`enable_auto_physics_step(false)`) cortaba el polling de entrada requerido por `step_menu()`, migrando el control de navegación a eventos desacoplados en `_unhandled_input()`.
4. **Geometría Cyclops Editor-Friendly (Prioridad Tutorial)**: Sustituir las mallas nativas procedurales de Godot (`BoxMesh`, `CylinderMesh`) por bloques de Cyclops Level Builder (`CyclopsBlocks` / `CyclopsBlock`) serializados en las escenas para edición directa por Game Designers en el editor 3D.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Navegación 11 Opciones en Menú Modal)**: Al abrir el menú modal de configuración, el cursor debe poder recorrer libremente y en bucle cíclico las 11 opciones (0 a 10). `StartMenuCore` debe inicializarse con `_active_tab = TAB_OPTIONS` y `_custom_options_count = 11` en todos los controladores.
- **RN-02 (Centrado Simétrico 680x420 px)**: La ventana modal de configuración debe presentarse exactamente en el centro de la pantalla en todas las escenas (`TutorialLevel`, `HubLevel`, `ForestLevel`, `HubTownPrototype`, `AnimationShowroomLevel`), con un `StartMenuBackdrop` semi-transparente que cubra la pantalla completa (`PRESET_FULL_RECT`) y la ventana a `anchor = 0.5` con offsets `-340.0` a `+340.0` y `-210.0` a `+210.0` y `GROW_DIRECTION_BOTH`.
- **RN-03 (Desacoplamiento de Input de Menú en Tutorial)**: La navegación modal de menú en `TutorialLevel` debe gestionarse en `_unhandled_input(event: InputEvent)`. Al pausar la física del jugador (`enable_auto_physics_step(false)`), la navegación del menú y el cierre con `[ESC]` o Gamepad `[Start]` / `(B)` debe responder inmediatamente sin depender del polling de `PlayerController`.
- **RN-04 (Geometría Cyclops Editor-Friendly en Tutorial)**: En los mapas de tutorial (`stage_*.tscn`), los suelos y muros deben estar representados mediante bloques Cyclops (`CyclopsBlocks` / `CyclopsBlock`) directamente en la escena `.tscn` con materiales asignados y colisión `StaticBody3D` generada por Cyclops, permitiendo a los diseñadores editar la geometría con las herramientas nativas del plugin en Godot 4.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Navegación Completa por las 11 Opciones
- **Dado** que el jugador abre el menú modal de configuración en cualquier nivel
- **Cuando** presiona la tecla Abajo (`S` o Flecha Abajo o D-Pad Abajo) 10 veces
- **Entonces** el cursor debe desplazarse de la fila 0 hasta la fila 10 ("Volver al Hub") sin detenerse ni saltar prematuramente en la fila 5
- **Y cuando** presiona Abajo una vez más, debe regresar cíclicamente a la fila 0.

### Escenario 2: Centrado Perfecto en Tutorial y Hub
- **Dado** que se abre el menú de configuración en `TutorialLevel` o `HubLevel`
- **Cuando** se inspeccionan las coordenadas del panel
- **Entonces** su posición central relativa a la pantalla debe ser equidistante (`offset_left = -340.0` y `offset_right = 340.0` con `anchor = 0.5`)
- **Y** no debe existir desplazamiento o desborde hacia la derecha.

### Escenario 3: Ausencia de Congelamiento al Abrir Menú en Tutorial
- **Dado** que el jugador se encuentra jugando en el Nivel Tutorial
- **Cuando** presiona `[ESC]` o `[Start]` para abrir el menú
- **Entonces** la física del jugador se congela
- **Y** el jugador puede navegar arriba/abajo y ajustar opciones inmediatamente
- **Y cuando** vuelve a presionar `[ESC]` o `(B)`, el menú se cierra y el jugador recupera el control de movimiento sin bugs.

### Escenario 4: Geometría Cyclops en Tutorial Stages
- **Dado** que un diseñador abre una escena de tutorial (ej. `stage_01_movement.tscn`) en el editor de Godot
- **Cuando** inspecciona la jerarquía del árbol de nodos
- **Entonces** encuentra nodos `CyclopsBlocks` y `CyclopsBlock` como suelo y muros
- **Y** puede manipular los vértices y bloques usando las herramientas de Cyclops Level Builder en la vista 3D.

## 4. Casos Borde y Manejo de Errores
- Si el menú se abre mientras el jugador salta o ataca, las velocidades residuales deben ponerse a cero (`velocity = Vector3.ZERO`) para que no continúe desplazándose mientras el menú está abierto.
- Al alternar entre teclado y gamepad, las leyendas de ayuda del footer deben actualizarse reactivamente.
- La geometría de Cyclops en headless debe ser compatible con la suite de pruebas automatizadas (`GutTestLite`) sin fallos de compilación ni dependencias nulas de renderizado.

## 5. Fuera de Alcance (Out of Scope)
- Rediseño de la lógica de puzzles o enemigos del tutorial (se preserva la lógica de combate, cofres y metas).
