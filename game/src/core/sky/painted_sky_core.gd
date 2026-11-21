class_name PaintedSkyCore
extends RefCounted
## Núcleo determinista desacoplado para el cielo procedural de Painted Valley.
## Modela la trayectoria solar y la interpolación continua de luz y color analítico
## basándose fielmente en sky.js de Painted Valley (de 12.0h a 20.4h - Puesta de sol).

const SUNSET_HOUR: float = 20.4
const NOON_HOUR: float = 12.0
const HERO_DIRECTION: Vector2 = Vector2(0.6, 0.8)

# Claves de interpolación en luz lineal calibradas por elevación solar 'e' en grados
const KEYS: Array[Dictionary] = [
	{
		# 0: Sunset (Puesta de Sol)
		"e": 2.0,
		"hour": 20.4,
		"sun": Color(2.5, 0.95, 0.34, 1.0),
		"amb": Color(0.2, 0.24, 0.5, 1.0),
		"bounce": Color(0.08, 0.06, 0.04, 1.0),
		"zenith": Color(0.028, 0.085, 0.36, 1.0),
		"mid": Color(0.34, 0.33, 0.56, 1.0),
		"horizon": Color(1.12, 0.56, 0.24, 1.0),
		"glow": Color(2.2, 0.9, 0.3, 1.0),
		"fog": Color(0.6, 0.42, 0.42, 1.0),
		"fog_sun": Color(1.8, 0.8, 0.3, 1.0),
		"haze": 0.00017,
		"cloud_lit": Color(1.6, 0.74, 0.4, 1.0),
		"cloud_mid": Color(0.82, 0.4, 0.42, 1.0),
		"cloud_shade": Color(0.27, 0.22, 0.45, 1.0),
		"cloud_under": Color(0.16, 0.14, 0.34, 1.0),
		"exposure": 1.12,
	},
	{
		# 1: Golden Hour (Hora Dorada)
		"e": 11.0,
		"hour": 18.5,
		"sun": Color(3.0, 1.9, 0.9, 1.0),
		"amb": Color(0.3, 0.36, 0.62, 1.0),
		"bounce": Color(0.12, 0.11, 0.05, 1.0),
		"zenith": Color(0.03, 0.14, 0.46, 1.0),
		"mid": Color(0.2, 0.4, 0.66, 1.0),
		"horizon": Color(1.0, 0.76, 0.44, 1.0),
		"glow": Color(1.6, 0.9, 0.35, 1.0),
		"fog": Color(0.66, 0.6, 0.58, 1.0),
		"fog_sun": Color(1.5, 0.95, 0.5, 1.0),
		"haze": 0.00020,
		"cloud_lit": Color(1.5, 1.1, 0.7, 1.0),
		"cloud_mid": Color(0.84, 0.64, 0.56, 1.0),
		"cloud_shade": Color(0.34, 0.34, 0.52, 1.0),
		"cloud_under": Color(0.22, 0.22, 0.42, 1.0),
		"exposure": 1.0,
	},
	{
		# 2: Afternoon (Tarde)
		"e": 27.0,
		"hour": 16.0,
		"sun": Color(2.75, 2.4, 1.8, 1.0),
		"amb": Color(0.3, 0.45, 0.78, 1.0),
		"bounce": Color(0.1, 0.15, 0.05, 1.0),
		"zenith": Color(0.04, 0.26, 0.62, 1.0),
		"mid": Color(0.095, 0.4, 0.72, 1.0),
		"horizon": Color(0.46, 0.7, 0.82, 1.0),
		"glow": Color(0.7, 0.62, 0.42, 1.0),
		"fog": Color(0.42, 0.68, 0.84, 1.0),
		"fog_sun": Color(0.85, 0.84, 0.78, 1.0),
		"haze": 0.00017,
		"cloud_lit": Color(1.26, 1.2, 1.08, 1.0),
		"cloud_mid": Color(0.62, 0.74, 0.86, 1.0),
		"cloud_shade": Color(0.37, 0.51, 0.7, 1.0),
		"cloud_under": Color(0.3, 0.44, 0.64, 1.0),
		"exposure": 1.0,
	},
	{
		# 3: Noon (Mediodía)
		"e": 50.0,
		"hour": 12.0,
		"sun": Color(2.7, 2.55, 2.2, 1.0),
		"amb": Color(0.3, 0.47, 0.82, 1.0),
		"bounce": Color(0.1, 0.16, 0.05, 1.0),
		"zenith": Color(0.035, 0.25, 0.62, 1.0),
		"mid": Color(0.08, 0.39, 0.72, 1.0),
		"horizon": Color(0.38, 0.7, 0.84, 1.0),
		"glow": Color(0.5, 0.5, 0.45, 1.0),
		"fog": Color(0.4, 0.67, 0.85, 1.0),
		"fog_sun": Color(0.66, 0.78, 0.9, 1.0),
		"haze": 0.00017,
		"cloud_lit": Color(1.24, 1.22, 1.16, 1.0),
		"cloud_mid": Color(0.62, 0.74, 0.86, 1.0),
		"cloud_shade": Color(0.37, 0.51, 0.7, 1.0),
		"cloud_under": Color(0.3, 0.44, 0.64, 1.0),
		"exposure": 1.0,
	},
]

# Estado actual
var current_hour: float = 12.0
var sun_elevation: float = 50.0
var sun_direction: Vector3 = Vector3(0.0, 1.0, 0.0)

var sun_color: Color = Color.WHITE
var ambient_color: Color = Color.WHITE
var bounce_color: Color = Color.BLACK
var zenith_color: Color = Color.BLUE
var mid_color: Color = Color.CYAN
var horizon_color: Color = Color.WHITE
var glow_color: Color = Color.YELLOW
var fog_color: Color = Color.GRAY
var fog_sun_color: Color = Color.ORANGE
var fog_density: float = 0.00017

var cloud_lit: Color = Color.WHITE
var cloud_mid: Color = Color.GRAY
var cloud_shade: Color = Color.DARK_GRAY
var cloud_under: Color = Color.DARK_SLATE_GRAY
var exposure: float = 1.0


func _init() -> void:
	set_hour(12.0)


## Ajusta la hora continua (12.0 a 20.4) y recalcula la posición solar y la paleta completa.
func set_hour(hour: float) -> void:
	current_hour = clampf(hour, NOON_HOUR, SUNSET_HOUR)
	sun_elevation = _calculate_sun(current_hour)
	_apply_blended_keys(sun_elevation)


## Aplica uno de los 4 presets discretos canónicos de Painted Valley:
## 0: Noon, 1: Afternoon, 2: Golden Hour, 3: Sunset.
func apply_preset(preset_idx: int) -> void:
	match clampi(preset_idx, 0, 3):
		0: set_hour(12.0)
		1: set_hour(16.0)
		2: set_hour(18.5)
		3: set_hour(20.4)


## Calcula la posición solar según la trayectoria analítica de Painted Valley.
func _calculate_sun(hour: float) -> float:
	var dx: float = HERO_DIRECTION.x
	var dz: float = HERO_DIRECTION.y
	var t: float = clampf((hour - 12.0) / 8.5, 0.0, 1.0)
	var e: float = 64.0 - 62.0 * pow(t, 1.25)

	var left_rad: float = deg_to_rad(88.0 - 64.0 * t)
	var el_rad: float = deg_to_rad(e)

	var hx: float = cos(left_rad) * dx + sin(left_rad) * dz
	var hz: float = cos(left_rad) * dz - sin(left_rad) * dx

	sun_direction = Vector3(hx * cos(el_rad), sin(el_rad), hz * cos(el_rad)).normalized()
	return e


## Interpola analíticamente las claves cromáticas según la elevación solar 'e'.
func _apply_blended_keys(e: float) -> void:
	var a: Dictionary = KEYS[0]
	var b: Dictionary = KEYS[KEYS.size() - 1]

	for i in range(KEYS.size() - 1):
		var k_low: Dictionary = KEYS[i]
		var k_high: Dictionary = KEYS[i + 1]
		if e >= k_low["e"] and e <= k_high["e"]:
			a = k_low
			b = k_high
			break

	if e <= KEYS[0]["e"]:
		b = a
	elif e >= KEYS[KEYS.size() - 1]["e"]:
		a = b

	var t: float = 0.0
	if a != b:
		var span: float = float(b["e"]) - float(a["e"])
		if absf(span) > 0.0001:
			t = clampf((e - float(a["e"])) / span, 0.0, 1.0)

	sun_color = (a["sun"] as Color).lerp(b["sun"] as Color, t)
	ambient_color = (a["amb"] as Color).lerp(b["amb"] as Color, t)
	bounce_color = (a["bounce"] as Color).lerp(b["bounce"] as Color, t)
	zenith_color = (a["zenith"] as Color).lerp(b["zenith"] as Color, t)
	mid_color = (a["mid"] as Color).lerp(b["mid"] as Color, t)
	horizon_color = (a["horizon"] as Color).lerp(b["horizon"] as Color, t)
	glow_color = (a["glow"] as Color).lerp(b["glow"] as Color, t)
	fog_color = (a["fog"] as Color).lerp(b["fog"] as Color, t)
	fog_sun_color = (a["fog_sun"] as Color).lerp(b["fog_sun"] as Color, t)
	fog_density = lerpf(float(a["haze"]), float(b["haze"]), t)

	cloud_lit = (a["cloud_lit"] as Color).lerp(b["cloud_lit"] as Color, t)
	cloud_mid = (a["cloud_mid"] as Color).lerp(b["cloud_mid"] as Color, t)
	cloud_shade = (a["cloud_shade"] as Color).lerp(b["cloud_shade"] as Color, t)
	cloud_under = (a["cloud_under"] as Color).lerp(b["cloud_under"] as Color, t)
	exposure = lerpf(float(a["exposure"]), float(b["exposure"]), t)
