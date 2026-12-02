class_name BlacksmithCore
extends RefCounted
## Núcleo puro de Forja y Mejora de Equipamiento (FFCC: Ring of Fates).
## Permite forjar y equipar armas, escudos y armaduras de ClavatEquipmentCatalog
## usando Guiles y materiales de InventoryCore, soportando a Durazno y El Cruzado.

signal forge_succeeded(equip_id: String, member_id: String, cost_gil: int)
signal forge_failed(equip_id: String, member_id: String, reason: String)
signal target_member_changed(member_id: String)
signal cursor_changed(cursor_index: int)

const REASON_NO_INVENTORY: String = "NO_INVENTORY"
const REASON_NO_ROSTER: String = "NO_ROSTER"
const REASON_INVALID_MEMBER: String = "INVALID_MEMBER"
const REASON_RECIPE_NOT_FOUND: String = "RECIPE_NOT_FOUND"
const REASON_ALREADY_OWNED: String = "ALREADY_OWNED"
const REASON_NOT_OWNED: String = "NOT_OWNED"
const REASON_INSUFFICIENT_GIL: String = "INSUFFICIENT_GIL"
const REASON_INSUFFICIENT_MATERIALS: String = "INSUFFICIENT_MATERIALS"
const REASON_EQUIP_FAILED: String = "EQUIP_FAILED"

var _inventory: InventoryCore
var _party_roster: PartyRosterCore
var _recipes: Array[Dictionary] = []
var _owned_by_member: Dictionary = {}
var _target_member_id: String = ProgressionCore.ROLE_DURAZNO
var _cursor_index: int = 0


func _init(
	inventory: InventoryCore = null,
	party_roster: PartyRosterCore = null,
	initial_recipes: Array[Dictionary] = []
) -> void:
	_inventory = inventory
	_party_roster = party_roster
	_init_starter_ownership()
	if initial_recipes.is_empty():
		set_recipes(create_default_recipes())
	else:
		set_recipes(initial_recipes)


static func create_default_recipes() -> Array[Dictionary]:
	return [
		{
			"equip_id": ClavatEquipmentCatalog.WEAPON_IRON_GLADIUS,
			"price_gil": 120,
			"materials": {
				LootDropConfig.ITEM_BRONZE_SHARD: 2,
			},
		},
		{
			"equip_id": ClavatEquipmentCatalog.WEAPON_CRIMSON_BRAND,
			"price_gil": 320,
			"materials": {
				LootDropConfig.ITEM_BRONZE_SHARD: 3,
				LootDropConfig.ITEM_CRYSTAL_ORE: 2,
			},
		},
		{
			"equip_id": ClavatEquipmentCatalog.SHIELD_MYTHRIL_SHIELD,
			"price_gil": 200,
			"materials": {
				LootDropConfig.ITEM_BRONZE_SHARD: 2,
				LootDropConfig.ITEM_CRYSTAL_ORE: 1,
			},
		},
		{
			"equip_id": ClavatEquipmentCatalog.ARMOR_KNIGHT_HELM,
			"price_gil": 280,
			"materials": {
				LootDropConfig.ITEM_BRONZE_SHARD: 2,
				LootDropConfig.ITEM_CRYSTAL_ORE: 2,
			},
		},
	]


func _init_starter_ownership() -> void:
	for member_id in PartyRosterCore.MEMBER_IDS:
		_owned_by_member[member_id] = {
			ClavatEquipmentCatalog.WEAPON_BRONZE_SWORD: true,
			ClavatEquipmentCatalog.SHIELD_WOODEN_BUCKLER: true,
			ClavatEquipmentCatalog.ARMOR_TRAVELER_TUNIC: true,
		}


func set_inventory(inventory: InventoryCore) -> void:
	_inventory = inventory


func get_inventory() -> InventoryCore:
	return _inventory


func set_party_roster(party_roster: PartyRosterCore) -> void:
	_party_roster = party_roster


func get_party_roster() -> PartyRosterCore:
	return _party_roster


func set_recipes(recipes: Array[Dictionary]) -> void:
	_recipes.clear()
	for r in recipes:
		if not (r is Dictionary):
			continue
		var equip_id: String = str(r.get("equip_id", ""))
		if equip_id.is_empty():
			continue
		var data: Dictionary = ClavatEquipmentCatalog.get_item_data(equip_id)
		if str(data.get("id", "")) != equip_id:
			continue
		_recipes.append(r.duplicate(true))
	if _recipes.is_empty():
		_cursor_index = 0
	else:
		_cursor_index = clampi(_cursor_index, 0, _recipes.size() - 1)


func get_recipes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _recipes:
		var merged: Dictionary = r.duplicate(true)
		var item_data: Dictionary = ClavatEquipmentCatalog.get_item_data(str(r.get("equip_id", "")))
		merged["item_data"] = item_data
		out.append(merged)
	return out


func get_recipe(equip_id: String) -> Dictionary:
	var idx: int = _find_recipe_index(equip_id)
	if idx == -1:
		return {}
	var merged: Dictionary = _recipes[idx].duplicate(true)
	merged["item_data"] = ClavatEquipmentCatalog.get_item_data(equip_id)
	return merged


func set_target_member_id(member_id: String) -> bool:
	if not PartyRosterCore.MEMBER_IDS.has(member_id):
		return false
	if _party_roster != null and _party_roster.get_member_stats(member_id) == null:
		return false
	if _target_member_id != member_id:
		_target_member_id = member_id
		target_member_changed.emit(_target_member_id)
	return true


func toggle_target_member() -> String:
	var ids: Array[String] = PartyRosterCore.MEMBER_IDS
	if ids.is_empty():
		return _target_member_id
	var cur_idx: int = ids.find(_target_member_id)
	var next_id: String = ids[posmod(cur_idx + 1, ids.size())]
	set_target_member_id(next_id)
	return _target_member_id


func get_target_member_id() -> String:
	return _target_member_id


func get_target_stats(member_id: String = "") -> ClavatStatsCore:
	var resolved_id: String = _resolve_member_id(member_id)
	if _party_roster == null:
		return null
	return _party_roster.get_member_stats(resolved_id)


func get_cursor_index() -> int:
	return _cursor_index


func get_selected_recipe() -> Dictionary:
	if _recipes.is_empty() or _cursor_index < 0 or _cursor_index >= _recipes.size():
		return {}
	return get_recipe(str(_recipes[_cursor_index].get("equip_id", "")))


func move_cursor(step_dir: int) -> void:
	if _recipes.is_empty():
		_cursor_index = 0
		return
	_cursor_index = posmod(_cursor_index + step_dir, _recipes.size())
	cursor_changed.emit(_cursor_index)


func is_owned_by_member(equip_id: String, member_id: String = "") -> bool:
	var resolved_id: String = _resolve_member_id(member_id)
	var owned_map: Dictionary = _owned_by_member.get(resolved_id, {})
	if bool(owned_map.get(equip_id, false)):
		return true
	var stats: ClavatStatsCore = get_target_stats(resolved_id)
	return stats != null and stats.is_item_equipped(equip_id)


func is_equipped_by_member(equip_id: String, member_id: String = "") -> bool:
	var stats: ClavatStatsCore = get_target_stats(member_id)
	return stats != null and stats.is_item_equipped(equip_id)


func can_craft(equip_id: String, member_id: String = "") -> Dictionary:
	var resolved_id: String = _resolve_member_id(member_id)
	if _inventory == null:
		return {"ok": false, "reason": REASON_NO_INVENTORY}
	if _party_roster == null:
		return {"ok": false, "reason": REASON_NO_ROSTER}
	if _party_roster.get_member_stats(resolved_id) == null:
		return {"ok": false, "reason": REASON_INVALID_MEMBER}

	var idx: int = _find_recipe_index(equip_id)
	if idx == -1:
		return {"ok": false, "reason": REASON_RECIPE_NOT_FOUND}

	if is_owned_by_member(equip_id, resolved_id):
		return {"ok": false, "reason": REASON_ALREADY_OWNED}

	var recipe: Dictionary = _recipes[idx]
	var price_gil: int = maxi(0, int(recipe.get("price_gil", 0)))
	if _inventory.get_gil() < price_gil:
		return {"ok": false, "reason": REASON_INSUFFICIENT_GIL}

	var materials: Dictionary = recipe.get("materials", {})
	for mat_id_var in materials.keys():
		var mat_id: String = str(mat_id_var)
		var req_qty: int = maxi(0, int(materials[mat_id_var]))
		if req_qty > 0 and _inventory.get_item_count(mat_id) < req_qty:
			return {"ok": false, "reason": REASON_INSUFFICIENT_MATERIALS, "missing_material": mat_id}

	return {"ok": true, "reason": "", "price_gil": price_gil}


func craft_and_equip(equip_id: String, member_id: String = "", auto_equip: bool = true) -> Dictionary:
	var resolved_id: String = _resolve_member_id(member_id)
	var check: Dictionary = can_craft(equip_id, resolved_id)
	if not bool(check.get("ok", false)):
		var reason: String = str(check.get("reason", ""))
		forge_failed.emit(equip_id, resolved_id, reason)
		return {
			"ok": false,
			"reason": reason,
			"equip_id": equip_id,
			"member_id": resolved_id,
			"cost_gil": 0,
		}

	var recipe: Dictionary = _recipes[_find_recipe_index(equip_id)]
	var price_gil: int = maxi(0, int(recipe.get("price_gil", 0)))
	var materials: Dictionary = recipe.get("materials", {})

	if price_gil > 0 and not _inventory.spend_gil(price_gil):
		forge_failed.emit(equip_id, resolved_id, REASON_INSUFFICIENT_GIL)
		return {
			"ok": false,
			"reason": REASON_INSUFFICIENT_GIL,
			"equip_id": equip_id,
			"member_id": resolved_id,
			"cost_gil": 0,
		}

	for mat_id_var in materials.keys():
		var mat_id: String = str(mat_id_var)
		var req_qty: int = maxi(0, int(materials[mat_id_var]))
		if req_qty > 0:
			_inventory.consume_material(mat_id, req_qty)

	if not _owned_by_member.has(resolved_id):
		_owned_by_member[resolved_id] = {}
	(_owned_by_member[resolved_id] as Dictionary)[equip_id] = true

	var equipped: bool = false
	if auto_equip:
		var stats: ClavatStatsCore = get_target_stats(resolved_id)
		equipped = stats != null and stats.equip_item(equip_id)

	forge_succeeded.emit(equip_id, resolved_id, price_gil)
	return {
		"ok": true,
		"reason": "",
		"equip_id": equip_id,
		"member_id": resolved_id,
		"cost_gil": price_gil,
		"equipped": equipped,
	}


func equip_owned(equip_id: String, member_id: String = "") -> Dictionary:
	var resolved_id: String = _resolve_member_id(member_id)
	if not is_owned_by_member(equip_id, resolved_id):
		forge_failed.emit(equip_id, resolved_id, REASON_NOT_OWNED)
		return {"ok": false, "reason": REASON_NOT_OWNED, "equip_id": equip_id, "member_id": resolved_id}
	var stats: ClavatStatsCore = get_target_stats(resolved_id)
	if stats == null or not stats.equip_item(equip_id):
		forge_failed.emit(equip_id, resolved_id, REASON_EQUIP_FAILED)
		return {"ok": false, "reason": REASON_EQUIP_FAILED, "equip_id": equip_id, "member_id": resolved_id}
	return {"ok": true, "reason": "", "equip_id": equip_id, "member_id": resolved_id}


func _resolve_member_id(member_id: String) -> String:
	return _target_member_id if member_id.is_empty() else member_id


func _find_recipe_index(equip_id: String) -> int:
	for i in range(_recipes.size()):
		if str(_recipes[i].get("equip_id", "")) == equip_id:
			return i
	return -1


static func get_material_display_name(mat_id: String) -> String:
	match mat_id:
		LootDropConfig.ITEM_BRONZE_SHARD:
			return "Fragmento de Bronce"
		LootDropConfig.ITEM_CRYSTAL_ORE:
			return "Mineral de Cristal"
		_:
			return mat_id.replace("_", " ").capitalize()


static func format_materials_summary(materials: Dictionary) -> String:
	var parts: Array[String] = []
	for mat_id_var in materials.keys():
		var mat_id: String = str(mat_id_var)
		var qty: int = int(materials[mat_id_var])
		parts.append("%dx %s" % [qty, get_material_display_name(mat_id)])
	return ", ".join(parts)
