# Tasks 118: Tienda de Consumibles y Forja del Herrero

- [x] **T1**: Crear `spec.md`, `plan.md` y `tasks.md` en `specs/118-shop-and-blacksmith/`.
- [x] **T2**: Extender `InventoryCore` (`game/src/core/loot/inventory_core.gd`) con `spend_gil(amount: int) -> bool` y `consume_material(item_id: String, amount: int = 1) -> bool` sin duplicar lógica.
- [x] **T3**: Implementar `ShopCore` en `game/src/core/economy/shop_core.gd` (puro `RefCounted`, tipado estricto, catálogo por defecto, validaciones de fondos/stock/bolsa).
- [x] **T4**: Implementar `BlacksmithCore` en `game/src/core/economy/blacksmith_core.gd` (puro `RefCounted`, tipado estricto, recetas sobre `ClavatEquipmentCatalog`, soporte dual para Durazno y El Cruzado vía `PartyRosterCore`).
- [x] **T5**: Implementar `GodotShopBlacksmithUI` en `game/src/adapters/ui/godot_shop_blacksmith_ui.gd` usando `HudViewportHostHelper` y hooks para `DialogueCore` (`open_shop` / `open_forge`).
- [x] **T6**: Conectar `GodotShopBlacksmithUI` en `game/levels/hub_town_prototype/hub_town_prototype.gd`.
- [x] **T7**: Escribir pruebas unitarias headless con fakes en `game/tests/unit/test_shop_and_blacksmith.gd` y verificar `.\test.cmd` en verde.
- [x] **T8**: Actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
