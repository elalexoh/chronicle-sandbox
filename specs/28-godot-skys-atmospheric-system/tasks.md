# Tareas: Sistema de Cielo Atmosférico y Nubes Estilizadas (GodotSkys)

**Feature**: `28-godot-skys-atmospheric-system`  
**Progreso**: 6/6 tareas completadas  

---

- [x] **Tarea 1: Estructurar Core determinista de cielo (`GodotSkyCore`)**
  - Implementar clase pura `RefCounted` en `game/src/core/sky/godot_sky_core.gd`.
  - Definir variables de mezcla día/noche, densidad de nubes, viento y colores de presets de Painted Valley.
  - Implementar métodos `reset_defaults()`, `apply_painted_valley_preset()` y `select_cloud_preset()`.

- [x] **Tarea 2: Migrar Shaders y Recursos de Texturas de Nubes**
  - Copiar shader a `game/src/shaders/sky/godot_sky.gdshader`.
  - Copiar texturas de nubes `clouds_01.tres` a `clouds_07.tres` en `game/assets/textures/clouds/`.
  - Validar compatibilidad de sintaxis con Godot 4.x.

- [x] **Tarea 3: Implementar Adaptador Visual Reactivo (`GodotSkyAdapter`)**
  - Crear nodo `WorldEnvironment` `@tool` en `game/src/adapters/godot_sky_adapter.gd`.
  - Exponer propiedades organizadas en `@export_group` para Live Preview en el Inspector.
  - Configurar carga dinámica de texturas de nubes y enlace de parámetros al `ShaderMaterial`.

- [x] **Tarea 4: Crear Escena Sandbox 3D Interactiva (`SandboxSky`)**
  - Diseñar escena `game/src/scenes/sandbox_sky.tscn` y script `sandbox_sky.gd`.
  - Integrar control de rotación de cámara orbital de 360° mediante ratón.
  - Diseñar panel HUD responsive con botones y atajos de teclado (`[1-4]`, `[C]`, `[D]`, `[ESC]`).

- [x] **Tarea 5: Integrar en el Selector de Arranque (`BootSelector`)**
  - Agregar botón 4 en `game/src/scenes/boot_selector.gd` para navegación al Sandbox de Cielo.
  - Configurar navegación de foco cruzado para 4 botones y atajos numéricos (`KEY_4`).
  - Actualizar suite `game/tests/unit/test_boot_selector.gd`.

- [x] **Tarea 6: Pruebas Unitarias Automatizadas y Actualización de Documentación**
  - Crear suite `game/tests/unit/test_godot_sky.gd` con pruebas de Core y Adaptador.
  - Ejecutar suite completa con `.\test.cmd`.
  - Actualizar `docs/contexto_proyecto.md` con la Matriz Canónica y registro de la especificación.
