# Tareas: Menú Principal `START`, Equipamiento Visual 3D, Estadísticas Clavat y HUD Limpio (`09-visual-equipment-and-clavat-stats`)

- **Spec**: `specs/09-visual-equipment-and-clavat-stats/spec.md`
- **Plan**: `specs/09-visual-equipment-and-clavat-stats/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Extender `PlayerInputPort`, `GodotPlayerInputAdapter`, `FakePlayerInput`, `CharacterVisualPort`, `FakeCharacterVisual` e `InventoryCore` (`consume_consumable`, `ensure_starter_consumables_for_testing`) para soportar el botón `START`, navegación vertical de menú y actualización visual de equipamiento.

## Fase 2: Implementación Core (`rpg/` y `ui/`) y Adaptadores
- [x] **T02**: Crear `ClavatEquipmentCatalog` (`game/src/core/rpg/clavat_equipment_catalog.gd`), `ClavatStatsCore` (`game/src/core/rpg/clavat_stats_core.gd`) y `StartMenuCore` (`game/src/core/ui/start_menu_core.gd`).
- [x] **T03**: Implementar el cambio visual 3D de espada, escudo y casco en `GodotCharacterVisualAdapter`, conectar los bonos de daño/curación en `CombatResolverCore` y `MagicCasterCore`, y reemplazar en `main.gd` el debug permanente por el **HUD Limpio de *Ring of Fates*** y la ventana modal de pausa **`START`** con las 4 pestañas.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Crear la suite de pruebas unitarias `game/tests/unit/test_start_menu_and_equipment.gd` y ejecutar `.\test.cmd`.
- [x] **T05**: Auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` y `specs/09-visual-equipment-and-clavat-stats/spec.md` como Completado.
