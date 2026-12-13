# Plan Técnico: Pantalla de Introducción Narrativa (Intro Crawl)

- **Spec**: `specs/208-demo-intro-crawl/spec.md`

## 1. Arquitectura y Archivos Afectados
- **Core (`game/src/core/ui/demo_intro_crawl_core.gd`):**
  - `DemoIntroCrawlCore` (`RefCounted`): contiene el texto introductorio canónico, progreso normalizado (`0.0 -> 1.0`), duración de desplazamiento (`scroll_duration_sec = 19.0`), pausa final (`end_hold_sec = 1.6`), estado de salto/completado (`is_finished()`, `skip()`).
- **Adaptador / Escena:**
  - `game/src/adapters/ui/godot_demo_intro_crawl.gd` (`@tool`, `Control`) + `game/src/scenes/demo_intro_crawl.tscn`:
    - Fondo oscuro degradado + máscara o degradado en bordes superior/inferior para entrada/salida suave del texto.
    - `Label` / `RichTextLabel` centrado que se desplaza verticalmente desde la parte inferior hacia arriba según `DemoIntroCrawlCore`.
    - Botón discreto `Saltar` en la esquina inferior derecha con prompt adaptativo (`InputDeviceCore`).
    - Audio con `GodotAudioAdapter` + `AudioDirectorCore` (`bgm_dungeon` atenuado `-12 dB` respecto al volumen de sesión, restaurando al salir).
    - Transición suave hacia `poc_dungeon_level.tscn` vía `GodotScreenTransitionAdapter`.
- **Integración:**
  - `game/src/adapters/ui/godot_demo_title_screen.gd`: apuntar `target_level_scene` por defecto a `res://src/scenes/demo_intro_crawl.tscn`.
  - `docs/contexto_proyecto.md`: registrar `demo_intro_crawl_core.gd`, `godot_demo_intro_crawl.gd`, `demo_intro_crawl.tscn` y `test_demo_intro_crawl.gd` en la Matriz Canónica.

## 2. Estrategia de Verificación
- **Unit Test (`game/tests/unit/test_demo_intro_crawl.gd`):**
  - Validar texto corregido en `DemoIntroCrawlCore`, avance determinista hasta completado y `skip()`.
  - Validar instanciación de `demo_intro_crawl.tscn` y flujo de entrada/skip.
- **Suite completa:** `.\test.cmd`.
