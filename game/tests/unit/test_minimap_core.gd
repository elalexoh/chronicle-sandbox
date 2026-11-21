extends GutTestLite
## Suite de pruebas unitarias para MinimapCore (RN-01).

var _minimap: MinimapCore


func before_each() -> void:
	_minimap = MinimapCore.new(Rect2(-10.0, -10.0, 20.0, 20.0), -35.0)


func test_minimap_rotation_matches_camera_yaw() -> void:
	## Cámara con yaw de -35° debe producir una rotación de -35° en radianes
	assert_almost_eq(_minimap.get_pivot_rotation_rad(), deg_to_rad(-35.0), 0.001, "La rotación del minimapa debe acompañar el ángulo de cámara")

	_minimap.set_camera_yaw(45.0)
	assert_almost_eq(_minimap.get_pivot_rotation_rad(), deg_to_rad(45.0), 0.001, "Cambiar el yaw de cámara actualiza la rotación del minimapa")


func test_world_to_minimap_offset_moves_north_towards_north_portal() -> void:
	var center_pos := Vector3(0.0, 0.0, 0.0)
	var north_pos := Vector3(0.0, 0.0, -8.0)
	var south_pos := Vector3(0.0, 0.0, 8.0)
	var east_pos := Vector3(8.0, 0.0, 0.0)
	var west_pos := Vector3(-8.0, 0.0, 0.0)

	var center_map: Vector2 = _minimap.world_to_minimap_local_pos(center_pos)
	var north_map: Vector2 = _minimap.world_to_minimap_local_pos(north_pos)
	var south_map: Vector2 = _minimap.world_to_minimap_local_pos(south_pos)
	var east_map: Vector2 = _minimap.world_to_minimap_local_pos(east_pos)
	var west_map: Vector2 = _minimap.world_to_minimap_local_pos(west_pos)

	## El centro debe coincidir con map_center_px
	assert_almost_eq(center_map.x, _minimap.map_center_px.x, 0.01, "Centro X debe ser el centro del mapa")
	assert_almost_eq(center_map.y, _minimap.map_center_px.y, 0.01, "Centro Y debe ser el centro del mapa")

	## Moverse hacia el Norte (-Z) debe desplazar el dot hacia arriba (menor Y)
	assert_true(north_map.y < center_map.y, "Moverse al Norte debe mover el dot hacia arriba (menor Y)")
	assert_almost_eq(north_map.x, center_map.x, 0.01, "Moverse en Z puro no debe alterar X")

	## Moverse hacia el Sur (+Z) debe desplazar el dot hacia abajo (mayor Y)
	assert_true(south_map.y > center_map.y, "Moverse al Sur debe mover el dot hacia abajo (mayor Y)")

	## Moverse hacia el Este (+X) debe desplazar el dot hacia la derecha (mayor X)
	assert_true(east_map.x > center_map.x, "Moverse al Este debe mover el dot hacia la derecha (mayor X)")

	## Moverse hacia el Oeste (-X) debe desplazar el dot hacia la izquierda (menor X)
	assert_true(west_map.x < center_map.x, "Moverse al Oeste debe mover el dot hacia la izquierda (menor X)")


func test_minimap_clamps_outside_bounds() -> void:
	var far_out_pos := Vector3(999.0, 0.0, -999.0)
	var map_pos: Vector2 = _minimap.world_to_minimap_local_pos(far_out_pos)

	var max_expected_x: float = _minimap.map_center_px.x + _minimap.map_radius_px
	var min_expected_y: float = _minimap.map_center_px.y - _minimap.map_radius_px

	assert_almost_eq(map_pos.x, max_expected_x, 0.01, "X debe limitarse al radio máximo del mapa")
	assert_almost_eq(map_pos.y, min_expected_y, 0.01, "Y debe limitarse al radio mínimo del mapa")


func test_minimap_set_bounds_alias_matches_set_world_bounds() -> void:
	var new_rect := Rect2(-5.0, -5.0, 10.0, 10.0)
	_minimap.set_world_bounds(new_rect)
	assert_eq(_minimap.world_bounds, new_rect, "set_world_bounds asigna world_bounds")

	var alias_rect := Rect2(-8.0, -8.0, 16.0, 16.0)
	_minimap.set_bounds(alias_rect)
	assert_eq(_minimap.world_bounds, alias_rect, "set_bounds alias asigna world_bounds de forma idéntica")
