class_name SwordTrailBufferCore
extends RefCounted
## Núcleo puro (100% libre de SceneTree/Node3D) que muestrea cuadro a cuadro las posiciones
## de la base y la punta real de la hoja de la espada para generar una cinta (ribbon after-image)
## sincronizada con la trayectoria del corte y desacoplada de la rotación posterior del torso.

var _max_samples: int = 14
var _base_points: Array[Vector3] = []
var _tip_points: Array[Vector3] = []
var _sample_times: Array[float] = []
var _fade_multiplier: float = 1.0


func _init(max_samples: int = 14) -> void:
	_max_samples = maxi(2, max_samples)


func set_max_samples(max_samples: int) -> void:
	_max_samples = maxi(2, max_samples)
	while _tip_points.size() > _max_samples:
		_base_points.pop_front()
		_tip_points.pop_front()
		_sample_times.pop_front()


func get_max_samples() -> int:
	return _max_samples


func clear() -> void:
	_base_points.clear()
	_tip_points.clear()
	_sample_times.clear()
	_fade_multiplier = 1.0


func push_sample(base_pos: Vector3, tip_pos: Vector3, normalized_t: float) -> void:
	_fade_multiplier = 1.0
	# Si la muestra tiene exactamente el mismo normalized_t que la última, reemplazarla en sitio
	if not _sample_times.is_empty() and is_equal_approx(_sample_times[_sample_times.size() - 1], normalized_t):
		var last_idx: int = _tip_points.size() - 1
		_base_points[last_idx] = base_pos
		_tip_points[last_idx] = tip_pos
		return

	_base_points.append(base_pos)
	_tip_points.append(tip_pos)
	_sample_times.append(normalized_t)

	while _tip_points.size() > _max_samples:
		_base_points.pop_front()
		_tip_points.pop_front()
		_sample_times.pop_front()


## Desvanece rápidamente la estela existente (ej. al cancelar o terminar ventana activa)
func step_fast_fade(decay_per_frame: float = 0.30) -> void:
	_fade_multiplier = maxf(0.0, _fade_multiplier - absf(decay_per_frame))
	if _fade_multiplier <= 0.01:
		clear()


func get_fade_multiplier() -> float:
	return _fade_multiplier


func get_sample_count() -> int:
	return _tip_points.size()


func has_renderable_ribbon() -> bool:
	return _tip_points.size() >= 2 and _fade_multiplier > 0.01


func get_latest_tip_position() -> Vector3:
	if _tip_points.is_empty():
		return Vector3.ZERO
	return _tip_points[_tip_points.size() - 1]


func get_latest_base_position() -> Vector3:
	if _base_points.is_empty():
		return Vector3.ZERO
	return _base_points[_base_points.size() - 1]


func get_oldest_tip_position() -> Vector3:
	if _tip_points.is_empty():
		return Vector3.ZERO
	return _tip_points[0]


## Construye los arreglos de malla (vértices, UVs, colores con gradiente de cola a cabeza e índices)
## listos para volcarse en un ArrayMesh de Godot.
func build_ribbon_arrays(base_color: Color = Color.WHITE, overall_alpha: float = 1.0) -> Dictionary:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var count: int = _tip_points.size()
	if count < 2:
		return {
			"vertices": verts,
			"uvs": uvs,
			"colors": colors,
			"indices": indices
		}

	var eff_alpha: float = clampf(overall_alpha * _fade_multiplier, 0.0, 1.0)
	for i in range(count):
		var frac: float = float(i) / float(count - 1) # 0.0 = cola antigua, 1.0 = cabeza en la punta actual
		verts.append(_base_points[i])
		verts.append(_tip_points[i])

		uvs.append(Vector2(frac, 0.0))
		uvs.append(Vector2(frac, 1.0))

		# La cabeza (frac = 1.0) tiene máxima opacidad; la cola (frac = 0.0) se desvanece a 0
		var head_weight: float = pow(frac, 1.65)
		var base_a: float = base_color.a * eff_alpha * head_weight * 0.45
		var tip_a: float = base_color.a * eff_alpha * head_weight * 0.95
		colors.append(Color(base_color.r, base_color.g, base_color.b, base_a))
		colors.append(Color(base_color.r, base_color.g, base_color.b, tip_a))

	for i in range(count - 1):
		var v0: int = i * 2
		var v1: int = v0 + 1
		var v2: int = v0 + 2
		var v3: int = v0 + 3

		indices.append(v0)
		indices.append(v1)
		indices.append(v2)

		indices.append(v1)
		indices.append(v3)
		indices.append(v2)

	return {
		"vertices": verts,
		"uvs": uvs,
		"colors": colors,
		"indices": indices
	}
