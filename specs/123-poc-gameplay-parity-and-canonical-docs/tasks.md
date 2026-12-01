# Tareas: Cierre de Brechas PoC (Specs 113–120) y Matriz Canónica

- **Spec**: `specs/123-poc-gameplay-parity-and-canonical-docs/spec.md`
- **Plan**: `specs/123-poc-gameplay-parity-and-canonical-docs/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Correcciones en `Core`
- [x] **T01**: Actualizar `game/src/core/ui/start_menu_core.gd` para que `TAB_EQUIPMENT` y `_use_consumable_at_cursor()` usen `_get_inspected_stats()`.
- [x] **T02**: Corregir `get_bonus_melee_damage()` y `get_bonus_magic_damage()` en `game/src/core/rpg/clavat_stats_core.gd`.
- [x] **T03**: Corregir `PushableBoxCore` (`grid_snap_size > 0`) y `LiftAndCarryCore` (`pushable_boxes` en `evaluate_puzzles`).

## Fase 2: Integración Real en `poc_sandbox.gd` y UIs Dinámicas
- [x] **T04**: Integrar `GodotPushableBox` (Zona 2), `EnemyBestiaryCatalog` + `side_goblins` (Zona 3 + `quest_giver`) y resolver conflicto D-Pad en `game/levels/poc_sandbox/poc_sandbox.gd`.
- [x] **T05**: Des-hardcodear `godot_ff_pause_menu_adapter.gd`, `godot_shop_blacksmith_ui.gd` y alinear prompt en `godot_npc_interactable.gd`.

## Fase 3: Pruebas Unitarias y Matriz Canónica $O(1)$
- [x] **T06**: Crear `game/tests/unit/test_poc_gameplay_parity.gd` cubriendo `RN-01`..`RN-05`.
- [x] **T07**: Actualizar Matriz Canónica $O(1)$ y diagrama Mermaid en `docs/contexto_proyecto.md`, y ejecutar `.\test.cmd` completo en verde (`521/521` pasando).
