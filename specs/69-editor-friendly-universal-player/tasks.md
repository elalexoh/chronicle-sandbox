# Tareas: Integración Universal y Editor-Friendly del Jugador en Todos los Mapas

- **Spec**: `specs/69-editor-friendly-universal-player/spec.md`
- **Plan**: `specs/69-editor-friendly-universal-player/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Prefab Oficial
- [x] **T01**: Crear la escena prefabricada oficial `res://src/scenes/player/player_character.tscn` con nodo raíz de tipo `GodotPlayerController` en modo `@tool`.
- [x] **T02**: Asegurar en `GodotPlayerController` (`godot_player_controller.gd`) la idempotencia en `_ready()` y `setup()`, construyendo la estructura visual en el editor sin activar físicas ni entradas.

## Fase 2: Integración en Mapas (Cero Spawns Ciegos en Código)
- [x] **T03**: Refactorizar `forest_level.gd` para exponer `@export var player_node` con fallback defensivo, e instanciar `PlayerCharacter` bajo `World` en `forest_level.tscn`.
- [x] **T04**: Refactorizar `hub_level.gd` para exponer `@export var player_node` con fallback defensivo, e instanciar `PlayerCharacter` bajo `World` en `hub_level.tscn`.
- [x] **T05**: Refactorizar `inicio_level.gd` para exponer `@export var player_node` con fallback defensivo, e instanciar `PlayerCharacter` bajo `World` en `inicio_level.tscn`.

## Fase 3: Pruebas Unitarias, Suite y Base de Conocimiento
- [x] **T06**: Crear `game/tests/unit/test_universal_player_scene.gd` validando instanciación, presencia en mapas y no-duplicación, y registrarlo en `game/tests/run_tests.gd`.
- [x] **T07**: Ejecutar la suite unificada con `.\test.cmd` (0 regresiones) y actualizar `docs/contexto_proyecto.md` con la Matriz Canónica y Spec 69 completada.
