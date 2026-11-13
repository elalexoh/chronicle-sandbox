# Tareas: Mecánica `[X]` Lift & Carry, Apilamiento en Torre e Interruptores de Puzzle (`07-lift-and-carry-mechanics`)

- **Spec**: `specs/07-lift-and-carry-mechanics/spec.md`
- **Plan**: `specs/07-lift-and-carry-mechanics/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear `LiftCarryConfig` (`game/src/core/interaction/lift_carry_config.gd`), `InteractionFeedbackPort` (`game/src/core/interaction/interaction_feedback_port.gd`) y el doble de prueba `FakeInteractionFeedback` (`game/tests/fakes/fake_interaction_feedback.gd`).

## Fase 2: Implementación Core
- [x] **T02**: Implementar `CarryableEntityCore` (`game/src/core/interaction/carryable_entity_core.gd`) y `DungeonPuzzleCore` (`game/src/core/interaction/dungeon_puzzle_core.gd`) para objetos levantables, enemigos enlazados, apilamiento de 3 niveles, Interruptor de Peso, Pedestal de Cristal y Reja de Mazmorra.
- [x] **T03**: Implementar `LiftAndCarryCore` (`game/src/core/interaction/lift_and_carry_core.gd`) con selección frontal `[X]`, reducción de velocidad al `80%`, apilamiento vs lanzamiento parabólico `FX32` a `60 Hz` e impacto con daño contra enemigos.
- [x] **T04**: Actualizar `tools/fetch_cc0_models.ps1`, `ArenaLayoutConfig`, `GodotPlayerInputAdapter`, `GodotPlayerController`, `GodotCombatArenaAdapter` y `main.gd` para integrar los barriles KayKit, llave de cristal, interruptor de peso, pedestal y reja en el *Test Arena*.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear la suite de pruebas unitarias `game/tests/unit/test_lift_and_carry.gd` cubriendo `RN-01` a `RN-05` y casos borde.
- [x] **T06**: Ejecutar `.\test.cmd`, auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` marcando `07-lift-and-carry-mechanics` como Completado.
- [x] **T07**: Dividir el *Test Arena* en 4 Cuartos de Actividad claramente delimitados con instrucciones paso a paso en 3D, barriles junto a la Baldosa de Peso y colocación asistida sobre la baldosa/pedestal.
- [x] **T08**: Integrar los packs locales `assets/PSX_Dungeon` (paredes/suelos) y `assets/kenney_mini-dungeon` (personajes e ítems interactivos), agregando colisión física real (`StaticBody3D`) para el jugador y resolución de colisión contra muros (`resolve_wall_collisions`) para enemigos, objetos lanzados y drops.
