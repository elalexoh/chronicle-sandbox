# Tareas: Sala de Pruebas Toon Hatching Shader (Blanco y Negro)

- **ID**: `84-toon-hatching-shader-sandbox`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/84-toon-hatching-shader-sandbox/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/84-toon-hatching-shader-sandbox/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Implementar `ToonHatchingSandboxCore` (`game/src/core/shaders/toon_hatching_sandbox_core.gd`)**
  - [x] Lógica de rotación del cubo con Stick Izquierdo y órbita esférica de la luz con Stick Derecho.
  - [x] Deadzone, límites de pitch (`[-85°, +85°]`), cálculo de `get_light_position()` y `reset()`.

- [x] **T2. Implementar `toon_hatching.gdshader` (`game/assets/shaders/toon_hatching.gdshader`)**
  - [x] Mapeo triplanar en espacio local/mundo.
  - [x] Cuantización Toon por bandas (`cuts`, `wrap`, `steepness`, `use_attenuation`).
  - [x] Patrón de hatching y cross-hatching en blanco y negro por nivel de sombra + soporte opcional para `hatch_texture`.
  - [x] Soporte para rim lighting y specular.

- [x] **T3. Crear Escena y Adaptador Editor-Friendly (`sandbox_toon_hatching.gd` y `sandbox_toon_hatching.tscn`)**
  - [x] Implementar `@tool` `ToonHatchingSandbox` con todas las propiedades `@export` agrupadas y sincronización en vivo con el `ShaderMaterial`.
  - [x] Lectura de Gamepad (Stick Izquierdo para cubo, Stick Derecho para luz) y Teclado (`WASD` para cubo, `Flechas` para luz, `R` para reset, `ESC` para volver al selector/hub).
  - [x] Construir `game/src/scenes/sandbox_toon_hatching.tscn` únicamente con `HatchingCube`, `LightRig` (`DirectionalLight3D` + `LightIndicator`), `Camera3D`, `WorldEnvironment` y `HUDLayer`.

- [x] **T4. Integrar Accesos en `BootSelector` y `CentralHubLevel`**
  - [x] Añadir botón y atajo en `game/src/scenes/boot_selector.gd`.
  - [x] Añadir portal de viaje en `game/levels/hub/hub_level.gd`.

- [x] **T5. Crear y Actualizar Pruebas Unitarias**
  - [x] Crear `game/tests/unit/test_toon_hatching_sandbox.gd` validando el Core, la escena `.tscn`, el shader y los setters `@export`.
  - [x] Actualizar `game/tests/unit/test_central_hub_level.gd` y `game/tests/unit/test_boot_selector.gd`.

- [x] **T6. Ejecutar Suite de Pruebas y Actualizar Documentación**
  - [x] Ejecutar `.\test.cmd` verificando 100% en verde.
  - [x] Actualizar `docs/contexto_proyecto.md` y marcar spec como Completada.
