# Tareas: Color Elemental del Magic Ring, Toggle de Empuje de Cajas y Baldosas Interactuables

- **Spec**: `specs/188-magic-ring-color-push-toggle-and-tiles/spec.md`
- **Plan**: `specs/188-magic-ring-color-push-toggle-and-tiles/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 0: Preparación Gitflow
- [ ] **T00**: Cerrar o respaldar rama actual (`feature/187-...`) e iniciar `.\gitflow.cmd feature start 188-magic-ring-color-push-toggle-and-tiles` desde `development`.

## Fase 1: Color Elemental en Magia, Aura Simplificada y Widget HUD
- [ ] **T01**: Actualizar `game/src/adapters/godot_magic_visual_adapter.gd` para que el Target Ring, los anillos fijados y el aura usen el color elemental (incluso en `PROTOTYPE_WHITE_AURA`) y un color especial de fusión en *Spell Stacking* (`stacked_count >= 2`).
- [ ] **T02**: Simplificar el aura bajo los pies de Durazno en `game/src/adapters/godot_magic_visual_adapter.gd` (reemplazar sprite ruidoso de 60 frames por anillo limpio en el suelo con pulso/rotación sutil y color elemental).
- [ ] **T03**: Actualizar `_update_magic_hud()` en `game/levels/poc_dungeon/poc_dungeon_level.gd` para tintar el texto de `_magic_hud_label` con el color del hechizo/magicite seleccionado.

## Fase 2: Toggle de Empujar/Jalar Cajas (`E` / `Y`)
- [ ] **T04**: Implementar `toggle_grab_mode: bool = true` en `game/src/core/interaction/push_box_interaction_core.gd` (enganchar con 1er pulso, mantener al mover, liberar con 2do pulso o al caer/estar ocupado).
- [ ] **T05**: Actualizar `game/src/adapters/interaction/godot_push_box_orchestrator.gd` y `game/src/adapters/godot_player_controller.gd` para detectar flanco de subida de `E`/`Y`, bloquear ataque/salto/magia mientras está enganchado y liberar al hacer *snap* en un interruptor.

## Fase 3: Baldosas Interactuables con `E` (Fuentes de Nácar y Reinicio de Cajas)
- [ ] **T06**: Convertir `game/src/adapters/interaction/godot_nacar_fountain.gd` en baldosa plana rasante al suelo (`@tool`) con prompt `[E] Recargar <Elemento>` y actualizar `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` para recargar solo al pulsar `E` encima.
- [ ] **T07**: Convertir `ResetBoxesPoint` en baldosa física plana rasante al suelo en `game/levels/poc_dungeon/poc_dungeon_level.gd` (o adaptador dedicado) con prompt `[E] Reiniciar cajas`, evitando doble disparo en el mismo frame al soltar una caja.

## Fase 4: Pruebas Unitarias, Verificación y Documentación
- [ ] **T08**: Agregar/actualizar pruebas unitarias en `test_magic_visual_adapter.gd`, `test_push_pull_boxes.gd` y `test_elemental_puzzles_and_graph.gd`.
- [ ] **T09**: Ejecutar `.\test.cmd` completo y verificar en verde, actualizar `docs/contexto_proyecto.md` si aplica y cerrar con `.\gitflow.cmd feature finish 188-magic-ring-color-push-toggle-and-tiles`.
