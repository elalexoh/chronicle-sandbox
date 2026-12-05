class_name ModifierSpellCard
extends SpellCard
## Carta de tipo MODIFIER: altera las propiedades acumuladas del CastState actual
## (daño, velocidad, color, homing, rebotes, gravedad) para los proyectiles posteriores.

@export_group("Modificadores de Estadísticas")
@export var damage_bonus: float = 0.0
@export var speed_bonus: float = 0.0
@export var lifetime_bonus: float = 0.0
@export var spread_bonus_deg: float = 0.0
@export var homing_bonus: float = 0.0
@export var bounce_bonus: int = 0
@export var gravity_bonus: float = 0.0

@export_group("Apariencia")
@export var apply_color_tint: bool = false
@export var tint_color: Color = Color(1.0, 0.4, 0.1, 1.0)


func _init() -> void:
	type = CardType.MODIFIER


func apply(state: CastState, deck: Array[SpellCard], index: int) -> int:
	var next_idx: int = super.apply(state, deck, index)
	if state == null:
		return next_idx

	state.damage += damage_bonus
	state.speed = maxf(1.0, state.speed + speed_bonus)
	state.lifetime = maxf(0.1, state.lifetime + lifetime_bonus)
	state.spread_angle += spread_bonus_deg
	state.homing_strength = maxf(0.0, state.homing_strength + homing_bonus)
	state.bounce_count = maxi(0, state.bounce_count + bounce_bonus)
	state.gravity_scale = maxf(0.0, state.gravity_scale + gravity_bonus)
	if apply_color_tint:
		state.color = tint_color
	return next_idx
