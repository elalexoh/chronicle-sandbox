# Tareas: Cielo y Nubes de Painted Valley (Sky Shader Procedural)

**Feature**: `29-painted-valley-sky-and-clouds`  
**Progreso**: 6/6 tareas completadas  

---

- [x] **Tarea 1: Implementar Core Matemático de Painted Valley (`PaintedSkyCore`)**
  - Crear `game/src/core/sky/painted_sky_core.gd` heredando de `RefCounted`.
  - Definir claves `KEYS` de `sky.js` y métodos `set_hour(hour)`, `sun_at(hour)`, `blend(elevation)`.
  - Implementar selección de presets (`apply_preset(0..3)`).

- [x] **Tarea 2: Construir el Sky Shader Procedural (`painted_sky.gdshader`)**
  - Crear `game/src/shaders/sky/painted_sky.gdshader` (`shader_type sky`).
  - Implementar gradiente analítico `zenith`, `mid`, `horizon`.
  - Implementar disco solar nítido y corona `u_glow` con potencias 6.0, 90.0, 1400.0.
  - Implementar nubes cúmulo analíticas estilizadas con la paleta `u_cloud_lit`, `u_cloud_mid`, `u_cloud_shade`, `u_cloud_under`.

- [x] **Tarea 3: Implementar Adaptador Visual Reactivo (`PaintedSkyAdapter`)**
  - Crear `game/src/adapters/painted_sky_adapter.gd` (`WorldEnvironment` `@tool`).
  - Exponer propiedades en el Inspector (`hour`, `cloud_coverage`, `cloud_scale`, presets).
  - Sincronizar parámetros del shader y la luz solar en tiempo real.

- [x] **Tarea 4: Crear Escena Sandbox 3D Interactiva (`SandboxPaintedSky`)**
  - Diseñar `game/src/scenes/sandbox_painted_sky.tscn` y `sandbox_painted_sky.gd`.
  - Control de rotación de cámara orbital de 360°.
  - HUD responsive con slider de hora continua ($12.0$h-$20.4$h), botones de presets y retorno al selector.

- [x] **Tarea 5: Integrar en el Selector de Arranque y Nivel Bosque**
  - Añadir botón `[ 5 ]` en `game/src/scenes/boot_selector.gd` y ciclo de foco de 5 botones.
  - Añadir opción `@export` `sky_mode` en `game/levels/forest/forest_level.gd`.
  - Actualizar `game/tests/unit/test_boot_selector.gd`.

- [x] **Tarea 6: Pruebas Unitarias Automatizadas y Documentación**
  - Crear `game/tests/unit/test_painted_sky.gd`.
  - Ejecutar la suite completa con `.\test.cmd` (155/155 tests PASS).
  - Actualizar `docs/contexto_proyecto.md`.
