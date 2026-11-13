class_name ClavatEquipmentCatalog
extends RefCounted
## Catálogo puro de armas, escudos y cascos/armaduras para la tribu Clavat (FFCC: Ring of Fates).
## Incluye bonificadores de estadísticas (ATK, DEF, MAG, MAX HP) y parámetros de malla/color 3D.

const SLOT_WEAPON: String = "WEAPON"
const SLOT_SHIELD: String = "SHIELD"
const SLOT_ARMOR: String = "ARMOR"

const WEAPON_BRONZE_SWORD: String = "bronze_sword"
const WEAPON_IRON_GLADIUS: String = "iron_gladius"
const WEAPON_CRIMSON_BRAND: String = "crimson_brand"

const SHIELD_WOODEN_BUCKLER: String = "wooden_buckler"
const SHIELD_MYTHRIL_SHIELD: String = "mythril_shield"

const ARMOR_TRAVELER_TUNIC: String = "traveler_tunic"
const ARMOR_KNIGHT_HELM: String = "knight_helm"


static func get_all_equipment_ids() -> Array[String]:
	return [
		WEAPON_BRONZE_SWORD,
		WEAPON_IRON_GLADIUS,
		WEAPON_CRIMSON_BRAND,
		SHIELD_WOODEN_BUCKLER,
		SHIELD_MYTHRIL_SHIELD,
		ARMOR_TRAVELER_TUNIC,
		ARMOR_KNIGHT_HELM
	]


static func get_item_data(equip_id: String) -> Dictionary:
	match equip_id:
		WEAPON_BRONZE_SWORD:
			return {
				"id": WEAPON_BRONZE_SWORD,
				"slot": SLOT_WEAPON,
				"display_name": "Bronze Sword",
				"description": "Espada inicial de bronce equilibrada para aventureros Clavat.",
				"atk_bonus": 0,
				"def_bonus": 0,
				"mag_bonus": 0,
				"hp_bonus": 0,
				"blade_color": Color(0.84, 0.68, 0.45, 1.0),
				"guard_color": Color(0.62, 0.44, 0.22, 1.0),
				"blade_scale": Vector3(1.0, 1.0, 1.0)
			}
		WEAPON_IRON_GLADIUS:
			return {
				"id": WEAPON_IRON_GLADIUS,
				"slot": SLOT_WEAPON,
				"display_name": "Iron Gladius",
				"description": "Hoja de acero templado (+8 ATK).",
				"atk_bonus": 8,
				"def_bonus": 0,
				"mag_bonus": 0,
				"hp_bonus": 0,
				"blade_color": Color(0.88, 0.94, 1.0, 1.0),
				"guard_color": Color(0.85, 0.72, 0.24, 1.0),
				"blade_scale": Vector3(1.18, 1.15, 1.15)
			}
		WEAPON_CRIMSON_BRAND:
			return {
				"id": WEAPON_CRIMSON_BRAND,
				"slot": SLOT_WEAPON,
				"display_name": "Crimson Brand",
				"description": "Espada rúnica imbuida en cristal de fuego (+16 ATK, +6 MAG).",
				"atk_bonus": 16,
				"def_bonus": 0,
				"mag_bonus": 6,
				"hp_bonus": 0,
				"blade_color": Color(1.0, 0.26, 0.22, 1.0),
				"guard_color": Color(0.98, 0.82, 0.25, 1.0),
				"blade_scale": Vector3(1.35, 1.28, 1.25)
			}
		SHIELD_WOODEN_BUCKLER:
			return {
				"id": SHIELD_WOODEN_BUCKLER,
				"slot": SLOT_SHIELD,
				"display_name": "Wooden Buckler",
				"description": "Rodela ligera tradicional de la aldea Clavat.",
				"atk_bonus": 0,
				"def_bonus": 0,
				"mag_bonus": 0,
				"hp_bonus": 0,
				"shield_color": Color(0.28, 0.45, 0.78, 1.0),
				"shield_scale": Vector3(1.0, 1.0, 1.0)
			}
		SHIELD_MYTHRIL_SHIELD:
			return {
				"id": SHIELD_MYTHRIL_SHIELD,
				"slot": SLOT_SHIELD,
				"display_name": "Mythril Shield",
				"description": "Escudo reluciente de mitrilo (+7 DEF, +3 MAG).",
				"atk_bonus": 0,
				"def_bonus": 7,
				"mag_bonus": 3,
				"hp_bonus": 0,
				"shield_color": Color(0.38, 0.92, 1.0, 1.0),
				"shield_scale": Vector3(1.28, 1.15, 1.28)
			}
		ARMOR_KNIGHT_HELM:
			return {
				"id": ARMOR_KNIGHT_HELM,
				"slot": SLOT_ARMOR,
				"display_name": "Clavat Knight Crest",
				"description": "Diadema y armadura real de guardia Clavat (+6 DEF, +30 MAX HP).",
				"atk_bonus": 0,
				"def_bonus": 6,
				"mag_bonus": 0,
				"hp_bonus": 30,
				"show_helm": true,
				"helm_color": Color(0.95, 0.82, 0.28, 1.0)
			}
		_:
			return {
				"id": ARMOR_TRAVELER_TUNIC,
				"slot": SLOT_ARMOR,
				"display_name": "Traveler Tunic",
				"description": "Atuendo cómodo de viajero Clavat.",
				"atk_bonus": 0,
				"def_bonus": 0,
				"mag_bonus": 0,
				"hp_bonus": 0,
				"show_helm": false,
				"helm_color": Color(0.85, 0.75, 0.35, 1.0)
			}
