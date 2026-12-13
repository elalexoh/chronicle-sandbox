# Plan Técnico: Pantalla de Título en Modo Demo

- **Spec**: `specs/207-demo-title-screen/spec.md`

## 1. Arquitectura y Archivos Afectados
- **Core (`game/src/core/ui/`):**
  - `demo_title_screen_core.gd` (`RefCounted`): Estado puro de la Pantalla de Título (`ACTION_START`, `ACTION_OPTIONS`, `ACTION_QUIT`), índice de selección, apertura/cierre de opciones, texto de versión + badge `"Demo técnica"`.
- **Adaptador / Escena (`game/src/scenes/` & `game/src/adapters/ui/`):**
  - `game/src/adapters/ui/godot_demo_title_screen.gd` (`@tool`, `Control`) + `game/src/scenes/demo_title_screen.tscn`:
    - Fondo `TextureRect` / `ShaderMaterial` o `GradientTexture2D` oscuro degradado.
    - Título `CoralBone` centrado + etiqueta discreta `"Demo técnica · v<version>"` en la esquina inferior derecha.
    - Botones `Empezar partida`, `Opciones`, `Salir` con soporte completo teclado/mando/ratón (`UiControlProfileCore`) y audio (`AudioDirectorCore`).
    - Submenú `GodotClassicConfigMenuAdapter` conectado a `StartMenuCore` (con `allow_return_to_hub = false`) y persistencia en `PlayerSessionCore`.
    - Transición a `poc_dungeon_level.tscn` vía `GodotScreenTransitionAdapter` / `SceneTree`.
- **Versionamiento y Export:**
  - `game/project.godot`: definir `application/config/version="0.1.0"` si no existe.
  - `export_poc_dungeon.cmd`: apuntar `run/main_scene` temporalmente a `res://src/scenes/demo_title_screen.tscn`.
  - `game/src/scenes/boot_selector.gd`: añadir botón `"Demo Title Screen"` para probarla directamente en Dev.

## 2. Estrategia de Verificación
- **Unit Test (`game/tests/unit/test_demo_title_screen.gd`):**
  - Validar `DemoTitleScreenCore` (acciones, navegación, apertura/cierre de opciones, formato de versión).
  - Validar instanciación de `demo_title_screen.tscn` y que `StartMenuCore` en modo título no exponga retorno al Hub.
- **Suite completa:** `.\test.cmd`.
