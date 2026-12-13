class_name TreasureChestCore
extends RefCounted
## Núcleo puro de cofre de tesoro reutilizable (Clean Core, sin SceneTree).
## Otorga una recompensa configurable (por defecto una Poción) a InventoryCore y evita doble apertura.

var _chest_id: String
var _reward_category: String
var _reward_item_id: String
var _reward_amount: int
var _is_opened: bool = false


func _init(
	chest_id: String = "hidden_potion_chest",
	reward_category: String = LootDropConfig.CATEGORY_CONSUMABLE,
	reward_item_id: String = LootDropConfig.ITEM_POTION,
	reward_amount: int = 1
) -> void:
	_chest_id = chest_id if chest_id != "" else "hidden_potion_chest"
	_reward_category = reward_category if reward_category != "" else LootDropConfig.CATEGORY_CONSUMABLE
	_reward_item_id = reward_item_id if reward_item_id != "" else LootDropConfig.ITEM_POTION
	_reward_amount = maxi(1, reward_amount)


func get_chest_id() -> String:
	return _chest_id


func get_reward_category() -> String:
	return _reward_category


func get_reward_item_id() -> String:
	return _reward_item_id


func get_reward_amount() -> int:
	return _reward_amount


func is_opened() -> bool:
	return _is_opened


func reset() -> void:
	_is_opened = false


func try_open(inventory: InventoryCore) -> Dictionary:
	if _is_opened:
		return {
			"opened": false,
			"already_opened": true,
			"added_amount": 0,
			"item_id": _reward_item_id,
			"inventory_full": false,
		}

	if inventory == null:
		return {
			"opened": false,
			"already_opened": false,
			"added_amount": 0,
			"item_id": _reward_item_id,
			"inventory_full": false,
		}

	if not inventory.can_add_item(_reward_category, _reward_item_id, _reward_amount):
		return {
			"opened": false,
			"already_opened": false,
			"added_amount": 0,
			"item_id": _reward_item_id,
			"inventory_full": true,
		}

	var added: bool = inventory.add_item(_reward_category, _reward_item_id, _reward_amount)
	if not added:
		return {
			"opened": false,
			"already_opened": false,
			"added_amount": 0,
			"item_id": _reward_item_id,
			"inventory_full": false,
		}

	_is_opened = true
	return {
		"opened": true,
		"already_opened": false,
		"added_amount": _reward_amount,
		"item_id": _reward_item_id,
		"inventory_full": false,
	}
