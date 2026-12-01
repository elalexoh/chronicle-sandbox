class_name InventoryCore
extends RefCounted
## Núcleo puro de inventario del jugador (FFCC: Ring of Fates).
## Gestiona Guiles, Bolsa de Magicite (con capacidad máxima compartida, ej. 10 esferas),
## Consumibles y Materiales de Forja (con tope por ranura de 99).

var _config: LootDropConfig
var _gil_balance: int = 0
var _magicite_counts: Dictionary = {}
var _item_counts: Dictionary = {}
var infinite_magicite: bool = false


func _init(config: LootDropConfig = null) -> void:
	_config = config if config != null else LootDropConfig.new()


func can_add_item(category: String, item_id: String, amount: int) -> bool:
	if _config == null or amount <= 0 or item_id == "":
		return false

	match category:
		LootDropConfig.CATEGORY_GIL:
			return _gil_balance < _config.max_gil_balance
		LootDropConfig.CATEGORY_MAGICITE:
			return (get_total_magicite_count() + amount) <= _config.max_magicite_capacity
		LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.CATEGORY_MATERIAL:
			var current_count: int = get_item_count(item_id)
			return (current_count + amount) <= _config.max_item_stack
		_:
			return false


func add_item(category: String, item_id: String, amount: int) -> bool:
	if not can_add_item(category, item_id, amount):
		return false

	match category:
		LootDropConfig.CATEGORY_GIL:
			_gil_balance = mini(_config.max_gil_balance, _gil_balance + amount)
			return true
		LootDropConfig.CATEGORY_MAGICITE:
			var current_mag: int = get_magicite_count(item_id)
			_magicite_counts[item_id] = current_mag + amount
			return true
		LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.CATEGORY_MATERIAL:
			var current_item: int = get_item_count(item_id)
			_item_counts[item_id] = current_item + amount
			return true
		_:
			return false


func get_gil() -> int:
	return _gil_balance


func spend_gil(amount: int) -> bool:
	if amount <= 0 or _gil_balance < amount:
		return false
	_gil_balance -= amount
	return true


func get_magicite_count(item_id: String) -> int:
	return int(_magicite_counts.get(item_id, 0))


func consume_magicite(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or item_id == "":
		return false
	if infinite_magicite:
		if get_magicite_count(item_id) < amount:
			_magicite_counts[item_id] = maxi(2, amount)
		return true
	var current_c: int = get_magicite_count(item_id)
	if current_c < amount:
		return false
	_magicite_counts[item_id] = current_c - amount
	return true


func ensure_minimum_magicite_for_testing(min_per_type: int = 2, make_infinite: bool = false) -> void:
	if make_infinite:
		infinite_magicite = true
	var types: Array[String] = [
		LootDropConfig.ITEM_MAGICITE_PYRA,
		LootDropConfig.ITEM_MAGICITE_CRIO,
		LootDropConfig.ITEM_MAGICITE_FULGOR,
		LootDropConfig.ITEM_MAGICITE_CEFIRO,
		LootDropConfig.ITEM_MAGICITE_VITA,
		LootDropConfig.ITEM_MAGICITE_GRAVITAS,
		LootDropConfig.ITEM_MAGICITE_LUMEN
	]
	for t in types:
		var current_c: int = get_magicite_count(t)
		if current_c < min_per_type:
			var needed: int = min_per_type - current_c
			if infinite_magicite:
				_magicite_counts[t] = min_per_type
			else:
				add_item(LootDropConfig.CATEGORY_MAGICITE, t, needed)


func get_total_magicite_count() -> int:
	var total: int = 0
	for key in _magicite_counts.keys():
		total += int(_magicite_counts[key])
	return total


func get_max_magicite_capacity() -> int:
	if _config == null:
		return 10
	return _config.max_magicite_capacity


func get_item_count(item_id: String) -> int:
	return int(_item_counts.get(item_id, 0))


func consume_consumable(item_id: String, amount: int = 1) -> bool:
	return _consume_stackable_item(item_id, amount)


func consume_material(item_id: String, amount: int = 1) -> bool:
	return _consume_stackable_item(item_id, amount)


func _consume_stackable_item(item_id: String, amount: int) -> bool:
	if amount <= 0 or item_id == "":
		return false
	var current_c: int = get_item_count(item_id)
	if current_c < amount:
		return false
	_item_counts[item_id] = current_c - amount
	return true


func ensure_starter_consumables_for_testing() -> void:
	if get_item_count(LootDropConfig.ITEM_POTION) < 2:
		add_item(LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.ITEM_POTION, 2 - get_item_count(LootDropConfig.ITEM_POTION))
	if get_item_count(LootDropConfig.ITEM_HI_POTION) < 1:
		add_item(LootDropConfig.CATEGORY_CONSUMABLE, LootDropConfig.ITEM_HI_POTION, 1)
	if _gil_balance == 0:
		add_item(LootDropConfig.CATEGORY_GIL, LootDropConfig.ITEM_GIL, 150)


func format_hud_summary() -> String:
	var fire_c: int = get_magicite_count(LootDropConfig.ITEM_MAGICITE_FIRE)
	var bliz_c: int = get_magicite_count(LootDropConfig.ITEM_MAGICITE_BLIZZARD)
	var thun_c: int = get_magicite_count(LootDropConfig.ITEM_MAGICITE_THUNDER)
	var cure_c: int = get_magicite_count(LootDropConfig.ITEM_MAGICITE_CURE)
	var pot_c: int = get_item_count(LootDropConfig.ITEM_POTION)
	var bronze_c: int = get_item_count(LootDropConfig.ITEM_BRONZE_SHARD)
	var crystal_c: int = get_item_count(LootDropConfig.ITEM_CRYSTAL_ORE)

	return (
		"Gil: %d | Magicite: %d/%d (F:%d B:%d T:%d C:%d) | Bolsa: Pot:%d Brz:%d Cry:%d"
		% [
			_gil_balance,
			get_total_magicite_count(),
			get_max_magicite_capacity(),
			fire_c,
			bliz_c,
			thun_c,
			cure_c,
			pot_c,
			bronze_c,
			crystal_c
		]
	)


static func get_ui_item_catalog() -> Array[Dictionary]:
	return [
		{"id": LootDropConfig.ITEM_POTION, "name": "Potion (+45 HP)", "usable": true},
		{"id": LootDropConfig.ITEM_HI_POTION, "name": "Hi-Potion (+100 HP)", "usable": true},
		{"id": LootDropConfig.ITEM_BRONZE_SHARD, "name": "Fragmento de Bronce", "usable": false},
		{"id": LootDropConfig.ITEM_CRYSTAL_ORE, "name": "Mineral de Cristal", "usable": false},
	]


func get_ui_inventory_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_def in get_ui_item_catalog():
		var item_id: String = str(item_def["id"])
		var count: int = get_item_count(item_id)
		if count > 0 or bool(item_def["usable"]):
			entries.append({
				"id": item_id,
				"name": str(item_def["name"]),
				"count": count,
				"usable": bool(item_def["usable"]),
			})
	return entries
