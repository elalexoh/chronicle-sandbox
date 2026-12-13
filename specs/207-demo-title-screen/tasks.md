# Tareas: Pantalla de Título en Modo Demo

- **Spec**: `specs/207-demo-title-screen/spec.md`
- **Plan**: `specs/207-demo-title-screen/plan.md`

## Lista de Tareas Secuenciales

- [x] **T01 (Core):** Crear `DemoTitleScreenCore` en `game/src/core/ui/demo_title_screen_core.gd` y definir `application/config/version` en `game/project.godot`.
- [x] **T02 (Escena + Adaptador UI):** Crear `godot_demo_title_screen.gd` y `demo_title_screen.tscn` con fondo oscuro degradado, título `CoralBone`, etiqueta de esquina `"Demo técnica"` + versión, botones (`Empezar partida`, `Opciones`, `Salir`) y audio simple.
- [x] **T03 (Opciones):** Integrar `GodotClassicConfigMenuAdapter` + `StartMenuCore` sin opción de volver al Hub, sincronizando con `PlayerSessionCore`.
- [x] **T04 (Export y Dev):** Actualizar `export_poc_dungeon.cmd` para arrancar en `demo_title_screen.tscn` y añadir acceso rápido en `boot_selector.gd`.
- [x] **T05 (Tests y Matriz):** Crear `game/tests/unit/test_demo_title_screen.gd`, actualizar Matriz Canónica en `docs/contexto_proyecto.md` y ejecutar `.\test.cmd`.
