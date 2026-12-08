class_name ElementalReceptorCore
extends RefCounted
## Núcleo puro para receptores y obstáculos elementales activados por hechizos del Target Ring.
## Soporta elementos base (PYRA, CRIO, FULGOR, CEFIRO, VITA, GRAVITAS, LUMEN) o ANY,
## normalizando variantes escaladas (ej. PYRA_II -> PYRA, FIRE -> PYRA).

const ELEMENT_ANY: String = "ANY"

var receptor_id: String = ""
var position: Vector3 = Vector3.ZERO
var trigger_radius: float = 1.65
var max_vertical_dist: float = 1.25
var required_element: String = MagicSpellConfig.SPELL_PYRA
var is_obstacle: bool = false
var is_activated: bool = false


func _init(
	p_receptor_id: String = "",
	p_position: Vector3 = Vector3.ZERO,
	p_required_element: String = MagicSpellConfig.SPELL_PYRA,
	p_trigger_radius: float = 1.65,
	p_is_obstacle: bool = false,
	p_max_vertical_dist: float = 1.25
) -> void:
	receptor_id = p_receptor_id
	position = p_position
	required_element = normalize_element(p_required_element)
	trigger_radius = maxf(0.1, p_trigger_radius)
	is_obstacle = p_is_obstacle
	max_vertical_dist = maxf(0.2, p_max_vertical_dist)


static func normalize_element(raw_element: String) -> String:
	var upper: String = raw_element.strip_edges().to_upper()
	if upper == "" or upper == ELEMENT_ANY:
		return ELEMENT_ANY
	if upper.begins_with("PYRA") or upper.begins_with("FIRE") or upper.begins_with("FIRA") or upper.begins_with("FIRAGA"):
		return MagicSpellConfig.SPELL_PYRA
	if upper.begins_with("CRIO") or upper.begins_with("BLIZZARD") or upper.begins_with("BLIZZARA") or upper.begins_with("BLIZZAGA"):
		return MagicSpellConfig.SPELL_CRIO
	if upper.begins_with("FULGOR") or upper.begins_with("THUNDER") or upper.begins_with("THUNDARA") or upper.begins_with("THUNDAGA"):
		return MagicSpellConfig.SPELL_FULGOR
	if upper.begins_with("CEFIRO") or upper.begins_with("CLEAR"):
		return MagicSpellConfig.SPELL_CEFIRO
	if upper.begins_with("VITA") or upper.begins_with("CURE") or upper.begins_with("CURA") or upper.begins_with("CURAGA"):
		return MagicSpellConfig.SPELL_VITA
	if upper.begins_with("GRAVITAS") or upper.begins_with("GRAVITY"):
		return MagicSpellConfig.SPELL_GRAVITAS
	if upper.begins_with("LUMEN") or upper.begins_with("HOLY"):
		return MagicSpellConfig.SPELL_LUMEN
	return upper


func matches_element(spell_element: String) -> bool:
	if required_element == ELEMENT_ANY:
		return true
	return normalize_element(spell_element) == required_element


func try_activate_by_spell(spell_pos: Vector3, spell_element: String, spell_radius: float = 1.65) -> bool:
	if is_activated:
		return false
	if not matches_element(spell_element):
		return false

	var horizontal_dist: float = Vector2(spell_pos.x - position.x, spell_pos.z - position.z).length()
	var vertical_dist: float = absf(spell_pos.y - position.y)
	var effective_radius: float = trigger_radius + maxf(0.0, spell_radius * 0.5)
	if horizontal_dist <= effective_radius and vertical_dist <= max_vertical_dist:
		is_activated = true
		return true
	return false


func is_blocking_collision() -> bool:
	return is_obstacle and not is_activated


func reset() -> void:
	is_activated = false
