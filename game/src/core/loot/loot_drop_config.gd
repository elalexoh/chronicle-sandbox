class_name LootDropConfig
extends RefCounted
## Configuración pura de física de rebote (Loot Bounce FX32 a 60 Hz), radios de imán/recolección
## y límites de capacidad de inventario estilo FFCC: Ring of Fates (Nintendo DS).

const FX32_ONE: int = 4096
const NDS_TICK_RATE: float = 60.0

## Categorías de Botín
const CATEGORY_GIL: String = "GIL"
const CATEGORY_MAGICITE: String = "MAGICITE"
const CATEGORY_CONSUMABLE: String = "CONSUMABLE"
const CATEGORY_MATERIAL: String = "MATERIAL"

## IDs de Ítems Estándar (7 Magicites Arcanos + Consumibles/Materiales)
const ITEM_GIL: String = "gil"
const ITEM_MAGICITE_PYRA: String = "magicite_pyra"
const ITEM_MAGICITE_CRIO: String = "magicite_crio"
const ITEM_MAGICITE_FULGOR: String = "magicite_fulgor"
const ITEM_MAGICITE_CEFIRO: String = "magicite_cefiro"
const ITEM_MAGICITE_VITA: String = "magicite_vita"
const ITEM_MAGICITE_GRAVITAS: String = "magicite_gravitas"
const ITEM_MAGICITE_LUMEN: String = "magicite_lumen"

## Aliases de compatibilidad retroactiva
const ITEM_MAGICITE_FIRE: String = ITEM_MAGICITE_PYRA
const ITEM_MAGICITE_BLIZZARD: String = ITEM_MAGICITE_CRIO
const ITEM_MAGICITE_THUNDER: String = ITEM_MAGICITE_FULGOR
const ITEM_MAGICITE_CURE: String = ITEM_MAGICITE_VITA
const ITEM_MAGICITE_CLEAR: String = ITEM_MAGICITE_CEFIRO

const ITEM_POTION: String = "item_potion"
const ITEM_HI_POTION: String = "item_hi_potion"
const ITEM_BRONZE_SHARD: String = "mat_bronze_shard"
const ITEM_CRYSTAL_ORE: String = "mat_crystal_ore"

## Parámetros de Parábola y Rebote a 60 Hz (FX32)
var initial_up_fx32: int = 580
var radial_speed_fx32: int = 96
var gravity_per_frame_fx32: int = 38
var bounce_restitution: float = 0.48
var horizontal_bounce_damping: float = 0.58
var max_bounces: int = 2
var spin_speed_rad_per_sec: float = 3.2

## Radios de Imán y Recolección Automática (metros)
var magnet_radius: float = 1.85
var pickup_radius: float = 0.65
var magnet_speed_mps: float = 7.5

## Límites de Capacidad de InventoryCore
var max_magicite_capacity: int = 10
var max_item_stack: int = 99
var max_gil_balance: int = 999999


static func fx32_to_units(fx32_value: int) -> float:
	return float(fx32_value) / float(FX32_ONE)


static func fx32_per_frame_to_mps(fx32_step: int) -> float:
	return (float(fx32_step) / float(FX32_ONE)) * NDS_TICK_RATE
