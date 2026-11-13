# Tareas: Scaffolding Inicial del Proyecto Godot 4

- **Spec**: `specs/01-project-scaffolding/spec.md`
- **Plan**: `specs/01-project-scaffolding/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear `.gitignore`, `game/project.godot` y `game/.gutconfig.json` con la estructura de directorios base (`src/core`, `src/adapters`, `src/scenes`, `assets`, `tests/unit`, `tests/fakes`).
- [x] **T02**: Crear el contrato `game/src/core/ports/clock_port.gd` y su doble de prueba `game/tests/fakes/fake_clock.gd`.

## Fase 2: Implementación Core y Adaptadores
- [x] **T03**: Implementar la clase de dominio `game/src/core/game_bootstrap.gd` con tipado estático estricto en GDScript.
- [x] **T04**: Implementar el adaptador `game/src/adapters/godot_clock_adapter.gd` y la escena principal `game/src/scenes/main.gd` + `game/src/scenes/main.tscn`.

## Fase 3: Pruebas Unitarias, Scripts CLI y Verificación
- [x] **T05**: Crear la infraestructura de pruebas unitarias (`game/tests/test_case.gd`, `game/tests/run_tests.gd`) y la suite `game/tests/unit/test_game_bootstrap.gd` cubriendo RN-01, RN-02 y casos borde.
- [x] **T06**: Crear los scripts cortos Clean CLI `status.cmd` y `test.cmd` con detección automática de Godot 4 y soporte para `.godot_path`, ejecutar la verificación y actualizar `docs/contexto_proyecto.md`.
