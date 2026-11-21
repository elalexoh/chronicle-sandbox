extends GutTestLite
## Suite de pruebas unitarias para PlayerLocomotionConfig y PlayerLocomotionCore (RN-01 a RN-05).

var _config: PlayerLocomotionConfig
var _fake_input: FakePlayerInput
var _core: PlayerLocomotionCore


func before_each() -> void:
	_config = PlayerLocomotionConfig.new()
	_fake_input = FakePlayerInput.new()
	_core = PlayerLocomotionCore.new(_config, _fake_input)


func test_fx32_conversion_matches_nitrosdk_fixed_point() -> void:
	assert_almost_eq(
		PlayerLocomotionConfig.fx32_to_float(0x1000),
		1.0,
		0.0001,
		"0x1000 en FX32 de NitroSDK debe equivaler exactamente a 1.0"
	)
	assert_almost_eq(
		PlayerLocomotionConfig.fx32_to_float(0x0800),
		0.5,
		0.0001,
		"0x0800 en FX32 debe equivaler a 0.5"
	)
	assert_almost_eq(
		PlayerLocomotionConfig.fx16_angle_to_rad(0x2000),
		PI / 4.0,
		0.0001,
		"0x2000 en fx16 de NitroSDK debe equivaler a 45 grados (PI / 4)"
	)


func test_dpad_quantizes_any_input_to_8_discrete_directions() -> void:
	## Entrada analógica parcial ligeramente desviada hacia abajo-derecha -> debe cuantizar a 45° exactos
	_fake_input.dpad_vector = Vector2(0.42, 0.38)

	var vel := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)
	var horizontal_speed := Vector2(vel.x, vel.z).length()

	assert_almost_eq(
		horizontal_speed,
		_config.move_speed,
		0.01,
		"La magnitud horizontal debe ser exactamente move_speed (sin velocidad analógica parcial)"
	)
	assert_almost_eq(
		_core.get_facing_angle_rad(),
		PI / 4.0,
		0.001,
		"El ángulo de orientación debe cuantizarse al múltiplo exacto de 45 grados (PI/4)"
	)


func test_holding_button_y_locks_horizontal_movement_on_ground() -> void:
	_fake_input.dpad_vector = Vector2(1.0, 0.0)
	_fake_input.button_y_held = true

	var vel := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)

	assert_true(_core.is_target_ring_stance(), "Debe activar la postura de Target Ring al mantener Y en suelo")
	assert_almost_eq(vel.x, 0.0, 0.0001, "La velocidad X debe ser 0 al mantener el botón Y")
	assert_almost_eq(vel.z, 0.0, 0.0001, "La velocidad Z debe ser 0 al mantener el botón Y")
	assert_almost_eq(
		_core.get_facing_angle_rad(),
		PI / 2.0,
		0.001,
		"Aunque esté plantado con Y, debe actualizar su orientación hacia la dirección pulsada"
	)


func test_button_b_jumps_from_floor_and_blocks_air_jump() -> void:
	_fake_input.button_b_just_pressed = true

	var jump_vel := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)
	assert_almost_eq(jump_vel.y, _config.jump_velocity, 0.001, "Presionar B en el suelo debe aplicar jump_velocity")
	assert_true(_core.get_max_jump_height() > 0.60, "La altura máxima de salto debe superar 0.60m para subir los escalones de 0.5m sin flotabilidad excesiva")

	## Estando en el aire, volver a pulsar B no debe reiniciar el impulso sino aplicar gravedad
	var air_vel := _core.compute_velocity(jump_vel, false, 0.1)
	var expected_y: float = _config.jump_velocity - (_config.gravity * 0.1)
	assert_almost_eq(air_vel.y, expected_y, 0.001, "En el aire debe aplicar gravedad e ignorar doble salto base")


func test_facing_angle_persists_when_dpad_returns_to_neutral() -> void:
	_fake_input.dpad_vector = Vector2(-1.0, 0.0)
	_core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)
	assert_almost_eq(_core.get_facing_angle_rad(), -PI / 2.0, 0.001, "Debe mirar a -90 grados (Oeste)")

	## Cruceta dentro de la deadzone
	_fake_input.dpad_vector = Vector2(0.05, -0.05)
	var stopped_vel := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)

	assert_false(_core.is_moving(), "No debe reportar movimiento dentro de la deadzone")
	assert_almost_eq(stopped_vel.x, 0.0, 0.0001, "Velocidad X debe ser 0 en reposo")
	assert_almost_eq(_core.get_facing_angle_rad(), -PI / 2.0, 0.001, "Debe conservar la última orientación válida")


func test_free_360_movement_and_camera_relative_axes_transform_velocity_correctly() -> void:
	## 1. Activar movimiento 360° libre (desactivar cuantización a 8 direcciones)
	_config.quantize_8_directions = false
	_config.camera_relative_axes = false
	_fake_input.dpad_vector = Vector2(0.50, 0.866025) ## ~60 grados exactos (no múltiplo de 45°)

	var vel_free := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)
	var expected_angle: float = atan2(0.50, 0.866025)
	assert_almost_eq(
		_core.get_facing_angle_rad(),
		expected_angle,
		0.005,
		"Con quantize_8_directions=false el personaje conserva cualquier ángulo libre de 360° del stick"
	)
	assert_almost_eq(
		Vector2(vel_free.x, vel_free.z).length(),
		_config.move_speed,
		0.01,
		"Mantiene la velocidad máxima constante en 360°"
	)

	## 2. Activar ejes relativos a la cámara (camera_relative_axes = true)
	_config.camera_relative_axes = true
	_config.camera_yaw_offset_rad = -PI / 6.0 ## -30 grados
	_fake_input.dpad_vector = Vector2(0.0, -1.0) ## Presionar Arriba puro en el stick

	var vel_cam := _core.compute_velocity(Vector3.ZERO, true, 1.0 / 60.0)
	assert_true(
		absf(vel_cam.x) > 1.5,
		"Con camera_relative_axes=true, presionar Arriba rota el vector según el yaw de la cámara en diamante"
	)
