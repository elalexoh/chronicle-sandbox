# Tareas: Sistema de Combate Cuerpo a Cuerpo y Feedback Retro (`05-melee-combat-and-feedback`)

- **Spec**: `specs/05-melee-combat-and-feedback/spec.md`
- **Plan**: `specs/05-melee-combat-and-feedback/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Ampliar `PlayerInputPort` (`game/src/core/ports/player_input_port.gd`), `GodotPlayerInputAdapter` (`game/src/adapters/godot_player_input_adapter.gd`) y `FakePlayerInput` (`game/tests/fakes/fake_player_input.gd`) con soporte para `is_button_a_held()` y mapeo `Z` / `K` / `Enter` / `Clic Izquierdo` para `[A]`.
- [x] **T02**: Crear configuración y puerto de combate (`game/src/core/combat/melee_combat_config.gd` y `game/src/core/combat/combat_feedback_port.gd`) junto con el doble de prueba `FakeCombatFeedback` (`game/tests/fakes/fake_combat_feedback.gd`).

## Fase 2: Implementación Core
- [x] **T03**: Implementar `MeleeCombatCore` (`game/src/core/combat/melee_combat_core.gd`) con máquina de estados de combo 1-2-3, *input buffering*, micro-impulso `FX32`, reorientación a 8 direcciones entre golpes, carga al 50% de velocidad con *Spin Slash 360°*, *Jump Attack* y *hitstop*.
- [x] **T04**: Implementar `CombatTargetCore` (`game/src/core/combat/combat_target_core.gd`) y `CombatResolverCore` (`game/src/core/combat/combat_resolver_core.gd`) con resolución espacial/angular, prevención de multi-hit por `swing_id`, *knockback* `FX32`, parpadeo, Dummy inmortal y ciclo de *respawn* de enemigos.
- [x] **T05**: Actualizar `CharacterVisualConfig`, `CharacterVisualCore`, `GodotCharacterVisualAdapter`, `GodotPlayerController`, `ArenaLayoutConfig`, `GodotCombatArenaAdapter` y `main.gd` para integrar visualmente la espada/escudo en sockets, poses de ataque, los 3 objetivos del *Test Arena* y los números de daño flotantes retro.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T06**: Crear la suite de pruebas unitarias `game/tests/unit/test_melee_combat.gd` cubriendo `RN-01` a `RN-07` y casos borde.
- [x] **T07**: Ejecutar `.\test.cmd`, auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` marcando `05-melee-combat-and-feedback` como Completado.
