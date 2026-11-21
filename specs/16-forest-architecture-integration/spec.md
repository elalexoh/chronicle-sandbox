# Especificación: Integración Arquitectural del Nivel Bosque

- **ID**: `16-forest-architecture-integration`
- **Estado**: Completado
- **Fecha**: 2026-11-12

## 1. Objetivo y Resumen
El proyecto posee dos entornos diferenciados por propósito:
1. **Mazmorra Tutorial (`main.tscn`)**: Centrada en la validación y pulido de mecánicas de juego (combate cuerpo a cuerpo, combos, magias con target ring, levantamiento de objetos/enemigos, cofres, drops de loot y progresión de stages).
2. **Bosque (`forest_level.tscn`)**: Centrado en la dirección de arte 3D estilo Nintendo DS y shader de vegetación interactiva (copas de árboles con curvatura y viento, hierba multimesh, flores, rocas, partículas de hojas, detección de bordes mediante compositor y render retro a baja resolución).

El objetivo de esta especificación es integrar el Bosque dentro de la arquitectura formal y limpia del proyecto, erradicando carpetas heredadas temporales (`game/vegetation_reference/`), ubicando sus recursos en las carpetas canónicas (`assets/models/forest/`, `assets/textures/forest/`, `assets/materials/forest/`, `src/shaders/forest/`, `levels/forest/`), conectando el `GodotPlayerController` y `FollowCamera` estándar y fijando la escala de resolución retro del bosque por defecto en factor **2** (`stretch_shrink = 2`). Todo ello preservando el menú selector inicial (`boot_selector.tscn`) para alternar libremente entre ambos mundos.

---

## 2. Reglas de Negocio / Requerimientos de Arquitectura

- **RN-01 (Estructura de Directorios Canónica)**:
  - Los modelos, texturas, shaders y materiales de la carpeta `game/vegetation_reference/` deben ser migrados a:
    - `game/assets/models/forest/`: Mallas y escenas GLB (`tree.glb`, `tree3.glb`, `rock2.glb`, `*.res`).
    - `game/assets/textures/forest/`: Texturas PNG (`leaf_alpha.png`, `leaf_particle.png`, `rock_color.png`, `tree_bark.png`).
    - `game/assets/materials/forest/`: Materiales `.tres` (`grass.tres`, `grassTall.tres`, `flower.tres`, `leaves_mat.tres`).
    - `game/src/shaders/forest/`: Shaders `.gdshader` y `.glsl` (`ground_shader.gdshader`, `tree_leaves.gdshader`, `trunk_shader.gdshader`, `edge_detection_shader.glsl`, `edge_detection_compositor.gd`).
  - La carpeta `game/vegetation_reference/` debe ser eliminada por completo tras la migración.

- **RN-02 (Escena del Bosque Canónica)**:
  - La nueva escena vivirá en `game/levels/forest/forest_level.tscn`, controlada por `game/levels/forest/forest_level.gd`.
  - Debe contener la geometría del bosque completa: suelo, 10.000 briznas de hierba multimesh, hierba alta, flores, árboles de diferentes tipos, rocas, partículas de hojas cayendo, iluminación direccional y entorno con compositor de bordes.
  - No debe presentar el bug de texturas blancas/planas: todos los materiales deben apuntar a sus recursos correspondientes en `assets/` y texturas reales (no a cachés locales de `.godot/imported/`).

- **RN-03 (Player y Cámara Estandarizados)**:
  - El bosque instanciará al protagonista utilizando el `GodotPlayerController` (`res://src/adapters/godot_player_controller.gd`) y la cámara de seguimiento `FollowCamera` del proyecto, garantizando que el personaje posea el mismo movimiento a 60 Hz en aritmética FX32, animación a 15 FPS stepped, sombra circular proyectada y capacidades de combate que en la mazmorra.

- **RN-04 (Escalas de Resolución Diferenciadas y Ajuste en Vivo)**:
  - El bosque (`forest_level.tscn`) tendrá por defecto escala de resolución **2x** (`stretch_shrink = 2`), logrando el look pixel art 3D suave requerido por el usuario.
  - El tutorial (`main.tscn`) mantendrá su escala actual por defecto de **1x** (`stretch_shrink = 1` / nativa), pero incorporará la misma capacidad de ajuste en tiempo real y el mismo sistema de `SubViewportContainer`.
  - Ambos mapas contarán con:
    - Teclas `1` a `6` o teclas `+`/`-`: modifican `stretch_shrink` entre 1x, 2x, 3x, 4x, 6x y 8x dinámicamente.
    - Tecla `[TAB]`: oculta/muestra el HUD de depuración con la escala actual y FPS.
    - Tecla `[ESCAPE]`: regresa al selector de arranque (`boot_selector.tscn`).

- **RN-05 (Selector de Arranque y Navegación)**:
  - `res://src/scenes/boot_selector.tscn` permanece como `run/main_scene` en `project.godot`.
  - Opción 1: "1. Tutorial Dungeon (Gameplay Mechanics)" -> Carga `res://src/scenes/main.tscn`.
  - Opción 2: "2. Forest Showcase (Art & Shaders)" -> Carga `res://levels/forest/forest_level.tscn`.
  - Desde cualquiera de los dos niveles se podrá volver al menú de selección (o mediante `[ESC]` / botón de menú).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga limpia del Bosque con arquitectura canónica
- **Dado** que el juego se inicia en `boot_selector.tscn`
- **Cuando** el usuario selecciona la opción "Forest Showcase"
- **Entonces** se carga la escena `res://levels/forest/forest_level.tscn`
- **Y** todos los árboles, hierba, flores y rocas se visualizan con sus texturas y shaders correspondientes sin texturas blancas planas
- **Y** no existe ninguna referencia a `res://vegetation_reference/`.

### Escenario 2: Control de personaje en el Bosque
- **Dado** que el jugador se encuentra en `forest_level.tscn`
- **Cuando** opera el stick o cruceta direccional o botones de acción
- **Entonces** el personaje responde con el `GodotPlayerController` estándar, con movimiento 8-dir en punto fijo FX32, animación a 15 FPS stepped y colisiones con el suelo.

### Escenario 3: Escala de resolución por defecto en 2
- **Dado** que la escena del bosque se carga por primera vez
- **Cuando** se inspecciona el `SubViewportContainer`
- **Entonces** su propiedad `stretch_shrink` es igual a `2`
- **Y** el texto del HUD muestra "Pixel Scale: 2x".

### Escenario 4: Suite de pruebas automatizadas
- **Dado** el conjunto completo de tests en `game/tests/`
- **Cuando** se ejecuta `.\test.cmd` en la consola
- **Entonces** todos los tests pasan al 100% (incluyendo los nuevos tests que validan la escena del bosque en su nueva ubicación).

---

## 4. Casos Borde y Manejo de Errores
- **Recursos huérfanos o rutas desactualizadas en .tscn**: Al mover archivos de `vegetation_reference/` a `assets/`, los `ext_resource` de `forest_level.tscn` y los materiales `.tres` deben actualizarse meticulosamente para evitar referencias rotas a rutas antiguas.
- **Detección de bordes (Compositor / GLSL Shader)**: La ruta de `edge_detection_shader.glsl` dentro de `edge_detection_compositor.gd` debe actualizarse a `res://src/shaders/forest/edge_detection_shader.glsl`.

---

## 5. Fuera de Alcance (Out of Scope)
- No se mezclarán mecánicas de la mazmorra con la escena del bosque en esta fase (los enemigos de la mazmorra no se colocarán en el bosque hasta que se planifique formalmente el contenido del nivel de bosque).
- No se modifica la escena de la mazmorra de tutorial (`main.tscn`).
