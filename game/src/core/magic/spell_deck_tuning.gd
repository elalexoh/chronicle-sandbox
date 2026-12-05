class_name SpellDeckTuning
extends RefCounted
## Mezclador y ajustador en tiempo real del mazo modular de hechizos.
## Permite activar/desactivar cartas, reordenarlas y aplicar multiplicadores
## globales de daño, dispersión y multicast adicional sin mutar los .tres originales.

var _cards: Array[SpellCard] = []
var _enabled: Array[bool] = []

var damage_multiplier: float = 1.0
var spread_multiplier: float = 1.0
var multicast_bonus: int = 0


func set_cards(cards: Array[SpellCard]) -> void:
	_cards.clear()
	_enabled.clear()
	for c in cards:
		if c != null:
			_cards.append(c)
			_enabled.append(true)


func get_cards() -> Array[SpellCard]:
	return _cards


func is_card_enabled(index: int) -> bool:
	if index < 0 or index >= _enabled.size():
		return false
	return _enabled[index]


func set_card_enabled(index: int, enabled: bool) -> void:
	if index < 0 or index >= _enabled.size():
		return
	_enabled[index] = enabled


func move_card(from_index: int, to_index: int) -> void:
	if from_index < 0 or from_index >= _cards.size():
		return
	if to_index < 0 or to_index >= _cards.size() or from_index == to_index:
		return
	var card: SpellCard = _cards[from_index]
	var flag: bool = _enabled[from_index]
	_cards.remove_at(from_index)
	_enabled.remove_at(from_index)
	_cards.insert(to_index, card)
	_enabled.insert(to_index, flag)


func build_effective_deck() -> Array[SpellCard]:
	var result: Array[SpellCard] = []
	for i in range(_cards.size()):
		if _enabled[i] and _cards[i] != null:
			result.append(_cards[i])

	if result.is_empty():
		return result

	if multicast_bonus > 0:
		var bonus_multi := MulticastSpellCard.new()
		bonus_multi.card_name = "Bonus Multicast"
		bonus_multi.cast_count = 1 + multicast_bonus
		bonus_multi.spread_angle_deg = 16.0 * spread_multiplier
		bonus_multi.mana_cost = 0.0
		bonus_multi.cast_delay = 0.0
		var expanded: Array[SpellCard] = [bonus_multi]
		## Duplicamos la secuencia habilitada para alimentar las ramas del bonus multicast
		for _copy_idx in range(1 + multicast_bonus):
			for c in result:
				expanded.append(c)
		return expanded

	return result


func apply_to_cast_state(state: CastState) -> void:
	if state == null:
		return
	for proj in state.projectiles:
		proj["damage"] = maxf(1.0, float(proj.get("damage", 10.0)) * damage_multiplier)
		if multicast_bonus <= 0:
			proj["angle_offset_deg"] = float(proj.get("angle_offset_deg", 0.0)) * spread_multiplier
		var child_state: CastState = proj.get("on_hit_state", null) as CastState
		if child_state != null:
			apply_to_cast_state(child_state)
