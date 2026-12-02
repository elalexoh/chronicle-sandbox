# Plan 118: Arquitectura Técnica — Tienda y Forja (`ShopCore` / `BlacksmithCore` + UI)

- **Spec Asociada**: [spec.md](file:///C:/Users/alexa/.gemini/antigravity/worktrees/2830e2f4-94ba-4c89-840e-aa4194e1d8b2/swarm-shop-dev-37f03896/specs/118-shop-and-blacksmith/spec.md)

---

## 1. Arquitectura y Archivos Afectados

### 1.1 Extensión Mínima de `InventoryCore`
- Archivo: `game/src/core/loot/inventory_core.gd`
- Añadir:
  - `spend_gil(amount: int) -> bool`: valida `amount > 0` y `_gil_balance >= amount`, descuenta y retorna `true`.
  - `consume_material(item_id: String, amount: int = 1) -> bool`: delega en helper interno compartido `_consume_stackable_item(item_id, amount)` junto con `consume_consumable`.

### 1.2 Núcleo de Economía (`game/src/core/economy/`)
- **`game/src/core/economy/shop_core.gd`** (`class_name ShopCore extends RefCounted`):
  - Recibe `InventoryCore` en `_init` (opcional, configurable con `set_inventory`).
  - Señales: `purchase_succeeded`, `purchase_failed`, `catalog_changed`, `cursor_changed`.
  - Métodos: `create_default_village_catalog()`, `set_catalog()`, `get_catalog()`, `get_item()`, `can_buy()`, `buy_item()`, `move_cursor()`, `get_cursor_index()`, `get_selected_item()`.
- **`game/src/core/economy/blacksmith_core.gd`** (`class_name BlacksmithCore extends RefCounted`):
  - Recibe `InventoryCore` y `PartyRosterCore` en `_init`.
  - Señales: `forge_succeeded`, `forge_failed`, `target_member_changed`, `cursor_changed`.
  - Métodos: `create_default_recipes()`, `set_recipes()`, `get_recipes()`, `get_recipe()`, `set_target_member_id()`, `toggle_target_member()`, `get_target_member_id()`, `get_target_stats()`, `is_owned_by_member()`, `is_equipped_by_member()`, `can_craft()`, `craft_and_equip()`, `equip_owned()`, `move_cursor()`, `get_cursor_index()`, `get_selected_recipe()`.

### 1.3 Adaptador UI y Conexión con Diálogo
- **`game/src/adapters/ui/godot_shop_blacksmith_ui.gd`** (`class_name GodotShopBlacksmithUI extends Control`):
  - Crea y gestiona un `CanvasLayer` montado vía `HudViewportHostHelper.attach_hud_layer(self, _hud_layer)` en `_ready()` / `setup()` y desmontado en `_exit_tree()` con `HudViewportHostHelper.detach_hud_layer(_hud_layer)`.
  - Expone `open_shop(payload: Dictionary = {})`, `open_forge(payload: Dictionary = {})`, `close()`, `is_open()`, `get_active_mode()`, `handle_dialogue_action(action_id: String, payload: Dictionary = {}) -> bool`, y `handle_input(event: InputEvent) -> bool`.
- **`game/levels/hub_town_prototype/hub_town_prototype.gd`**:
  - Instanciar `InventoryCore` (con `ensure_starter_consumables_for_testing()` si está vacío), `ShopCore`, `BlacksmithCore` y `GodotShopBlacksmithUI`.
  - Conectar `_dialogue_ui.action_hook_triggered` a `handle_dialogue_action` para `open_shop` y `open_forge`.
  - Delegar `handle_input(event)` cuando `GodotShopBlacksmithUI.is_open()` y pausar movimiento del jugador mientras esté abierto.

### 1.4 Pruebas Unitarias
- **`game/tests/unit/test_shop_and_blacksmith.gd`** (`class_name TestShopAndBlacksmith extends GutTestLite`):
  - Usa `FakeCharacterVisual` (existente en `game/tests/fakes/fake_character_visual.gd` o fake local) para verificar actualizaciones visuales de equipo en Durazno y El Cruzado.
  - Valida todos los casos de éxito y error de `ShopCore`, `BlacksmithCore`, integración con `DialogueCore` y ciclo de vida de `GodotShopBlacksmithUI` con `HudViewportHostHelper`.
