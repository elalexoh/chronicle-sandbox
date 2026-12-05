class_name ProjectileSpellCard
extends SpellCard
## Carta de tipo PROJECTILE: define estadísticas base del proyectil y lo encola
## en CastState heredando los modificadores acumulados hasta este punto.

@export_range(0.0, 500.0, 1.0) var base_damage: float = 15.0
@export_range(1.0, 60.0, 0.5) var base_speed: float = 16.0
@export_range(0.1, 15.0, 0.1) var base_lifetime: float = 2.0
@export_range(0.0, 3.0, 0.05) var base_gravity_scale: float = 0.0
@export_range(0.05, 2.0, 0.05) var projectile_radius: float = 0.25
@export var base_color: Color = Color(0.35, 0.85, 1.0, 1.0)
@export var override_color_if_default: bool = true


func _init() -> void:
	type = CardType.PROJECTILE


func apply(state: CastState, deck: Array[SpellCard], index: int) -> int:
	var next_idx: int = super.apply(state, deck, index)
	if state == null:
		return next_idx

	## Combinamos las estadísticas base del proyectil con los modificadores previos
	## en una copia local para no contaminar otros proyectiles de la misma evaluación.
	var snapshot: CastState = state.duplicate_branch_state()
	snapshot.damage = base_damage + (state.damage - 10.0)
	snapshot.speed = maxf(1.0, base_speed + (state.speed - 14.0))
	snapshot.lifetime = maxf(0.1, base_lifetime + (state.lifetime - 2.0))
	snapshot.gravity_scale = maxf(0.0, base_gravity_scale + state.gravity_scale)
	snapshot.projectile_radius = projectile_radius

	## Si un modificador elemental ya cambió el color por defecto, lo respetamos.
	if override_color_if_default and state.color == Color(0.45, 0.8, 1.0, 1.0):
		snapshot.color = base_color

	state.projectiles.append(snapshot.build_projectile_entry(card_name))
	return next_idx
