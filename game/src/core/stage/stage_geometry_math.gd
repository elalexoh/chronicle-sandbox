class_name StageGeometryMath
extends RefCounted
## Utilidades geométricas puras para los mapas de Stage editables.


## Redondea una rotación en Y al múltiplo de 90° más cercano e intercambia X/Z si corresponde.
## Retorna {"size": Vector3, "snapped_deg": int, "was_exact": bool}.
static func snap_box_yaw(size: Vector3, yaw_rad: float) -> Dictionary:
	var deg: float = rad_to_deg(yaw_rad)
	var quarter_turns: int = int(roundf(deg / 90.0))
	var snapped_deg: int = posmod(quarter_turns * 90, 360)
	var was_exact: bool = absf(deg - float(quarter_turns * 90)) <= 0.5
	var out_size: Vector3 = size
	if absi(quarter_turns) % 2 == 1:
		out_size = Vector3(size.z, size.y, size.x)
	return {
		"size": out_size,
		"snapped_deg": snapped_deg,
		"was_exact": was_exact
	}


## AABB (en el plano XZ, como Rect2 x→x, y→z) que envuelve la unión de las cajas.
static func union_rect(boxes: Array[StageBox]) -> Rect2:
	if boxes.is_empty():
		return Rect2()
	var rect: Rect2 = boxes[0].to_rect2()
	for i in range(1, boxes.size()):
		rect = rect.merge(boxes[i].to_rect2())
	return rect


## true si el punto cae dentro de alguna caja (en XZ) considerando el margen de seguridad interior.
static func is_inside_union(boxes: Array[StageBox], p: Vector3, margin: float = 0.0) -> bool:
	for box in boxes:
		if box.contains_xz(p, margin):
			return true
	return false


## Si el punto está dentro de la unión reducida en margin se devuelve igual (con y >= 0);
## si no, se proyecta al punto más cercano de la caja más cercana reducida en margin.
static func clamp_to_union(boxes: Array[StageBox], p: Vector3, margin: float = 0.0) -> Vector3:
	if boxes.is_empty():
		return Vector3(p.x, maxf(0.0, p.y), p.z)
	if is_inside_union(boxes, p, margin):
		return Vector3(p.x, maxf(0.0, p.y), p.z)
	var best: Vector3 = p
	var best_dist: float = INF
	for box in boxes:
		var candidate: Vector3 = box.closest_point_xz(p, margin)
		var d: float = Vector2(candidate.x - p.x, candidate.z - p.z).length_squared()
		if d < best_dist:
			best_dist = d
			best = candidate
	best.y = maxf(0.0, p.y)
	return best
