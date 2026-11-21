class_name ForestColorimetryCore
extends RefCounted

## Presets de colorimetría e iluminación cinemática para el nivel Bosque,
## basados en las tablas y fórmulas de Painted Valley (src/valley/sky.js).

const PRESETS: Array[Dictionary] = [
	{
		"id": "noon",
		"name": "Noon (Mediodía)",
		"elevation": 50.0,
		"sun_color": Color(1.0, 0.94, 0.81, 1.0),
		"sun_energy": 2.0,
		"sun_pitch_degrees": -50.0,
		"sun_yaw_degrees": -35.0,
		"ambient_color": Color(0.3, 0.47, 0.82, 1.0),
		"ambient_energy": 0.55,
		"sky_zenith_color": Color(0.035, 0.25, 0.62, 1.0),
		"sky_horizon_color": Color(0.38, 0.70, 0.84, 1.0),
		"sky_ground_color": Color(0.18, 0.28, 0.16, 1.0),
		"fog_color": Color(0.40, 0.67, 0.85, 1.0),
		"fog_density": 0.007,
		"ground_color": Color(0.102, 0.690, 0.212, 1.0),
		"dry_ground_color": Color(0.56, 0.50, 0.19, 1.0),
		"leaves_color": Color(0.365, 0.659, 0.176, 1.0),
		"araguaney_leaves_color": Color(0.94, 0.72, 0.05, 1.0),
		"grass_color": Color(0.102, 0.690, 0.212, 1.0),
		"dry_grass_color": Color(0.56, 0.50, 0.19, 1.0),
		"flower_color": Color(1.0, 1.0, 1.0, 1.0),
	},
	{
		"id": "afternoon",
		"name": "Afternoon (Tarde)",
		"elevation": 27.0,
		"sun_color": Color(1.0, 0.87, 0.65, 1.0),
		"sun_energy": 2.2,
		"sun_pitch_degrees": -27.0,
		"sun_yaw_degrees": -45.0,
		"ambient_color": Color(0.3, 0.45, 0.78, 1.0),
		"ambient_energy": 0.50,
		"sky_zenith_color": Color(0.04, 0.26, 0.62, 1.0),
		"sky_horizon_color": Color(0.46, 0.70, 0.82, 1.0),
		"sky_ground_color": Color(0.16, 0.24, 0.14, 1.0),
		"fog_color": Color(0.42, 0.68, 0.84, 1.0),
		"fog_density": 0.008,
		"ground_color": Color(0.12, 0.65, 0.22, 1.0),
		"dry_ground_color": Color(0.58, 0.49, 0.20, 1.0),
		"leaves_color": Color(0.40, 0.66, 0.18, 1.0),
		"araguaney_leaves_color": Color(0.92, 0.62, 0.08, 1.0),
		"grass_color": Color(0.15, 0.72, 0.16, 1.0),
		"dry_grass_color": Color(0.68, 0.57, 0.22, 1.0),
		"flower_color": Color(0.98, 0.95, 0.85, 1.0),
	},
	{
		"id": "golden_hour",
		"name": "Golden Hour (Hora Dorada)",
		"elevation": 11.0,
		"sun_color": Color(1.0, 0.633, 0.30, 1.0),
		"sun_energy": 2.6,
		"sun_pitch_degrees": -11.0,
		"sun_yaw_degrees": -60.0,
		"ambient_color": Color(0.30, 0.36, 0.62, 1.0),
		"ambient_energy": 0.45,
		"sky_zenith_color": Color(0.03, 0.14, 0.46, 1.0),
		"sky_horizon_color": Color(1.0, 0.76, 0.44, 1.0),
		"sky_ground_color": Color(0.18, 0.18, 0.10, 1.0),
		"fog_color": Color(0.66, 0.60, 0.58, 1.0),
		"fog_density": 0.010,
		"ground_color": Color(0.22, 0.55, 0.22, 1.0),
		"dry_ground_color": Color(0.62, 0.45, 0.18, 1.0),
		"leaves_color": Color(0.52, 0.68, 0.18, 1.0),
		"araguaney_leaves_color": Color(0.90, 0.48, 0.06, 1.0),
		"grass_color": Color(0.28, 0.65, 0.18, 1.0),
		"dry_grass_color": Color(0.72, 0.54, 0.20, 1.0),
		"flower_color": Color(1.0, 0.88, 0.65, 1.0),
	},
	{
		"id": "sunset",
		"name": "Sunset (Crepúsculo)",
		"elevation": 2.0,
		"sun_color": Color(1.0, 0.38, 0.136, 1.0),
		"sun_energy": 2.5,
		"sun_pitch_degrees": -2.0,
		"sun_yaw_degrees": -75.0,
		"ambient_color": Color(0.20, 0.24, 0.50, 1.0),
		"ambient_energy": 0.40,
		"sky_zenith_color": Color(0.028, 0.085, 0.36, 1.0),
		"sky_horizon_color": Color(1.0, 0.50, 0.21, 1.0),
		"sky_ground_color": Color(0.15, 0.10, 0.12, 1.0),
		"fog_color": Color(0.60, 0.42, 0.42, 1.0),
		"fog_density": 0.012,
		"ground_color": Color(0.35, 0.32, 0.22, 1.0),
		"dry_ground_color": Color(0.50, 0.30, 0.18, 1.0),
		"leaves_color": Color(0.55, 0.35, 0.20, 1.0),
		"araguaney_leaves_color": Color(0.82, 0.35, 0.10, 1.0),
		"grass_color": Color(0.30, 0.38, 0.18, 1.0),
		"dry_grass_color": Color(0.56, 0.34, 0.18, 1.0),
		"flower_color": Color(1.0, 0.65, 0.45, 1.0),
	}
]

func get_preset_count() -> int:
	return PRESETS.size()

func get_preset_by_index(index: int) -> Dictionary:
	if PRESETS.is_empty():
		return {}
	var clamped_index := clampi(index, 0, PRESETS.size() - 1)
	return PRESETS[clamped_index].duplicate(true)

func get_preset_by_id(preset_id: String) -> Dictionary:
	for p in PRESETS:
		if p["id"] == preset_id:
			return p.duplicate(true)
	return get_preset_by_index(0)

func get_preset_names() -> Array[String]:
	var names: Array[String] = []
	for p in PRESETS:
		names.append(str(p["name"]))
	return names

## Interpola linealmente entre los presets según la elevación solar en grados.
## Sirve como base determinista para un futuro ciclo día/noche continuo.
func blend_presets(elevation: float) -> Dictionary:
	if PRESETS.is_empty():
		return {}

	# Ordenamos copia por elevación ascendente (Sunset 2.0 -> Noon 50.0)
	var sorted_presets: Array[Dictionary] = PRESETS.duplicate(true)
	sorted_presets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["elevation"]) < float(b["elevation"])
	)

	# Clamping a los extremos
	var min_elevation: float = float(sorted_presets[0]["elevation"])
	var max_elevation: float = float(sorted_presets[sorted_presets.size() - 1]["elevation"])

	if elevation <= min_elevation:
		return sorted_presets[0].duplicate(true)
	if elevation >= max_elevation:
		return sorted_presets[sorted_presets.size() - 1].duplicate(true)

	# Encontrar los dos presets adyacentes
	var p_lower: Dictionary = sorted_presets[0]
	var p_upper: Dictionary = sorted_presets[sorted_presets.size() - 1]

	for i in range(sorted_presets.size() - 1):
		var e0: float = float(sorted_presets[i]["elevation"])
		var e1: float = float(sorted_presets[i + 1]["elevation"])
		if elevation >= e0 and elevation <= e1:
			p_lower = sorted_presets[i]
			p_upper = sorted_presets[i + 1]
			break

	var e_range: float = float(p_upper["elevation"]) - float(p_lower["elevation"])
	var t: float = 0.0
	if e_range > 0.0001:
		t = clampf((elevation - float(p_lower["elevation"])) / e_range, 0.0, 1.0)

	var result: Dictionary = {}
	result["id"] = "blended_%.1f" % elevation
	result["name"] = "Sol a %.1f° (%s -> %s)" % [elevation, p_lower["id"], p_upper["id"]]
	result["elevation"] = elevation

	# Interpolación de floats
	for key in ["sun_energy", "sun_pitch_degrees", "sun_yaw_degrees", "ambient_energy", "fog_density"]:
		result[key] = lerpf(float(p_lower[key]), float(p_upper[key]), t)

	# Interpolación de Colors
	for key in [
		"sun_color", "ambient_color", "sky_zenith_color", "sky_horizon_color",
		"sky_ground_color", "fog_color", "ground_color", "leaves_color",
		"araguaney_leaves_color", "grass_color", "flower_color"
	]:
		var c0: Color = p_lower[key]
		var c1: Color = p_upper[key]
		result[key] = c0.lerp(c1, t)

	return result
