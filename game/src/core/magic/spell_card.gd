class_name SpellCard
extends Resource
## Recurso base para cartas/gemas mágicas modulares estilo Noita.
## Cada subclase define cómo altera el CastState y qué índice sigue en el mazo.

enum CardType {
	PROJECTILE,
	MODIFIER,
	MULTICAST,
	TRIGGER,
}

@export var card_name: String = "Carta Mágica"
@export var type: CardType = CardType.PROJECTILE
@export_range(0.0, 200.0, 1.0) var mana_cost: float = 10.0
@export_range(0.0, 5.0, 0.05) var cast_delay: float = 0.15


## Método virtual: aplica el efecto de esta carta sobre `state` leyendo `deck`
## desde `index` y devuelve el siguiente índice a evaluar en el mazo.
func apply(state: CastState, _deck: Array[SpellCard], index: int) -> int:
	if state != null:
		state.total_mana_cost += mana_cost
		state.total_cast_delay += cast_delay
	return index + 1
