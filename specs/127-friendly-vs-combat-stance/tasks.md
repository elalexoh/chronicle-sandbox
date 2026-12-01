# Tareas: Postura Pacífica vs Stance de Combate Alerta y Visibilidad de Arma

- **Spec**: `specs/127-friendly-vs-combat-stance/spec.md`
- **Plan**: `specs/127-friendly-vs-combat-stance/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Puertos, Core y Fake
- [x] **T01**: Añadir `apply_combat_stance_mode(enabled: bool)` en `game/src/core/ports/character_visual_port.gd` y `game/tests/fakes/fake_character_visual.gd` (RN-01).
- [x] **T02**: Añadir gestión de `combat_stance_enabled` en `game/src/core/character_visual_core.gd` (RN-01).

## Fase 2: Adaptador Visual y Controlador
- [x] **T03**: Implementar `apply_combat_stance_mode()` (ocultar/mostrar armas y escudo en mano respetando `_rebuild_weapon_in_socket`) y soporte opcional de clips `Durazno_Combat_*` en `game/src/adapters/godot_character_visual_adapter.gd` (RN-02, RN-03).
- [x] **T04**: Implementar *stance* de combate alerta procedural en `STATE_IDLE` y guardia en `STATE_WALK`/`STATE_RUN` cuando `combat_stance_enabled == true`, y limpieza en modo amigable (RN-03).
- [x] **T05**: Propagar `combat_enabled` en `game/src/adapters/godot_player_controller.gd` y exponer `@export_group("Combat Stance (Hostile)")` (RN-04).

## Fase 3: Pruebas Unitarias y Documentación
- [x] **T06**: Crear `game/tests/unit/test_friendly_vs_combat_stance.gd` cubriendo RN-01..RN-04.
- [x] **T07**: Ejecutar `.\test.cmd` verificando 100% de tests en verde y actualizar `docs/contexto_proyecto.md`.
