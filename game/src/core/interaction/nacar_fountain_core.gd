class_name NacarFountainCore
extends RefCounted
## Regla pura para Fuentes de Nácar en salas de puzzle:
## garantiza cargas mínimas de un elemento mágico sin exceder la capacidad de InventoryCore.


static func resolve_magicite_item_id(raw_element: String) -> String:
	var normalized: String = ElementalReceptorCore.normalize_element(raw_element)
	match normalized:
		MagicSpellConfig.SPELL_PYRA:
			return LootDropConfig.ITEM_MAGICITE_PYRA
		MagicSpellConfig.SPELL_CRIO:
			return LootDropConfig.ITEM_MAGICITE_CRIO
		MagicSpellConfig.SPELL_FULGOR:
			return LootDropConfig.ITEM_MAGICITE_FULGOR
		MagicSpellConfig.SPELL_CEFIRO:
			return LootDropConfig.ITEM_MAGICITE_CEFIRO
		MagicSpellConfig.SPELL_VITA:
			return LootDropConfig.ITEM_MAGICITE_VITA
		MagicSpellConfig.SPELL_GRAVITAS:
			return LootDropConfig.ITEM_MAGICITE_GRAVITAS
		MagicSpellConfig.SPELL_LUMEN:
			return LootDropConfig.ITEM_MAGICITE_LUMEN
		_:
			return ""


static func refill_element(inventory: InventoryCore, magicite_item_id: String, min_charges: int = 3) -> int:
	if inventory == null or magicite_item_id == "" or min_charges <= 0:
		return 0

	var current: int = inventory.get_magicite_count(magicite_item_id)
	if current >= min_charges:
		return 0

	var needed: int = min_charges - current
	var added: int = 0
	for _i in range(needed):
		if inventory.add_item(LootDropConfig.CATEGORY_MAGICITE, magicite_item_id, 1):
			added += 1
		else:
			break
	return added
