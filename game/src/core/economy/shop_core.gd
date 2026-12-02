class_name ShopCore
extends RefCounted
## Núcleo puro de Tienda de Consumibles y Materiales (FFCC: Ring of Fates).
## Gestiona catálogo de precios/stock, navegación por cursor y compras atómicas contra InventoryCore.

signal purchase_succeeded(item_id: String, quantity: int, total_cost: int)
signal purchase_failed(item_id: String, reason: String)
signal catalog_changed()
signal cursor_changed(cursor_index: int)

const REASON_INVALID_QUANTITY: String = "INVALID_QUANTITY"
const REASON_ITEM_NOT_FOUND: String = "ITEM_NOT_FOUND"
const REASON_OUT_OF_STOCK: String = "OUT_OF_STOCK"
const REASON_INSUFFICIENT_GIL: String = "INSUFFICIENT_GIL"
const REASON_BAG_FULL: String = "BAG_FULL"
const REASON_NO_INVENTORY: String = "NO_INVENTORY"

var _inventory: InventoryCore
var _catalog: Array[Dictionary] = []
var _cursor_index: int = 0


func _init(inventory: InventoryCore = null, initial_catalog: Array[Dictionary] = []) -> void:
	_inventory = inventory
	if initial_catalog.is_empty():
		set_catalog(create_default_village_catalog())
	else:
		set_catalog(initial_catalog)


static func create_default_village_catalog() -> Array[Dictionary]:
	return [
		{
			"id": LootDropConfig.ITEM_POTION,
			"category": LootDropConfig.CATEGORY_CONSUMABLE,
			"display_name": "Poción",
			"description": "Restaura 50 HP a un miembro del grupo.",
			"price_gil": 30,
			"stock": -1,
		},
		{
			"id": LootDropConfig.ITEM_HI_POTION,
			"category": LootDropConfig.CATEGORY_CONSUMABLE,
			"display_name": "Ultrapoción",
			"description": "Restaura 150 HP a un miembro del grupo.",
			"price_gil": 100,
			"stock": -1,
		},
		{
			"id": LootDropConfig.ITEM_BRONZE_SHARD,
			"category": LootDropConfig.CATEGORY_MATERIAL,
			"display_name": "Esquirla de Bronce",
			"description": "Material básico de forja para armas y escudos.",
			"price_gil": 60,
			"stock": 10,
		},
		{
			"id": LootDropConfig.ITEM_CRYSTAL_ORE,
			"category": LootDropConfig.CATEGORY_MATERIAL,
			"display_name": "Mineral de Cristal",
			"description": "Mena arcana para forjar equipamiento avanzado.",
			"price_gil": 150,
			"stock": 5,
		},
	]


func set_inventory(inventory: InventoryCore) -> void:
	_inventory = inventory


func get_inventory() -> InventoryCore:
	return _inventory


func set_catalog(items: Array[Dictionary]) -> void:
	_catalog.clear()
	for entry in items:
		if not (entry is Dictionary):
			continue
		var item_id: String = str(entry.get("id", ""))
		if item_id.is_empty():
			continue
		_catalog.append(entry.duplicate(true))
	if _catalog.is_empty():
		_cursor_index = 0
	else:
		_cursor_index = clampi(_cursor_index, 0, _catalog.size() - 1)
	catalog_changed.emit()


func get_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _catalog:
		out.append(entry.duplicate(true))
	return out


func get_item(item_id: String) -> Dictionary:
	var idx: int = _find_item_index(item_id)
	if idx == -1:
		return {}
	return _catalog[idx].duplicate(true)


func get_cursor_index() -> int:
	return _cursor_index


func get_selected_item() -> Dictionary:
	if _catalog.is_empty() or _cursor_index < 0 or _cursor_index >= _catalog.size():
		return {}
	return _catalog[_cursor_index].duplicate(true)


func move_cursor(step_dir: int) -> void:
	if _catalog.is_empty():
		_cursor_index = 0
		return
	_cursor_index = posmod(_cursor_index + step_dir, _catalog.size())
	cursor_changed.emit(_cursor_index)


func can_buy(item_id: String, quantity: int = 1) -> Dictionary:
	if _inventory == null:
		return {"ok": false, "reason": REASON_NO_INVENTORY, "total_cost": 0}
	if quantity <= 0:
		return {"ok": false, "reason": REASON_INVALID_QUANTITY, "total_cost": 0}

	var idx: int = _find_item_index(item_id)
	if idx == -1:
		return {"ok": false, "reason": REASON_ITEM_NOT_FOUND, "total_cost": 0}

	var entry: Dictionary = _catalog[idx]
	var stock: int = int(entry.get("stock", -1))
	if stock >= 0 and stock < quantity:
		return {"ok": false, "reason": REASON_OUT_OF_STOCK, "total_cost": 0}

	var unit_price: int = maxi(0, int(entry.get("price_gil", 0)))
	var total_cost: int = unit_price * quantity
	if _inventory.get_gil() < total_cost:
		return {"ok": false, "reason": REASON_INSUFFICIENT_GIL, "total_cost": total_cost}

	var category: String = str(entry.get("category", LootDropConfig.CATEGORY_CONSUMABLE))
	if not _inventory.can_add_item(category, item_id, quantity):
		return {"ok": false, "reason": REASON_BAG_FULL, "total_cost": total_cost}

	return {"ok": true, "reason": "", "total_cost": total_cost}


func buy_item(item_id: String, quantity: int = 1) -> Dictionary:
	var check: Dictionary = can_buy(item_id, quantity)
	if not bool(check.get("ok", false)):
		var reason: String = str(check.get("reason", ""))
		purchase_failed.emit(item_id, reason)
		return {
			"ok": false,
			"reason": reason,
			"item_id": item_id,
			"quantity": quantity,
			"total_cost": int(check.get("total_cost", 0)),
			"remaining_gil": _inventory.get_gil() if _inventory != null else 0,
		}

	var idx: int = _find_item_index(item_id)
	var entry: Dictionary = _catalog[idx]
	var total_cost: int = int(check.get("total_cost", 0))
	var category: String = str(entry.get("category", LootDropConfig.CATEGORY_CONSUMABLE))

	if total_cost > 0 and not _inventory.spend_gil(total_cost):
		purchase_failed.emit(item_id, REASON_INSUFFICIENT_GIL)
		return {
			"ok": false,
			"reason": REASON_INSUFFICIENT_GIL,
			"item_id": item_id,
			"quantity": quantity,
			"total_cost": total_cost,
			"remaining_gil": _inventory.get_gil(),
		}

	if not _inventory.add_item(category, item_id, quantity):
		if total_cost > 0:
			_inventory.add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, total_cost)
		purchase_failed.emit(item_id, REASON_BAG_FULL)
		return {
			"ok": false,
			"reason": REASON_BAG_FULL,
			"item_id": item_id,
			"quantity": quantity,
			"total_cost": total_cost,
			"remaining_gil": _inventory.get_gil(),
		}

	var stock: int = int(entry.get("stock", -1))
	if stock >= 0:
		entry["stock"] = stock - quantity
		_catalog[idx] = entry
		catalog_changed.emit()

	purchase_succeeded.emit(item_id, quantity, total_cost)
	return {
		"ok": true,
		"reason": "",
		"item_id": item_id,
		"quantity": quantity,
		"total_cost": total_cost,
		"remaining_gil": _inventory.get_gil(),
	}


func _find_item_index(item_id: String) -> int:
	for i in range(_catalog.size()):
		if str(_catalog[i].get("id", "")) == item_id:
			return i
	return -1
