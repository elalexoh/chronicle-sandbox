# Spec 67: Hub como Escena Principal, Portal de Retorno de Cristal y Pulido de Navegación

## 1. Contexto y Objetivos
El juego ha migrado de una arquitectura basada en un menú selector 2D (`BootSelector`) a un entorno 3D central (`Central Hub`).
Esta especificación consolida:
1. El Hub (`res://levels/hub/hub_level.tscn`) como la escena principal de arranque en `project.godot`.
2. Navegación fluida y dinámica de botones en `BootSelector` por gamepad/teclado para cualquier cantidad de opciones sin índices fijos ni hardcodeos.
3. Unificación del Portal de Retorno de Cristal (`ReturnCrystalPortal`) presente en todos los niveles (Tutorial, Bosque, Zona Prototipo, Showroom) para permitir volver al Hub con interacción o contacto de área.
4. Restauración de las transiciones visuales retro (`ScreenTransitionCore.Preset.DIAMOND_WIPE`) en cambios de etapa (stages) y al cambiar de escena.
5. Erradicación del congelamiento de movimiento de avatares (Durazno y demás modelos) en la Mazmorra Tutorial activando `auto_physics_step`.
6. Renombramiento canónico de la zona Cyclops a "Zona Prototipo".

## 2. Requerimientos Funcionales
- **RF-01 (Boot directo al Hub)**: `project.godot` define `run/main_scene="res://levels/hub/hub_level.tscn"`.
- **RF-02 (Navegación dinámica en BootSelector)**: La selección de botones por gamepad no usa un módulo fijo (4) sino la longitud de `_nav_buttons` (`posmod(index, _nav_buttons.size())`), permitiendo navegar a todos los botones.
- **RF-03 (Portal de Retorno de Cristal Reutilizable)**: Componente `ReturnCrystalPortal` (`res://src/adapters/level/return_crystal_portal.gd`) con un arco luminoso, cristal flotante con rotación y oscilación senoidal KaTeX, etiqueta 3D billboard "REGRESAR AL HUB" y detección `Area3D` con señal `return_requested`.
- **RF-04 (Retorno al Hub en todos los mapas)**:
  - En `TutorialLevel`: Portal de cristal en la entrada sur y soporte de interacción con el cristal `ChronicleProp` para volver al Hub.
  - En `ForestLevel`: Portal de cristal en el claro sur (`Vector3(0, 0, 10)`) e interacción con el cristal para regresar al Hub.
  - En `InicioLevel` (Zona Prototipo): Portal de cristal en `Vector3(0, 0, 7.5)` y renombramiento de etiquetas a "ZONA PROTOTIPO".
  - En `AnimationShowroomLevel`: Portal de cristal y botón [ESC] / Return para volver al Hub.
- **RF-05 (Restauración de Transiciones de Stage)**: En `TutorialLevel`, el cambio de etapa ejecuta `_screen_transition.transition_action(do_stage_swap, ScreenTransitionCore.Preset.DIAMOND_WIPE)`.
- **RF-06 (Movimiento Desbloqueado en Tutorial)**: En `TutorialLevel`, se invoca `player.enable_auto_physics_step(true)` y se garantiza la actualización de físicas para todos los avatares (incluyendo Durazno).

## 3. Criterios de Aceptación
- La suite completa de pruebas unitarias pasa al 100% verde (`.\test.cmd`).
- No existen errores ni llamadas a métodos inexistentes en la consola de Godot en modo headless.
