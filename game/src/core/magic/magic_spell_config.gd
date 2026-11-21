class_name MagicSpellConfig
extends RefCounted
## Configuración pura del Sistema de Magia con [Y] (Target Ring), Fijación con [L] (Ring Lock)
## y Tabla de Combinación de Hechizos (Spell Stacking) estilo FFCC: Ring of Fates (Nintendo DS).

const FX32_ONE: int = 4096
const NDS_TICK_RATE: float = 60.0

## IDs de Hechizos Resueltos (7 Elementos Arcanos)
const SPELL_PYRA: String = "PYRA"
const SPELL_CRIO: String = "CRIO"
const SPELL_FULGOR: String = "FULGOR"
const SPELL_CEFIRO: String = "CEFIRO"
const SPELL_VITA: String = "VITA"
const SPELL_GRAVITAS: String = "GRAVITAS"
const SPELL_LUMEN: String = "LUMEN"

## Aliases de compatibilidad
const SPELL_FIRE: String = SPELL_PYRA
const SPELL_FIRA: String = "PYRA_II"
const SPELL_FIRAGA: String = "PYRA_III"
const SPELL_BLIZZARD: String = SPELL_CRIO
const SPELL_BLIZZARA: String = "CRIO_II"
const SPELL_BLIZZAGA: String = "CRIO_III"
const SPELL_THUNDER: String = SPELL_FULGOR
const SPELL_THUNDARA: String = "FULGOR_II"
const SPELL_THUNDAGA: String = "FULGOR_III"
const SPELL_CURE: String = SPELL_VITA
const SPELL_CURA: String = "VITA_II"
const SPELL_CURAGA: String = "VITA_III"
const SPELL_CLEAR: String = SPELL_CEFIRO
const SPELL_GRAVITY: String = SPELL_GRAVITAS
const SPELL_HOLY: String = SPELL_LUMEN

## Parámetros de Movimiento y Apilamiento del Target Ring (60 Hz / FX32)
var ring_spawn_forward_offset: float = 1.65
var max_ring_distance: float = 5.50
var ring_move_speed_fx32: int = 410
var stack_snap_radius: float = 1.35
var max_locked_rings: int = 2
var dpad_deadzone: float = 0.20

## Coordenada y radio del Altar/Cristal Elemental en la Plaza Central del Test Arena
var elemental_altar_enabled: bool = true
var elemental_altar_position: Vector3 = Vector3(0.0, 0.0, 0.0)
var elemental_altar_radius: float = 1.65


static func fx32_per_frame_to_mps(fx32_step: int) -> float:
	return (float(fx32_step) / float(FX32_ONE)) * NDS_TICK_RATE


static func get_magicite_cycle_order() -> Array[String]:
	return [
		LootDropConfig.ITEM_MAGICITE_PYRA,
		LootDropConfig.ITEM_MAGICITE_CRIO,
		LootDropConfig.ITEM_MAGICITE_FULGOR,
		LootDropConfig.ITEM_MAGICITE_CEFIRO,
		LootDropConfig.ITEM_MAGICITE_VITA,
		LootDropConfig.ITEM_MAGICITE_GRAVITAS,
		LootDropConfig.ITEM_MAGICITE_LUMEN
	]


static func get_magicite_short_name(item_id: String) -> String:
	match item_id:
		LootDropConfig.ITEM_MAGICITE_PYRA:
			return "Pyra"
		LootDropConfig.ITEM_MAGICITE_CRIO:
			return "Crio"
		LootDropConfig.ITEM_MAGICITE_FULGOR:
			return "Fulgor"
		LootDropConfig.ITEM_MAGICITE_CEFIRO:
			return "Céfiro"
		LootDropConfig.ITEM_MAGICITE_VITA:
			return "Vita"
		LootDropConfig.ITEM_MAGICITE_GRAVITAS:
			return "Gravitas"
		LootDropConfig.ITEM_MAGICITE_LUMEN:
			return "Lumen"
		_:
			return "Magicite"


func resolve_stacked_spell(item_ids: Array[String]) -> Dictionary:
	if item_ids.is_empty():
		return _make_spell_entry(SPELL_PYRA, "Pyra", "PYRA", 28, 0, 1.65, 1434, 3, false)

	var pyra_c: int = 0
	var crio_c: int = 0
	var fulgor_c: int = 0
	var cefiro_c: int = 0
	var vita_c: int = 0
	var gravitas_c: int = 0
	var lumen_c: int = 0

	for id in item_ids:
		match id:
			LootDropConfig.ITEM_MAGICITE_PYRA:
				pyra_c += 1
			LootDropConfig.ITEM_MAGICITE_CRIO:
				crio_c += 1
			LootDropConfig.ITEM_MAGICITE_FULGOR:
				fulgor_c += 1
			LootDropConfig.ITEM_MAGICITE_CEFIRO:
				cefiro_c += 1
			LootDropConfig.ITEM_MAGICITE_VITA:
				vita_c += 1
			LootDropConfig.ITEM_MAGICITE_GRAVITAS:
				gravitas_c += 1
			LootDropConfig.ITEM_MAGICITE_LUMEN:
				lumen_c += 1

	var total: int = item_ids.size()

	# Hechizos arcanos directos avanzados
	if gravitas_c > 0:
		return _make_spell_entry(SPELL_GRAVITAS, "Gravitas", "GRAVITAS", 72, 0, 2.75, 2253, 5, true)
	if lumen_c > 0:
		return _make_spell_entry(SPELL_LUMEN, "Lumen", "LUMEN", 85, 25, 2.85, 2458, 6, true)

	var has_attack_elem: bool = (pyra_c > 0 or crio_c > 0 or fulgor_c > 0 or cefiro_c > 0)

	## 1. Fusiones Mixtas Especiales:
	##    - Ataque Elemental + Vita -> LUMEN
	if has_attack_elem and vita_c > 0:
		return _make_spell_entry(SPELL_LUMEN, "Lumen", "LUMEN", 85, 25, 2.85, 2458, 6, true)

	##    - Dos o más elementos ofensivos distintos -> GRAVITAS
	var distinct_attack_elems: int = (1 if pyra_c > 0 else 0) + (1 if crio_c > 0 else 0) + (1 if fulgor_c > 0 else 0) + (1 if cefiro_c > 0 else 0)
	if distinct_attack_elems >= 2:
		return _make_spell_entry(SPELL_GRAVITAS, "Gravitas", "GRAVITAS", 72, 0, 2.75, 2253, 5, true)

	## 2. Escalamiento elemental directo
	if pyra_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_FIRAGA, "Pyra III", "PYRA", 95, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_FIRA, "Pyra II", "PYRA", 58, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_PYRA, "Pyra", "PYRA", 28, 0, 1.65, 1434, 3, false)

	if crio_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_BLIZZAGA, "Crio III", "CRIO", 95, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_BLIZZARA, "Crio II", "CRIO", 58, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_CRIO, "Crio", "CRIO", 28, 0, 1.65, 1434, 3, false)

	if fulgor_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_THUNDAGA, "Fulgor III", "FULGOR", 98, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_THUNDARA, "Fulgor II", "FULGOR", 62, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_FULGOR, "Fulgor", "FULGOR", 30, 0, 1.65, 1434, 3, false)

	if cefiro_c > 0:
		return _make_spell_entry(SPELL_CEFIRO, "Céfiro", "CEFIRO", 26, 0, 2.20, 1850, 4, false)

	if vita_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_CURAGA, "Vita III", "VITA", 0, 120, 3.20, 0, 0, true)
		elif total == 2:
			return _make_spell_entry(SPELL_CURA, "Vita II", "VITA", 0, 75, 2.60, 0, 0, true)
		return _make_spell_entry(SPELL_VITA, "Vita", "VITA", 0, 35, 1.85, 0, 0, false)

	return _make_spell_entry(SPELL_PYRA, "Pyra", "PYRA", 28, 0, 1.65, 1434, 3, false)


func _make_spell_entry(
	spell_id: String,
	display_name: String,
	element: String,
	damage: int,
	heal_amount: int,
	radius: float,
	knockback_fx32: int,
	hitstop_frames: int,
	is_heavy: bool
) -> Dictionary:
	return {
		"spell_id": spell_id,
		"display_name": display_name,
		"element": element,
		"damage": damage,
		"heal_amount": heal_amount,
		"radius": radius,
		"knockback_fx32": knockback_fx32,
		"hitstop_frames": hitstop_frames,
		"is_heavy": is_heavy
	}
