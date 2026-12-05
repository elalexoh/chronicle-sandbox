class_name TriggerSpellCard
extends SpellCard
## Carta de tipo TRIGGER: asocia el siguiente proyectil (portador) con el siguiente
## bloque de cartas, compilando un sub-árbol `on_hit_state` que se ejecutará al impactar.

enum TriggerMode {
	ON_HIT,
	ON_EXPIRE,
}

@export var trigger_mode: TriggerMode = TriggerMode.ON_HIT


func _init() -> void:
	type = CardType.TRIGGER


func apply(state: CastState, deck: Array[SpellCard], index: int) -> int:
	return super.apply(state, deck, index)
