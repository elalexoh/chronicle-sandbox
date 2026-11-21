# Tareas: Corrección de Entrada, Salto y Ataque en Nivel Tutorial

- **Spec**: `specs/72-tutorial-input-and-combat-fix/spec.md`
- **Plan**: `specs/72-tutorial-input-and-combat-fix/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Corrección en Código de Nivel (Eliminación de Doble Polling)
- [x] **T01**: En `game/levels/tutorial/tutorial_level.gd`, declarar y cachear la variable miembro `_player: GodotPlayerController`, eliminar la invocación redundante a `player.get_input_adapter().poll_frame()` dentro de `_physics_process()`, y sincronizar la pausa de físicas con el Menú START.

## Fase 2: Conexión Declarativa en Escena (Editor-First)
- [x] **T02**: En `game/levels/tutorial/tutorial_level.tscn`, asociar la propiedad `@export var player_node` con la ruta de nodo de `PlayerCharacter`.

## Fase 3: Pruebas Unitarias Automatizadas
- [x] **T03**: Crear la suite de pruebas `game/tests/unit/test_tutorial_input_and_combat.gd` verificando que al simular `KEY_SPACE` el personaje salta (`velocity.y > 0`), al simular `KEY_J` entra en `STATE_ATTACK_1`, y que los 4 personajes jugables responden correctamente.
- [x] **T04**: Ejecutar la suite completa mediante `.\test.cmd` confirmando 100% de tests en verde con 0 regresiones.

## Fase 4: Documentación y Matriz Canónica
- [x] **T05**: Actualizar `docs/contexto_proyecto.md` con el registro de la especificación 72 y la matriz canónica.
