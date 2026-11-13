# Tareas: Entorno de Pruebas 3D (Test Arena Sandbox)

- **Spec**: `specs/02-test-arena-environment/spec.md`
- **Plan**: `specs/02-test-arena-environment/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear el puerto `game/src/core/ports/arena_builder_port.gd` y su doble de prueba `game/tests/fakes/fake_arena_builder.gd`.
- [x] **T02**: Implementar el modelo de configuración espacial `game/src/core/arena/arena_layout_config.gd` con definición de suelo, escalones de elevación (`0.5m`, `1.0m`, `1.5m`) y validación de límites.

## Fase 2: Implementación Core, Adaptadores y Escena 3D
- [x] **T03**: Implementar `game/src/core/arena/arena_director.gd` para orquestar la construcción de la arena y el formateo del HUD de depuración.
- [x] **T04**: Implementar `game/src/adapters/godot_arena_builder_adapter.gd` (generación de `StaticBody3D`, colisiones `BoxShape3D`, mallas con referencia visual, cápsula de spawn, cámara y HUD) y actualizar `game/src/scenes/main.tscn` + `game/src/scenes/main.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear la suite de pruebas unitarias `game/tests/unit/test_arena_environment.gd` validando `RN-01` a `RN-05` y casos borde.
- [x] **T06**: Ejecutar `.\test.cmd` para verificar todas las suites unitarias y actualizar `docs/contexto_proyecto.md` y el estado de `spec.md`.
