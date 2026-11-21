class_name GodotSkyCore
extends RefCounted
## Núcleo determinista desacoplado para el sistema atmosférico y cielo estilizado (GodotSkys).
## Gestiona parámetros de color de cielo (día, atardecer, noche), parámetros de nubes,
## velocidad de viento y ciclo día/noche determinista sin dependencias del SceneTree gráfico.

var day_night_mix: float = 0.8 ## -1.0 (Noche) a 1.0 (Día pleno)
var cloud_density: float = 0.7
var cloud_depth: float = 2.0
var wind_speed: Vector2 = Vector2(0.5, 0.2)
var cloud_tiling: Vector2 = Vector2(1.0, 1.0)

var sky_day: Color = Color(0.15, 0.45, 0.85, 1.0)
var horizon_day: Color = Color(0.75, 0.85, 0.90, 1.0)
var sky_sunset: Color = Color(0.20, 0.25, 0.45, 1.0)
var horizon_sunset: Color = Color(0.95, 0.45, 0.15, 1.0)
var sky_night: Color = Color(0.05, 0.10, 0.18, 1.0)
var horizon_night: Color = Color(0.10, 0.15, 0.25, 1.0)
var cloud_color: Color = Color(0.90, 0.92, 0.95, 1.0)

var active_cloud_index: int = 1


func _init() -> void:
	reset_defaults()


func reset_defaults() -> void:
	day_night_mix = 0.8
	cloud_density = 0.7
	cloud_depth = 2.0
	wind_speed = Vector2(0.5, 0.2)
	cloud_tiling = Vector2(1.0, 1.0)
	active_cloud_index = 1


## Sincroniza los parámetros de cielo con un preset de Painted Valley (0: Noon, 1: Afternoon, 2: Golden Hour, 3: Sunset).
func apply_painted_valley_preset(preset_idx: int) -> void:
	match clampi(preset_idx, 0, 3):
		0: # Noon (Mediodía)
			day_night_mix = 0.9
			sky_day = Color(0.18, 0.48, 0.88, 1.0)
			horizon_day = Color(0.76, 0.86, 0.92, 1.0)
			cloud_color = Color(0.96, 0.97, 0.98, 1.0)
			cloud_density = 0.65
		1: # Afternoon (Tarde)
			day_night_mix = 0.7
			sky_day = Color(0.20, 0.42, 0.78, 1.0)
			horizon_day = Color(0.82, 0.82, 0.86, 1.0)
			cloud_color = Color(0.94, 0.92, 0.90, 1.0)
			cloud_density = 0.70
		2: # Golden Hour (Hora Dorada)
			day_night_mix = 0.35
			sky_sunset = Color(0.22, 0.30, 0.55, 1.0)
			horizon_sunset = Color(0.98, 0.65, 0.30, 1.0)
			cloud_color = Color(0.98, 0.82, 0.60, 1.0)
			cloud_density = 0.75
		3: # Sunset (Puesta de Sol)
			day_night_mix = 0.05
			sky_sunset = Color(0.18, 0.20, 0.42, 1.0)
			horizon_sunset = Color(0.95, 0.40, 0.15, 1.0)
			cloud_color = Color(0.92, 0.55, 0.45, 1.0)
			cloud_density = 0.80


## Ajusta el viento según el vector de viento global.
func set_wind(dir: Vector2, speed_scalar: float) -> void:
	wind_speed = dir.normalized() * clampf(speed_scalar, 0.0, 5.0)


## Selecciona el índice de textura de nube activa (1 a 7).
func select_cloud_preset(index: int) -> void:
	active_cloud_index = clampi(index, 1, 7)
