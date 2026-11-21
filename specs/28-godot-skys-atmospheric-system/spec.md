# Especificación Funcional: Sistema de Cielo Atmosférico y Nubes Estilizadas (GodotSkys)

**Feature**: `28-godot-skys-atmospheric-system`  
**Estado**: Completado  
**Tipo**: Feature / Gráficos / Atmósfera / Shaders  

---

## 1. Visión General y Objetivos

Integrar la biblioteca y shaders de cielo estilizado **GodotSkys** junto con los conceptos cinemáticos y de paleta de **Painted Valley** en el motor del proyecto *Clone FFCC*.

El sistema proporciona un cielo dinámico estilizado con nubes volumétricas planas en capas de ruido (`clouds_01.tres` a `clouds_07.tres`), atmósfera con gradientes día/atardecer/noche, respuesta al viento del mundo y presets cromáticos sincronizados con el ciclo de iluminación del proyecto.

### Objetivos Clave:
1. **Dominio Core Desacoplado (`GodotSkyCore`)**: Lógica pura `RefCounted` para el cálculo de mezcla día/noche, velocidad de viento de nubes, densidad, profundidad y presets lumínicos.
2. **Adaptador Visual Reactivo (`GodotSkyAdapter`)**: Nodo `WorldEnvironment` compatible con `@tool` (Live Preview en editor de Godot) que configura automáticamente el material `godot_sky.gdshader` y carga bajo demanda las texturas de nubes.
3. **Escena Sandbox de Calibración (`SandboxSky`)**: Espacio 3D interactivo con rotación de cámara en 360°, selector de presets de iluminación de Painted Valley (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`), ciclado de texturas de nube y ajuste interactivo de densidad.
4. **Acceso Canónico en Selector de Arranque (`BootSelector`)**: Botón interactivo `[ 4 ]` con atajo directo de teclado y navegación por Gamepad D-Pad.
5. **Aislamiento y Clean Architecture**: Cero impacto destructivo en niveles existentes (`main.tscn`, `forest_level.tscn`).

---

## 2. Requerimientos Funcionales

- **RF-01**: `GodotSkyCore` debe permitir definir y modificar la mezcla día/noche en el rango `[-1.0, 1.0]`, densidad de nubes en `[0.0, 2.0]`, índice de nube activa en `[1, 7]` y velocidad de viento como `Vector2`.
- **RF-02**: `GodotSkyCore` debe incluir el método `apply_painted_valley_preset(idx: int)` implementando fielmente los 4 presets de colorimetría:
  - `0 (Noon)`: Día pleno, cielo azul luminoso, nubes blancas de alta visibilidad.
  - `1 (Afternoon)`: Tarde suave, cielo azul templado y nubes tenues.
  - `2 (Golden Hour)`: Hora dorada con horizonte cálido, cielo azul violáceo y nubes anaranjadas.
  - `3 (Sunset)`: Puesta de sol crepuscular con horizonte rojo/naranja intenso y nubes carmesí.
- **RF-03**: `GodotSkyAdapter` debe extender de `WorldEnvironment`, auto-crear un `Environment` con `Environment.BG_SKY`, cargar `res://src/shaders/sky/godot_sky.gdshader` y enlazar las texturas correspondientes en `res://assets/textures/clouds/clouds_01.tres` a `clouds_07.tres`.
- **RF-04**: Todas las propiedades estéticas de `GodotSkyAdapter` deben exponerse en el Inspector de Godot mediante `@export_group` y actualizar inmediatamente los uniformes del shader tanto en juego como en `@tool`.
- **RF-05**: `SandboxSky` (`sandbox_sky.tscn` / `.gd`) debe permitir rotación orbital de cámara 360° mediante arrastre de ratón (`MOUSE_BUTTON_LEFT`), atajos numéricos `[1-4]` para presets, tecla `[C]` para ciclar nubes, y `[D] / [Shift+D]` para calibrar densidad.
- **RF-06**: `BootSelector` debe proveer el botón 4 para cargar `sandbox_sky.tscn` con transición de pantalla y navegación accesible por teclado (`KEY_4`) y gamepad.

---

## 3. Criterios de Aceptación

- [x] `GodotSkyCore` implementado como `RefCounted` con 100% de aislamiento de nodos visuales.
- [x] Texturas de nubes `clouds_01.tres` a `clouds_07.tres` migradas a `res://assets/textures/clouds/`.
- [x] `godot_sky.gdshader` funcional en Godot 4.x sin errores de compilación ni warnings.
- [x] `GodotSkyAdapter` implementa `@tool` y actualiza reactivamente los parámetros del shader.
- [x] `sandbox_sky.tscn` instanciable y controlable con teclado, ratón y responsive UI.
- [x] `boot_selector.gd` contiene el botón 4 y conecta la escena limpiamente.
- [x] Suite de pruebas automatizadas en `test_godot_sky.gd` con todas las aserciones pasando al 100%.
- [x] Cero regresiones en la suite general (`.\test.cmd` 145+ tests pasando).
