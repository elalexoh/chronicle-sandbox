class_name CastState
extends RefCounted
## Estado temporal que acumula las estadísticas y la cola de proyectiles
## durante la evaluación recursiva de un mazo de SpellCard en SpellCompiler.

var damage: float = 10.0
var speed: float = 14.0
var lifetime: float = 2.0
var spread_angle: float = 0.0
var angle_offset_deg: float = 0.0
var color: Color = Color(0.45, 0.8, 1.0, 1.0)
var homing_strength: float = 0.0
var bounce_count: int = 0
var gravity_scale: float = 0.0
var projectile_radius: float = 0.25

var total_mana_cost: float = 0.0
var total_cast_delay: float = 0.0

## Cola de ejecución final: cada diccionario representa un proyectil configurado
## y puede incluir "on_hit_state": CastState cuando proviene de un TRIGGER.
var projectiles: Array[Dictionary] = []


## Crea una copia de las estadísticas acumuladas actuales para aislar una rama
## (MULTICAST o sub-árbol TRIGGER) sin compartir la cola de proyectiles.
func duplicate_branch_state() -> CastState:
	var copy := CastState.new()
	copy.damage = damage
	copy.speed = speed
	copy.lifetime = lifetime
	copy.spread_angle = spread_angle
	copy.angle_offset_deg = angle_offset_deg
	copy.color = color
	copy.homing_strength = homing_strength
	copy.bounce_count = bounce_count
	copy.gravity_scale = gravity_scale
	copy.projectile_radius = projectile_radius
	return copy


## Congela las propiedades actuales en un diccionario inmutable para un proyectil.
func build_projectile_entry(
	card_name: String,
	on_hit_state: CastState = null
) -> Dictionary:
	return {
		"card_name": card_name,
		"damage": damage,
		"speed": speed,
		"lifetime": lifetime,
		"spread_angle": spread_angle,
		"angle_offset_deg": angle_offset_deg,
		"color": color,
		"homing_strength": homing_strength,
		"bounce_count": bounce_count,
		"gravity_scale": gravity_scale,
		"projectile_radius": projectile_radius,
		"on_hit_state": on_hit_state,
	}


## Incorpora los proyectiles y costos acumulados desde una rama evaluada.
func merge_branch_result(branch: CastState) -> void:
	if branch == null:
		return
	total_mana_cost += branch.total_mana_cost
	total_cast_delay += branch.total_cast_delay
	for proj in branch.projectiles:
		projectiles.append(proj)
