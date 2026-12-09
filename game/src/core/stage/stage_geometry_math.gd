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


## true si el punto cae dentro de la unión (en XZ) considerando el margen de seguridad interior,
## permitiendo cruzar costuras compartidas entre rectángulos adyacentes.
static func is_inside_union(boxes: Array[StageBox], p: Vector3, margin: float = 0.0) -> bool:
	if boxes.is_empty():
		return false
	if margin <= 0.0001:
		for box in boxes:
			if box.contains_xz(p, margin):
				return true
		return false

	var x0: float = p.x - margin
	var x1: float = p.x + margin
	var z0: float = p.z - margin
	var z1: float = p.z + margin
	var xs: Array[float] = [x0, x1]
	var zs: Array[float] = [z0, z1]

	for box in boxes:
		var r: Rect2 = box.to_rect2()
		if r.end.x < x0 - 0.0001 or r.position.x > x1 + 0.0001 or r.end.y < z0 - 0.0001 or r.position.y > z1 + 0.0001:
			continue
		if r.position.x > x0 + 0.0001 and r.position.x < x1 - 0.0001:
			_append_unique_sorted_coord(xs, r.position.x)
		if r.end.x > x0 + 0.0001 and r.end.x < x1 - 0.0001:
			_append_unique_sorted_coord(xs, r.end.x)
		if r.position.y > z0 + 0.0001 and r.position.y < z1 - 0.0001:
			_append_unique_sorted_coord(zs, r.position.y)
		if r.end.y > z0 + 0.0001 and r.end.y < z1 - 0.0001:
			_append_unique_sorted_coord(zs, r.end.y)

	xs.sort()
	zs.sort()
	for ix in range(xs.size() - 1):
		var cx: float = (xs[ix] + xs[ix + 1]) * 0.5
		for iz in range(zs.size() - 1):
			var cz: float = (zs[iz] + zs[iz + 1]) * 0.5
			var covered: bool = false
			var probe := Vector3(cx, p.y, cz)
			for box in boxes:
				if box.contains_xz(probe, 0.0):
					covered = true
					break
			if not covered:
				return false
	return true


static func _append_unique_sorted_coord(coords: Array[float], val: float) -> void:
	for existing in coords:
		if absf(existing - val) <= 0.0001:
			return
	coords.append(val)


## Si el punto está dentro de la unión reducida en margin se devuelve igual (con y >= 0);
## si no, se proyecta al punto más cercano de la unión erosionada (cajas y puentes de costura).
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

	if margin > 0.0001 and boxes.size() >= 2:
		for i in range(boxes.size()):
			var ra: Rect2 = boxes[i].to_rect2()
			for j in range(i + 1, boxes.size()):
				var rb: Rect2 = boxes[j].to_rect2()
				## Puente de costura en X
				if ra.end.x >= rb.position.x - 0.02 and rb.end.x >= ra.position.x - 0.02:
					var oz0: float = maxf(ra.position.y, rb.position.y) + margin
					var oz1: float = minf(ra.end.y, rb.end.y) - margin
					if oz0 <= oz1 + 0.0001:
						var bx0: float = maxf(minf(ra.position.x, rb.position.x) + margin, maxf(ra.position.x, rb.position.x) - margin)
						var bx1: float = minf(maxf(ra.end.x, rb.end.x) - margin, minf(ra.end.x, rb.end.x) + margin)
						if bx0 <= bx1 + 0.0001:
							var cx: float = clampf(p.x, bx0, bx1)
							var cz: float = clampf(p.z, oz0, oz1)
							var d_x: float = Vector2(cx - p.x, cz - p.z).length_squared()
							if d_x < best_dist:
								best_dist = d_x
								best = Vector3(cx, p.y, cz)
				## Puente de costura en Z
				if ra.end.y >= rb.position.y - 0.02 and rb.end.y >= ra.position.y - 0.02:
					var ox0: float = maxf(ra.position.x, rb.position.x) + margin
					var ox1: float = minf(ra.end.x, rb.end.x) - margin
					if ox0 <= ox1 + 0.0001:
						var bz0: float = maxf(minf(ra.position.y, rb.position.y) + margin, maxf(ra.position.y, rb.position.y) - margin)
						var bz1: float = minf(maxf(ra.end.y, rb.end.y) - margin, minf(ra.end.y, rb.end.y) + margin)
						if bz0 <= bz1 + 0.0001:
							var cx_z: float = clampf(p.x, ox0, ox1)
							var cz_z: float = clampf(p.z, bz0, bz1)
							var d_z: float = Vector2(cx_z - p.x, cz_z - p.z).length_squared()
							if d_z < best_dist:
								best_dist = d_z
								best = Vector3(cx_z, p.y, cz_z)

	best.y = maxf(0.0, p.y)
	return best
