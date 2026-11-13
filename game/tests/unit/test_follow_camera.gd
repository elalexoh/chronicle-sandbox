extends GutTestLite
## Suite de pruebas unitarias para FollowCameraCore (RN-06).

var _camera_core: FollowCameraCore


func before_each() -> void:
	_camera_core = FollowCameraCore.new()


func test_snap_to_target_positions_camera_with_rof_offset() -> void:
	var target_pos := Vector3(2.0, 0.5, -3.0)
	var snapped := _camera_core.snap_to_target(target_pos)

	assert_almost_eq(_camera_core.get_yaw_deg(), -35.0, 0.01, "Yaw inicial por defecto debe ser -35°")
	assert_almost_eq(_camera_core.get_pitch_deg(), 45.0, 0.01, "Pitch inicial por defecto debe ser 45°")
	assert_almost_eq(snapped.x, 2.0 + _camera_core.offset.x, 0.001, "snap_to_target X debe aplicar el offset calculado desde Yaw/Pitch")
	assert_almost_eq(snapped.y, 0.5 + _camera_core.offset.y, 0.001, "snap_to_target Y debe aplicar el offset vertical calculado")
	assert_almost_eq(snapped.z, -3.0 + _camera_core.offset.z, 0.001, "snap_to_target Z debe aplicar el offset de profundidad calculado")
	assert_almost_eq(_camera_core.fov, 32.0, 0.01, "El FOV debe ser 32 grados teleobjetivo isométrico NDS")

	## Probar control con Snap de ±5 grados en Horizontal (Yaw) y Vertical (Pitch)
	_camera_core.snap_yaw_by_steps(-2) ## -35° - 10° = -45°
	_camera_core.snap_pitch_by_steps(1) ## 45° + 5° = 50°
	assert_almost_eq(_camera_core.get_yaw_deg(), -45.0, 0.01, "snap_yaw_by_steps ajusta en múltiplos exactos de 5°")
	assert_almost_eq(_camera_core.get_pitch_deg(), 50.0, 0.01, "snap_pitch_by_steps ajusta en múltiplos exactos de 5°")
	assert_almost_eq(
		rad_to_deg(_camera_core.get_movement_yaw_offset_rad()),
		45.0,
		0.05,
		"Cuando la cámara está en Yaw -45°, el ángulo de compensación del Stick es +45° exactos"
	)


func test_step_camera_smoothly_follows_player_across_axes() -> void:
	var start_cam := _camera_core.snap_to_target(Vector3.ZERO)
	var new_player_pos := Vector3(6.0, 1.5, -4.0)
	var desired_cam := _camera_core.snap_to_target(new_player_pos)

	var stepped_cam := _camera_core.step_camera(start_cam, new_player_pos, 0.1)

	assert_true(stepped_cam.x > start_cam.x and stepped_cam.x < desired_cam.x, "Debe interpolar suavemente en X")
	assert_true(stepped_cam.y > start_cam.y and stepped_cam.y < desired_cam.y, "Debe interpolar suavemente en Y al subir escalones")
	assert_true(stepped_cam.z < start_cam.z and stepped_cam.z > desired_cam.z, "Debe interpolar suavemente en Z")


func test_look_target_preserves_fixed_pitch_and_yaw() -> void:
	var cam_pos_a := _camera_core.snap_to_target(Vector3(0.0, 0.0, 0.0))
	var look_a := _camera_core.get_look_target_from_camera(cam_pos_a)
	var view_vec_a: Vector3 = (look_a - cam_pos_a).normalized()

	var cam_pos_b := _camera_core.step_camera(cam_pos_a, Vector3(8.0, 1.5, -5.0), 0.05)
	var look_b := _camera_core.get_look_target_from_camera(cam_pos_b)
	var view_vec_b: Vector3 = (look_b - cam_pos_b).normalized()

	assert_almost_eq(view_vec_a.x, view_vec_b.x, 0.0001, "El vector de visión X debe mantenerse constante")
	assert_almost_eq(view_vec_a.y, view_vec_b.y, 0.0001, "El ángulo de inclinación Y debe mantenerse constante")
	assert_almost_eq(view_vec_a.z, view_vec_b.z, 0.0001, "El vector de visión Z debe mantenerse constante")
