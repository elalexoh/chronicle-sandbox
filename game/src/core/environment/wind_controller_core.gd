class_name WindControllerCore
extends RefCounted

## Módulo desacoplado de control de viento y niveles de intensidad para shaders.
## Define niveles discretos de fuerza y almacena la dirección del viento.

const WIND_LEVELS: Array[Dictionary] = [
	{
		"id": "calm",
		"name": "Calma (0.00)",
		"strength": 0.0
	},
	{
		"id": "breeze",
		"name": "Brisa Suave (0.15)",
		"strength": 0.15
	},
	{
		"id": "normal",
		"name": "Normal (0.40)",
		"strength": 0.40
	},
	{
		"id": "strong",
		"name": "Viento Fuerte (0.80)",
		"strength": 0.80
	},
	{
		"id": "gale",
		"name": "Vendaval (1.50)",
		"strength": 1.50
	}
]

var _current_index: int = 2 ## Índice 2 = Normal (0.40) por defecto
var _wind_direction: Vector3 = Vector3(0.0, 0.0, 1.0)


func get_level_count() -> int:
	return WIND_LEVELS.size()


func get_current_level_index() -> int:
	return _current_index


func get_current_level() -> Dictionary:
	return WIND_LEVELS[_current_index].duplicate(true)


func get_current_strength() -> float:
	return float(WIND_LEVELS[_current_index]["strength"])


func get_current_level_name() -> String:
	return str(WIND_LEVELS[_current_index]["name"])


func set_level_index(idx: int) -> void:
	_current_index = clampi(idx, 0, WIND_LEVELS.size() - 1)


## Avanza de forma circular al siguiente nivel de viento.
func cycle_strength() -> Dictionary:
	_current_index = (_current_index + 1) % WIND_LEVELS.size()
	return get_current_level()


## Configura la dirección del vector de viento normalizado.
func set_wind_direction(dir: Vector3) -> void:
	if dir.is_zero_approx():
		_wind_direction = Vector3(0.0, 0.0, 1.0)
	else:
		_wind_direction = dir.normalized()


func get_wind_direction() -> Vector3:
	return _wind_direction
