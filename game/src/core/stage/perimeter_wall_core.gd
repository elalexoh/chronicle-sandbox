class_name PerimeterWallCore
extends RefCounted
## Núcleo puro para calcular muros perimetrales exteriores de la unión de múltiples
## rectángulos de suelo XZ (polígonos ortogonales complejos), fusionando aristas colineales
## y abriendo huecos exactos en las coordenadas de las puertas (GateMarker).


static func compute_perimeter_segments(
	floor_rects: Array[Rect2],
	gates: Array[Dictionary] = [],
	wall_thickness: float = 0.6,
	wall_height: float = 1.6
) -> Array[Dictionary]:
	var valid_rects: Array[Rect2] = []
	for r in floor_rects:
		if r.size.x > 0.05 and r.size.y > 0.05:
			valid_rects.append(r)
	if valid_rects.is_empty():
		return []

	var xs: Array[float] = []
	var zs: Array[float] = []
	for r in valid_rects:
		_add_unique_coord(xs, r.position.x)
		_add_unique_coord(xs, r.position.x + r.size.x)
		_add_unique_coord(zs, r.position.y)
		_add_unique_coord(zs, r.position.y + r.size.y)
	xs.sort()
	zs.sort()

	var nx: int = xs.size() - 1
	var nz: int = zs.size() - 1
	if nx <= 0 or nz <= 0:
		return []

	## Grilla booleana: true si el centro de la celda pertenece a algún rectángulo de suelo
	var grid: Array[Array] = []
	for ix in range(nx):
		var col: Array[bool] = []
		var cx: float = (xs[ix] + xs[ix + 1]) * 0.5
		for iz in range(nz):
			var cz: float = (zs[iz] + zs[iz + 1]) * 0.5
			col.append(_point_in_any_rect(Vector2(cx, cz), valid_rects))
		grid.append(col)

	## Recolectar aristas exteriores por línea (horizontal: key = "H_<z>_<dir>", vertical: "V_<x>_<dir>")
	var horiz_lines: Dictionary = {}
	var vert_lines: Dictionary = {}

	for ix in range(nx):
		for iz in range(nz):
			if not grid[ix][iz]:
				continue
			# Borde Norte (-Z)
			if iz == 0 or not grid[ix][iz - 1]:
				_append_edge(horiz_lines, zs[iz], -1.0, xs[ix], xs[ix + 1])
			# Borde Sur (+Z)
			if iz == nz - 1 or not grid[ix][iz + 1]:
				_append_edge(horiz_lines, zs[iz + 1], 1.0, xs[ix], xs[ix + 1])
			# Borde Oeste (-X)
			if ix == 0 or not grid[ix - 1][iz]:
				_append_edge(vert_lines, xs[ix], -1.0, zs[iz], zs[iz + 1])
			# Borde Este (+X)
			if ix == nx - 1 or not grid[ix + 1][iz]:
				_append_edge(vert_lines, xs[ix + 1], 1.0, zs[iz], zs[iz + 1])

	var out: Array[Dictionary] = []

	## Procesar líneas horizontales (muros a lo largo de X con Z fija)
	for line_data in horiz_lines.values():
		var fixed_z: float = float(line_data["coord"])
		var dir_z: float = float(line_data["dir"])
		var merged: Array[Vector2] = _merge_intervals(line_data["intervals"] as Array)
		var gate_cuts: Array[Vector2] = _collect_gate_cuts(gates, fixed_z, true)
		for seg in merged:
			var pieces: Array[Dictionary] = _subtract_cuts_from_segment(seg.x, seg.y, gate_cuts)
			for p in pieces:
				var raw_a: float = float(p["a"])
				var raw_b: float = float(p["b"])
				var extend_a: bool = (not bool(p["cut_a"])) and (not _point_in_any_rect(Vector2(raw_a - 0.05, fixed_z - dir_z * 0.05), valid_rects))
				var extend_b: bool = (not bool(p["cut_b"])) and (not _point_in_any_rect(Vector2(raw_b + 0.05, fixed_z - dir_z * 0.05), valid_rects))
				var a: float = raw_a - (wall_thickness * 0.5 if extend_a else 0.0)
				var b: float = raw_b + (wall_thickness * 0.5 if extend_b else 0.0)
				var len_x: float = b - a
				if len_x > 0.05:
					out.append({
						"center": Vector3((a + b) * 0.5, wall_height * 0.5, fixed_z + dir_z * wall_thickness * 0.5),
						"size": Vector3(len_x, wall_height, wall_thickness),
						"axis": "X",
						"outward": Vector3(0.0, 0.0, dir_z),
					})

	## Procesar líneas verticales (muros a lo largo de Z con X fija)
	for line_data in vert_lines.values():
		var fixed_x: float = float(line_data["coord"])
		var dir_x: float = float(line_data["dir"])
		var merged_v: Array[Vector2] = _merge_intervals(line_data["intervals"] as Array)
		var gate_cuts_v: Array[Vector2] = _collect_gate_cuts(gates, fixed_x, false)
		for seg in merged_v:
			var pieces_v: Array[Dictionary] = _subtract_cuts_from_segment(seg.x, seg.y, gate_cuts_v)
			for p in pieces_v:
				var a_v: float = float(p["a"])
				var b_v: float = float(p["b"])
				var len_z: float = b_v - a_v
				if len_z > 0.05:
					out.append({
						"center": Vector3(fixed_x + dir_x * wall_thickness * 0.5, wall_height * 0.5, (a_v + b_v) * 0.5),
						"size": Vector3(wall_thickness, wall_height, len_z),
						"axis": "Z",
						"outward": Vector3(dir_x, 0.0, 0.0),
					})

	return out


static func _add_unique_coord(list: Array[float], val: float) -> void:
	for existing in list:
		if absf(existing - val) <= 0.02:
			return
	list.append(val)


static func _point_in_any_rect(pt: Vector2, rects: Array[Rect2]) -> bool:
	for r in rects:
		if r.has_point(pt):
			return true
	return false


static func _append_edge(bucket: Dictionary, fixed_coord: float, dir: float, a: float, b: float) -> void:
	var key := "%.2f_%.0f" % [fixed_coord, dir]
	if not bucket.has(key):
		bucket[key] = {
			"coord": fixed_coord,
			"dir": dir,
			"intervals": []
		}
	(bucket[key]["intervals"] as Array).append(Vector2(minf(a, b), maxf(a, b)))


static func _merge_intervals(raw_intervals: Array) -> Array[Vector2]:
	var sorted: Array[Vector2] = []
	for item in raw_intervals:
		sorted.append(item as Vector2)
	sorted.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x)

	var merged: Array[Vector2] = []
	for iv in sorted:
		if merged.is_empty():
			merged.append(iv)
		else:
			var last: Vector2 = merged[merged.size() - 1]
			if iv.x <= last.y + 0.02:
				merged[merged.size() - 1] = Vector2(last.x, maxf(last.y, iv.y))
			else:
				merged.append(iv)
	return merged


static func _collect_gate_cuts(gates: Array[Dictionary], fixed_coord: float, is_horizontal: bool) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	for g in gates:
		var g_pos: Vector3 = g.get("position", Vector3.ZERO) as Vector3
		var gap: float = float(g.get("gap_width", 1.8))
		var perp_dist: float = absf(g_pos.z - fixed_coord) if is_horizontal else absf(g_pos.x - fixed_coord)
		if perp_dist <= 0.85:
			var center_along: float = g_pos.x if is_horizontal else g_pos.z
			cuts.append(Vector2(center_along - gap * 0.5, center_along + gap * 0.5))
	return _merge_intervals(cuts)


static func _subtract_cuts_from_segment(seg_a: float, seg_b: float, cuts: Array[Vector2]) -> Array[Dictionary]:
	var active: Array[Dictionary] = [{ "a": seg_a, "b": seg_b, "cut_a": false, "cut_b": false }]
	for cut in cuts:
		var next_active: Array[Dictionary] = []
		for piece in active:
			var pa: float = float(piece["a"])
			var pb: float = float(piece["b"])
			var ca: bool = bool(piece["cut_a"])
			var cb: bool = bool(piece["cut_b"])
			if cut.y <= pa + 0.02 or cut.x >= pb - 0.02:
				next_active.append(piece)
			else:
				if cut.x > pa + 0.05:
					next_active.append({ "a": pa, "b": cut.x, "cut_a": ca, "cut_b": true })
				if cut.y < pb - 0.05:
					next_active.append({ "a": cut.y, "b": pb, "cut_a": true, "cut_b": cb })
		active = next_active
	return active
