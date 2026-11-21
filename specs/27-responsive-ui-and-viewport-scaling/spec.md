# Especificación: Sistema Global de UI Responsive y Escalado de Viewport

- **ID**: `27-responsive-ui-and-viewport-scaling`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Resolver los problemas de desbordamiento de interfaz en ventanas redimensionadas, resoluciones bajas o pantallas con escalas de visualización altas. Se establece la resolución base canónica del proyecto (`1280x720`) con escalado responsive automático en `project.godot` (`stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`), y se refactorizan los controladores de UI (`SandboxTransitions`, `BootSelector`, `ForestLevel` y `Main`) sustituyendo dimensiones fijas y anchos hardcodeados por anclas relativas (`Anchors`), contenedores dinámicos (`MarginContainer`, `HFlowContainer`), wrapping inteligente de texto (`AUTOWRAP_WORD_SMART`) y márgenes elásticos.

---

## 2. Reglas de Negocio / Arquitectura

- **RN-01 (Viewport Canónico Base en `project.godot`)**:
  - `window/size/viewport_width = 1280`
  - `window/size/viewport_height = 720`
  - `window/stretch/mode = "canvas_items"`
  - `window/stretch/aspect = "expand"`
  - Esto garantiza que en resoluciones mayores a 720p la UI se escale nítidamente y en ventanas con relaciones de aspecto diversas (16:9, 16:10, 21:9 o 4:3) el área visible crezca sin deformar ni cortar elementos.
- **RN-02 (Prohibición de Offsets Horizontales Rígidos)**:
  - Todo panel principal superior o centrado no debe depender de `offset_right = 880.0` o `custom_minimum_size` inflexibles que superen el ancho disponible.
  - Se debe utilizar anclaje superior ancho (`PRESET_TOP_WIDE`) o centrado elástico (`PRESET_CENTER_TOP`) con márgenes laterales y `size_flags_horizontal = SIZE_EXPAND_FILL`.
- **RN-03 (Flujo Dinámico de Botones en Sandboxes y Menús)**:
  - En interfaces con múltiples botones (ej. Sandbox de Transiciones con 6 presets + botón volver), se debe utilizar `HFlowContainer` o wrapping para que, si el ancho de la ventana no acomoda los 7 botones en una línea, se reorganicen fluidamente en una segunda fila sin salirse de la pantalla.
- **RN-04 (Ajuste de Texto / Smart Word Wrapping)**:
  - Todo Label de telemetría, ayuda, subtítulo o descripción de botones debe contar con `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` cuando su contenedor limite el ancho.
- **RN-05 (Compatibilidad Absoluta con Headless y Tests)**:
  - Los 142 tests unitarios existentes deben seguir ejecutándose al 100% en verde con `.\test.cmd`.

---

## 3. Escenarios y Criterios de Aceptación (BDD / Gherkin)

### Escenario 1: Configuración global de escalado en Godot
- **Dado** el archivo de configuración `project.godot`
- **Cuando** se inspecciona la sección `[display]`
- **Entonces** `window/size/viewport_width` es 1280, `window/size/viewport_height` es 720, `window/stretch/mode` es "canvas_items" y `window/stretch/aspect` es "expand".

### Escenario 2: Adaptabilidad del Sandbox de Transiciones
- **Dado** el nodo `SandboxTransitions` en `sandbox_transitions.tscn`
- **Cuando** se visualiza en una ventana estrecha o estándar
- **Entonces** los botones de presets se distribuyen en un contenedor de flujo (`HFlowContainer` o grilla adaptativa) sin desbordar los límites del panel ni de la pantalla.

### Escenario 3: Banner de Mazmorra Tutorial y HUD del Bosque
- **Dado** el nivel `main.tscn` o `forest_level.tscn`
- **Cuando** se abre el juego en cualquier aspecto de ventana
- **Entonces** los paneles informativos respetan márgenes laterales porcentuales/elásticos y el texto no excede los márgenes visibles de la pantalla.

---

## 4. Archivos Afectados
- `game/project.godot`: Configuración de ventana y viewport responsive.
- `game/src/scenes/sandbox_transitions.gd`: Refactor a `HFlowContainer`, anclas dinámicas y autowrap.
- `game/src/scenes/boot_selector.gd`: Revisión de ancho del card y adaptabilidad vertical.
- `game/levels/forest/forest_level.gd`: Anclaje elástico del HUD superior.
- `game/src/scenes/main.gd`: Anclaje elástico del panel de reto de mazmorra.
- `game/tests/unit/test_responsive_ui.gd`: Suite de verificación de márgenes, anclas y resolución base.
