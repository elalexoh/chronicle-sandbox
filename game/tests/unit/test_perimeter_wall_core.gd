extends GutTestLite
## Pruebas unitarias para PerimeterWallCore (Spec 195):
## Unión de rectángulos complejos sin cortes internos y apertura exacta de puertas.


func test_l_shape_polygon_merges_perimeter_without_internal_walls() -> void:
	# Dos rectángulos formando una L:
	# R1: [-8..8] x [-5..5] (16x10)
	# R2: [8..16] x [-1..5] (8x6) conectado al borde Este de R1
	var rects: Array[Rect2] = [
		Rect2(Vector2(-8.0, -5.0), Vector2(16.0, 10.0)),
		Rect2(Vector2(8.0, -1.0), Vector2(8.0, 6.0)),
	]
	var walls: Array[Dictionary] = PerimeterWallCore.compute_perimeter_segments(rects, [], 0.6, 1.6)
	assert_true(walls.size() >= 6, "Una forma en L debe tener al menos 6 tramos exteriores")

	# Ningún muro debe cruzar la arista interna compartida x = 8.0 en el tramo z in [-1..5]
	for w in walls:
		var center: Vector3 = w["center"] as Vector3
		var axis: String = str(w["axis"])
		if axis == "Z" and absf(center.x - 8.0) < 0.45:
			assert_true(center.z < -1.0, "No debe existir muro vertical interno en x=8, z in [-1..5]")


func test_off_center_south_gate_splits_wall_at_exact_position() -> void:
	var rects: Array[Rect2] = [
		Rect2(Vector2(-8.0, -5.0), Vector2(16.0, 10.0)),
	]
	var gates: Array[Dictionary] = [
		{ "position": Vector3(-5.32, 0.0, 4.9), "gap_width": 1.8, "side": "SOUTH" }
	]
	var walls: Array[Dictionary] = PerimeterWallCore.compute_perimeter_segments(rects, gates, 0.6, 1.6)

	var south_walls: Array[Dictionary] = []
	for w in walls:
		var outward: Vector3 = w["outward"] as Vector3
		if outward.z > 0.5:
			south_walls.append(w)

	assert_eq(south_walls.size(), 2, "El muro Sur debe dividirse en 2 tramos alrededor de SouthGate")
	for sw in south_walls:
		var c: Vector3 = sw["center"] as Vector3
		var s: Vector3 = sw["size"] as Vector3
		var min_x: float = c.x - s.x * 0.5
		var max_x: float = c.x + s.x * 0.5
		assert_false(min_x < -5.32 and max_x > -5.32, "El hueco debe quedar libre exactamente en x = -5.32")


func test_hallway_concave_corners_do_not_protrude_into_rooms() -> void:
	var rects: Array[Rect2] = [
		Rect2(Vector2(-8.0, -5.0), Vector2(16.0, 10.0)),
		Rect2(Vector2(8.0, -1.0), Vector2(8.0, 2.0)),
		Rect2(Vector2(16.0, -8.0), Vector2(16.0, 16.0)),
	]
	var walls: Array[Dictionary] = PerimeterWallCore.compute_perimeter_segments(rects, [], 0.6, 1.6)
	for w in walls:
		var c: Vector3 = w["center"] as Vector3
		var s: Vector3 = w["size"] as Vector3
		if str(w["axis"]) == "X" and absf(c.z) < 1.7:
			var min_x: float = c.x - s.x * 0.5
			var max_x: float = c.x + s.x * 0.5
			assert_true(min_x >= 7.99, "El muro del pasillo no debe sobresalir dentro de Room_1 (min_x=%.2f)" % min_x)
			assert_true(max_x <= 16.01, "El muro del pasillo no debe sobresalir dentro de Room2 (max_x=%.2f)" % max_x)
