class_name ChronicleCore
extends RefCounted
## Núcleo puro para la Crónica Mística Flotante (FFCC: Ring of Fates).
## Gestiona el cálculo de flotación senoidal, rotación continua y
## la reactividad elemental frente a impactos mágicos.

var hover_base_y: float = 1.2
var hover_amplitude: float = 0.12
var hover_frequency: float = 2.5
var spin_speed_rad_per_sec: float = 1.5

var current_yaw_rad: float = 0.0
var time_accumulator: float = 0.0
var current_element: String = "NONE"


func _init(base_y: float = 1.2, amplitude: float = 0.12, frequency: float = 2.5, spin_speed: float = 1.5) -> void:
	hover_base_y = base_y
	hover_amplitude = amplitude
	hover_frequency = frequency
	spin_speed_rad_per_sec = spin_speed


func step(delta: float) -> void:
	if delta <= 0.0:
		return
	time_accumulator += delta
	current_yaw_rad = fmod(current_yaw_rad + (spin_speed_rad_per_sec * delta), TAU)


func get_current_hover_offset() -> float:
	return hover_amplitude * sin(time_accumulator * hover_frequency)


func get_current_y() -> float:
	return hover_base_y + get_current_hover_offset()


func get_current_yaw_rad() -> float:
	return current_yaw_rad


func apply_magic_hit(element: String) -> Dictionary:
	var elem_upper: String = element.to_upper().strip_edges()
	if elem_upper == "":
		elem_upper = "NONE"
	current_element = elem_upper

	var col: Color = resolve_element_color(current_element)
	var msg: String = resolve_resonance_message(current_element)

	return {
		"element": current_element,
		"color": col,
		"message": msg
	}


static func resolve_element_color(elem: String) -> Color:
	match elem.to_upper():
		"PYRA", "FIRE", LootDropConfig.ITEM_MAGICITE_PYRA:
			return Color(1.0, 0.35, 0.18, 1.0)
		"CRIO", "BLIZZARD", LootDropConfig.ITEM_MAGICITE_CRIO:
			return Color(0.28, 0.80, 1.0, 1.0)
		"FULGOR", "THUNDER", LootDropConfig.ITEM_MAGICITE_FULGOR:
			return Color(1.0, 0.88, 0.28, 1.0)
		"CEFIRO", "CLEAR", LootDropConfig.ITEM_MAGICITE_CEFIRO:
			return Color(0.50, 0.95, 0.72, 1.0)
		"VITA", "CURE", LootDropConfig.ITEM_MAGICITE_VITA:
			return Color(0.38, 0.96, 0.52, 1.0)
		"GRAVITAS", "GRAVITY", LootDropConfig.ITEM_MAGICITE_GRAVITAS:
			return Color(0.72, 0.35, 0.95, 1.0)
		"LUMEN", "HOLY", LootDropConfig.ITEM_MAGICITE_LUMEN:
			return Color(1.0, 0.98, 0.65, 1.0)
		_:
			# Dorado Místico por defecto de la Crónica
			return Color(0.95, 0.82, 0.40, 1.0)


static func resolve_resonance_message(elem: String) -> String:
	match elem.to_upper():
		"PYRA", LootDropConfig.ITEM_MAGICITE_PYRA:
			return "¡Resonancia de Pyra!"
		"FIRE":
			return "¡Resonancia Ígnea!"
		"CRIO", LootDropConfig.ITEM_MAGICITE_CRIO:
			return "¡Resonancia de Crio!"
		"BLIZZARD":
			return "¡Resonancia Glacial!"
		"FULGOR", LootDropConfig.ITEM_MAGICITE_FULGOR:
			return "¡Resonancia de Fulgor!"
		"THUNDER":
			return "¡Resonancia Eléctrica!"
		"CEFIRO", LootDropConfig.ITEM_MAGICITE_CEFIRO:
			return "¡Resonancia de Céfiro!"
		"CLEAR":
			return "¡Resonancia Purificadora!"
		"VITA", LootDropConfig.ITEM_MAGICITE_VITA:
			return "¡Resonancia de Vita!"
		"CURE":
			return "¡Resonancia Curativa!"
		"GRAVITAS", LootDropConfig.ITEM_MAGICITE_GRAVITAS:
			return "¡Resonancia de Gravitas!"
		"GRAVITY":
			return "¡Resonancia Gravitatoria!"
		"LUMEN", LootDropConfig.ITEM_MAGICITE_LUMEN:
			return "¡Resonancia de Lumen!"
		"HOLY":
			return "¡Resonancia Sagrada!"
		_:
			return "¡Resonancia Mística!"
