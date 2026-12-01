extends GutTestLite
## Suite de pruebas unitarias para GodotFollowCameraAdapter (Spec 64).

var _adapter: GodotFollowCameraAdapter
var _camera: Camera3D
var _target: Node3D


func before_each() -> void:
	_adapter = GodotFollowCameraAdapter.new()
	_camera = Camera3D.new()
	_target = Node3D.new()
	_adapter.add_child(_camera)
	_adapter.add_child(_target)
	_adapter.setup(_target, _camera)


func after_each() -> void:
	if _target != null and is_instance_valid(_target):
		_target.free()
	if _camera != null and is_instance_valid(_camera):
		_camera.free()
	if _adapter != null and is_instance_valid(_adapter):
		_adapter.free()


func test_adapter_initializes_with_default_preset() -> void:
	assert_eq(_adapter.preset, FollowCameraConfig.Preset.DEFAULT, "Preset por defecto debe ser DEFAULT")
	assert_almost_eq(_camera.fov, 32.0, 0.01, "El Camera3D debe recibir el FOV canónico de 32°")
	var core := _adapter.get_camera_core()
	assert_not_null(core, "Debe instanciar FollowCameraCore internamente")
	assert_almost_eq(core.distance, 9.8, 0.01, "Distancia por defecto debe ser 9.8")


func test_adapter_snap_and_step_follows_target() -> void:
	_target.position = Vector3(5.0, 1.0, -10.0)
	_adapter.snap_to_target()

	var expected_snap := _adapter.get_camera_core().snap_to_target(_target.position)
	assert_almost_eq(_camera.position.x, expected_snap.x, 0.01)
	assert_almost_eq(_camera.position.y, expected_snap.y, 0.01)
	assert_almost_eq(_camera.position.z, expected_snap.z, 0.01)

	# Desplazar target y verificar que step() interpola suavemente
	var old_cam_pos := _camera.position
	_target.position = Vector3(15.0, 2.0, -5.0)
	var stepped_pos := _adapter.step(0.1)

	assert_true(stepped_pos.x > old_cam_pos.x, "La cámara debe avanzar en X")
	assert_almost_eq(_camera.position.x, stepped_pos.x, 0.001)


func test_adapter_preset_switching_updates_core_and_camera() -> void:
	_adapter.apply_preset(FollowCameraConfig.Preset.ACTION, true)
	assert_eq(_adapter.preset, FollowCameraConfig.Preset.ACTION)
	assert_almost_eq(_camera.fov, 28.0, 0.01, "FOV de ACTION debe ser 28°")
	assert_almost_eq(_adapter.get_camera_core().distance, 6.5, 0.01)

	# Cambiar a Panorámico con transición suave
	_adapter.apply_preset(FollowCameraConfig.Preset.PANORAMIC, false)
	assert_eq(_adapter.preset, FollowCameraConfig.Preset.PANORAMIC)
	assert_true(_adapter.get_camera_core().is_transitioning(), "Debe activar transición continua")

	_adapter.step(0.1)
	assert_true(_camera.fov > 28.0, "El FOV del Camera3D debe aumentar progresivamente hacia 38°")


func test_adapter_custom_tuning_inspector_properties() -> void:
	_adapter.preset = FollowCameraConfig.Preset.CUSTOM
	_adapter.custom_fov = 45.0
	_adapter.custom_distance = 18.0
	_adapter.custom_pitch_deg = 55.0

	var core := _adapter.get_camera_core()
	assert_almost_eq(core.fov, 45.0, 0.01)
	assert_almost_eq(core.distance, 18.0, 0.01)
	assert_almost_eq(core.pitch_deg, 55.0, 0.01)
	assert_almost_eq(_camera.fov, 45.0, 0.01)


func test_adapter_null_target_and_zero_delta_safety() -> void:
	var initial_pos := _camera.position
	var pos_zero_delta := _adapter.step(0.0)
	assert_almost_eq(pos_zero_delta.x, initial_pos.x, 0.001, "Delta 0 no debe modificar la posición")

	_adapter.set_target_node(null)
	var pos_no_target := _adapter.step(0.1)
	assert_not_null(pos_no_target, "No debe fallar con target nulo")


func test_adapter_applies_global_camera_profile() -> void:
	var profile := GlobalCameraProfile.new()
	profile.fov = 36.0
	profile.distance = 12.5
	profile.pitch_deg = 50.0
	profile.yaw_deg = -25.0
	profile.look_offset_y = 0.90
	profile.auto_contextual_camera = false

	_adapter.camera_profile = profile
	_adapter.apply_preset(FollowCameraConfig.Preset.DEFAULT, true)

	var core := _adapter.get_camera_core()
	assert_almost_eq(core.fov, 36.0, 0.01)
	assert_almost_eq(core.distance, 12.5, 0.01)
	assert_almost_eq(core.pitch_deg, 50.0, 0.01)
	assert_almost_eq(core.yaw_deg, -25.0, 0.01)
	assert_almost_eq(core.look_offset.y, 0.90, 0.01)
	assert_false(_adapter.auto_contextual_camera)

	# Al modificar el perfil, la señal changed actualiza al adaptador automáticamente
	profile.fov = 40.0
	assert_almost_eq(core.fov, 40.0, 0.01)
	assert_almost_eq(_camera.fov, 40.0, 0.01)
