# Tareas: Drops Físicos en el Suelo, Cofres y Sistema de Inventario Base (`06-loot-drops-and-inventory-core`)

- **Spec**: `specs/06-loot-drops-and-inventory-core/spec.md`
- **Plan**: `specs/06-loot-drops-and-inventory-core/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear `LootDropConfig` (`game/src/core/loot/loot_drop_config.gd`), `LootFeedbackPort` (`game/src/core/loot/loot_feedback_port.gd`) y el doble de prueba `FakeLootFeedback` (`game/tests/fakes/fake_loot_feedback.gd`).

## Fase 2: Implementación Core
- [x] **T02**: Implementar `InventoryCore` (`game/src/core/loot/inventory_core.gd`) con soporte para Guiles, Bolsa de Magicite con límite de capacidad (`10` esferas), Consumibles y Materiales (`99` por ranura) y formateador de HUD.
- [x] **T03**: Implementar `LootDropEntityCore` (`game/src/core/loot/loot_drop_entity_core.gd`) y `LootSystemCore` (`game/src/core/loot/loot_system_core.gd`) con física parabólica `FX32` a `60 Hz`, rebote en `ground_y`, imán de proximidad, recolección automática y tablas de botín para enemigos y cofres.
- [x] **T04**: Actualizar `ArenaLayoutConfig`, `GodotCombatArenaAdapter` y `main.gd` para integrar el Cofre de Tesoro en el *Test Arena*, las vistas 3D con *Blob Shadow* de los drops en el suelo, los popups flotantes retro al recoger (`+25 Gil`, `+1 Fire Magicite`) y el resumen de inventario en el HUD.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear la suite de pruebas unitarias `game/tests/unit/test_loot_and_inventory.gd` cubriendo `RN-01` a `RN-05` y casos borde.
- [x] **T06**: Ejecutar `.\test.cmd`, auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` marcando `06-loot-drops-and-inventory-core` como Completado.
