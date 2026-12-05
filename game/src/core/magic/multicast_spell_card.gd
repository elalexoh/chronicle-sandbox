class_name MulticastSpellCard
extends SpellCard
## Carta de tipo MULTICAST: evalúa las siguientes `cast_count` cartas/bloques en paralelo
## heredando los modificadores previos y distribuyendo su ángulo de dispersión.

@export_range(2, 8, 1) var cast_count: int = 3
@export_range(0.0, 90.0, 1.0) var spread_angle_deg: float = 18.0


func _init() -> void:
	type = CardType.MULTICAST


func apply(state: CastState, deck: Array[SpellCard], index: int) -> int:
	var next_idx: int = super.apply(state, deck, index)
	if state != null:
		state.spread_angle += spread_angle_deg
	return next_idx
