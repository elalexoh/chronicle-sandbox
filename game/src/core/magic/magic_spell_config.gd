class_name MagicSpellConfig
extends RefCounted
## Configuración pura del Sistema de Magia con [Y] (Target Ring), Fijación con [L] (Ring Lock)
## y Tabla de Combinación de Hechizos (Spell Stacking) estilo FFCC: Ring of Fates (Nintendo DS).

const FX32_ONE: int = 4096
const NDS_TICK_RATE: float = 60.0

## IDs de Hechizos Resueltos
const SPELL_FIRE: String = "FIRE"
const SPELL_FIRA: String = "FIRA"
const SPELL_FIRAGA: String = "FIRAGA"
const SPELL_BLIZZARD: String = "BLIZZARD"
const SPELL_BLIZZARA: String = "BLIZZARA"
const SPELL_BLIZZAGA: String = "BLIZZAGA"
const SPELL_THUNDER: String = "THUNDER"
const SPELL_THUNDARA: String = "THUNDARA"
const SPELL_THUNDAGA: String = "THUNDAGA"
const SPELL_CURE: String = "CURE"
const SPELL_CURA: String = "CURA"
const SPELL_CURAGA: String = "CURAGA"
const SPELL_CLEAR: String = "CLEAR"
const SPELL_GRAVITY: String = "GRAVITY"
const SPELL_HOLY: String = "HOLY"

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
		LootDropConfig.ITEM_MAGICITE_FIRE,
		LootDropConfig.ITEM_MAGICITE_BLIZZARD,
		LootDropConfig.ITEM_MAGICITE_THUNDER,
		LootDropConfig.ITEM_MAGICITE_CURE,
		LootDropConfig.ITEM_MAGICITE_CLEAR
	]


static func get_magicite_short_name(item_id: String) -> String:
	match item_id:
		LootDropConfig.ITEM_MAGICITE_FIRE:
			return "Fire"
		LootDropConfig.ITEM_MAGICITE_BLIZZARD:
			return "Blizzard"
		LootDropConfig.ITEM_MAGICITE_THUNDER:
			return "Thunder"
		LootDropConfig.ITEM_MAGICITE_CURE:
			return "Cure"
		LootDropConfig.ITEM_MAGICITE_CLEAR:
			return "Clear"
		_:
			return "Magicite"


func resolve_stacked_spell(item_ids: Array[String]) -> Dictionary:
	if item_ids.is_empty():
		return _make_spell_entry(SPELL_FIRE, "Fire", "FIRE", 28, 0, 1.65, 1434, 3, false)

	var fire_c: int = 0
	var bliz_c: int = 0
	var thun_c: int = 0
	var cure_c: int = 0
	var clear_c: int = 0

	for id in item_ids:
		match id:
			LootDropConfig.ITEM_MAGICITE_FIRE:
				fire_c += 1
			LootDropConfig.ITEM_MAGICITE_BLIZZARD:
				bliz_c += 1
			LootDropConfig.ITEM_MAGICITE_THUNDER:
				thun_c += 1
			LootDropConfig.ITEM_MAGICITE_CURE:
				cure_c += 1
			LootDropConfig.ITEM_MAGICITE_CLEAR:
				clear_c += 1

	var total: int = item_ids.size()
	var has_attack_elem: bool = (fire_c > 0 or bliz_c > 0 or thun_c > 0)

	## 1. Fusiones Mixtas Especiales (Ring of Fates):
	##    - Ataque Elemental + Cure -> HOLY
	if has_attack_elem and cure_c > 0:
		return _make_spell_entry(SPELL_HOLY, "Holy", "HOLY", 85, 25, 2.85, 2458, 6, true)

	##    - Dos o más elementos ofensivos distintos (ej. Fire + Blizzard o Fire + Thunder) -> GRAVITY
	var distinct_attack_elems: int = (1 if fire_c > 0 else 0) + (1 if bliz_c > 0 else 0) + (1 if thun_c > 0 else 0)
	if distinct_attack_elems >= 2:
		return _make_spell_entry(SPELL_GRAVITY, "Gravity", "GRAVITY", 72, 0, 2.75, 2253, 5, true)

	## 2. Escalamiento del mismo elemento (1x -> 2x -ra -> 3x -ga)
	if fire_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_FIRAGA, "Firaga", "FIRE", 95, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_FIRA, "Fira", "FIRE", 58, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_FIRE, "Fire", "FIRE", 28, 0, 1.65, 1434, 3, false)

	if bliz_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_BLIZZAGA, "Blizzaga", "BLIZZARD", 95, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_BLIZZARA, "Blizzara", "BLIZZARD", 58, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_BLIZZARD, "Blizzard", "BLIZZARD", 28, 0, 1.65, 1434, 3, false)

	if thun_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_THUNDAGA, "Thundaga", "THUNDER", 98, 0, 3.10, 2662, 6, true)
		elif total == 2:
			return _make_spell_entry(SPELL_THUNDARA, "Thundara", "THUNDER", 62, 0, 2.45, 2048, 5, true)
		return _make_spell_entry(SPELL_THUNDER, "Thunder", "THUNDER", 30, 0, 1.65, 1434, 3, false)

	if cure_c > 0:
		if total >= 3:
			return _make_spell_entry(SPELL_CURAGA, "Curaga", "CURE", 0, 120, 3.20, 0, 0, true)
		elif total == 2:
			return _make_spell_entry(SPELL_CURA, "Cura", "CURE", 0, 75, 2.60, 0, 0, true)
		return _make_spell_entry(SPELL_CURE, "Cure", "CURE", 0, 35, 1.85, 0, 0, false)

	if clear_c > 0:
		return _make_spell_entry(SPELL_CLEAR, "Clear", "CLEAR", 0, 20, 2.10, 0, 0, false)

	return _make_spell_entry(SPELL_FIRE, "Fire", "FIRE", 28, 0, 1.65, 1434, 3, false)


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
