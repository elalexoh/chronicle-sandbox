# Tareas: Pantalla de Introducción Narrativa (Intro Crawl)

- **Spec**: `specs/208-demo-intro-crawl/spec.md`
- **Plan**: `specs/208-demo-intro-crawl/plan.md`

## Lista de Tareas Secuenciales

- [x] **T01 (Core):** Crear `DemoIntroCrawlCore` en `game/src/core/ui/demo_intro_crawl_core.gd` con texto corregido, progreso determinista y `skip()`.
- [x] **T02 (Escena + Adaptador):** Crear `godot_demo_intro_crawl.gd` (`@tool`) y `demo_intro_crawl.tscn` con animación de subida suave, degradado, botón `Saltar` y BGM a volumen bajo.
- [x] **T03 (Conexión):** Enlazar `GodotDemoTitleScreen` -> `demo_intro_crawl.tscn` -> `poc_dungeon_level.tscn`.
- [x] **T04 (Tests y Matriz):** Crear `game/tests/unit/test_demo_intro_crawl.gd`, actualizar Matriz Canónica en `docs/contexto_proyecto.md` y ejecutar `.\test.cmd`.
