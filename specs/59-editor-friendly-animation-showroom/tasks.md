# Tareas: Showroom de Animaciones Editable en Editor (Editor-First & Designer-Friendly)

- **ID**: `59-editor-friendly-animation-showroom`
- **Fase SDD**: Tasks (Fase 3 & 4)
- **Fecha**: 2026-11-15
- **Estado**: Completado

---

## Lista de Tareas Secuenciales

- [x] **Tarea 1**: Declarar la jerarquía visual de nodos 3D en `animation_showroom_level.tscn`
  - Re-autorar `animation_showroom_level.tscn` para incluir explícitamente:
    - `ShowroomWorldEnvironment` (`WorldEnvironment`) con `Environment` y `ProceduralSkyMaterial`.
    - `ShowroomSun` (`DirectionalLight3D`) con rotación, color y sombras.
    - `ShowroomPlatform` (`MeshInstance3D`) con `CylinderMesh` y `StandardMaterial3D`.
    - `PlatformStaticBody` (`StaticBody3D`) y `PlatformCollisionShape` (`CollisionShape3D`) con `CylinderShape3D`.
    - `ShowroomPlayer` (`GodotPlayerController`) anclado en `(0, 0.02, 0)`.
    - `ShowroomOrbitCamera` (`Camera3D`) orientado al centro.
    - `ShowroomHUD` (`CanvasLayer`).
  - *Criterio de verificación*: La escena compila y es un `.tscn` válido de Godot 4.

- [x] **Tarea 2**: Implementar modo `@tool`, `@export_group` y setters reactivos en `animation_showroom_level.gd`
  - Añadir anotación `@tool` al encabezado de la clase.
  - Exponer grupos `@export`:
    - `@export_group("Platform")` con `platform_radius`, `platform_height`, `platform_color`.
    - `@export_group("Lighting & Environment")` con `sun_energy`, `sun_color`, `ambient_energy`.
    - `@export_group("Player Model")` con `default_model_index`.
  - Crear setters reactivos para actualizar en vivo los nodos del Viewport en el editor.
  - Reemplazar la instanciación forzada de nodos con búsqueda defensiva (`get_node_or_null`), evitando duplicados.
  - Proteger los bucles de física y eventos de entrada con guardas `if Engine.is_editor_hint(): return`.
  - *Criterio de verificación*: Modificar propiedades en modo herramienta actualiza la escena sin errores.

- [x] **Tarea 3**: Actualizar y expandir las pruebas unitarias en `test_animation_showroom.gd`
  - Probar que `animation_showroom_level.tscn` instanciado contiene los nodos requeridos (`ShowroomPlatform`, `ShowroomSun`, etc.).
  - Probar que los setters de plataforma (`platform_radius`, `platform_color`) y sol (`sun_energy`, `sun_color`) aplican los cambios a los nodos correspondientes.
  - Probar que en runtime los controles de inspección (`[W]` walk, `[TAB]` next model, etc.) siguen funcionando con paridad 1:1.
  - *Criterio de verificación*: `.\test.cmd` ejecuta y pasa todos los tests (284/284).

- [x] **Tarea 4**: Actualizar la base de conocimiento y Matriz Canónica en `docs/contexto_proyecto.md`
  - Registrar la transición de Showroom a nivel 100% amigable para el editor (`@tool`, visual en tiempo de diseño).
  - Mantener las rutas de Core, Adaptadores/Vistas y Tests en el grafo canónico.
  - *Criterio de verificación*: Documentación actualizada y alineada con Zero-Search Architecture.
