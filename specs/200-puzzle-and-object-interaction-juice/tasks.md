# Tareas: Paquete Unificado de Juice en Puzzles e Interacción con Objetos

- **Spec**: `specs/200-puzzle-and-object-interaction-juice/spec.md`
- **Plan**: `specs/200-puzzle-and-object-interaction-juice/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Catálogo de Audio y Adaptadores de Interacción Base
- [x] **T01**: Actualizar `game/src/core/audio/audio_catalog_core.gd` con los nuevos IDs SFX (`sfx_pedestal_unlock`, `sfx_obstacle_shatter`, `sfx_box_snap`, `sfx_box_reset`, `sfx_receptor_reject`) y variación de pitch en `sfx_plate_press` / `sfx_gate_open`.
- [x] **T02**: Añadir juice en `game/src/adapters/interaction/godot_elemental_receptor.gd` (tweens de pop/colapso, partículas de burst elemental, feedback de elemento incorrecto y camera shake).
- [x] **T03**: Añadir juice en `game/src/adapters/interaction/godot_pushable_box.gd` y `godot_push_box_orchestrator.gd` (squash de grab/snap/aterrizaje, pop de reset y SFX dedicados).

## Fase 2: Orquestador de Puzzles, Fuentes y Nivel `poc_dungeon`
- [x] **T04**: Añadir juice en `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` (hundimiento de placas, encaje/rotación de cristal en pedestal con `sfx_pedestal_unlock`, squash/polvo en cargables y rechazo elemental).
- [x] **T05**: Añadir pulso y partículas en `game/src/adapters/interaction/godot_nacar_fountain.gd`.
- [x] **T06**: Integrar juice en `game/levels/poc_dungeon/poc_dungeon_level.gd` (animación + shake en Puerta Norte, pop en Cofre Opcional, pop en `MagicHudPanel` y fade corto en `_transition_to_stage`).

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T07**: Crear `game/tests/unit/test_puzzle_interaction_juice.gd` cubriendo RN-01..RN-06 y seguridad headless.
- [x] **T08**: Ejecutar `.\test.cmd`, verificar 100% en verde y actualizar `docs/contexto_proyecto.md`.
