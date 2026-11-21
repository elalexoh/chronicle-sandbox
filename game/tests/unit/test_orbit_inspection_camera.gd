extends GutTestLite
## Suite de pruebas unitarias para OrbitInspectionCameraCore
## (RN-04 de 44-animation-showroom-and-model-tester).

var _camera_core: OrbitInspectionCameraCore


func before_each() -> void:
	_camera_core = OrbitInspectionCameraCore.new(3.0, 0.40, 0.0)


func test_initial_values_and_target_offset() -> void:
	assert_almost_eq(_camera_core.distance, 3.0, 0.001, "La distancia inicial debe ser 3.0")
	assert_almost_eq(_camera_core.pitch, 0.40, 0.001, "El pitch inicial debe ser 0.40")
	assert_almost_eq(_camera_core.yaw, 0.0, 0.001, "El yaw inicial debe ser 0.0")

	var target := Vector3(0.0, 0.0, 0.0)
	var look_at: Vector3 = _camera_core.get_look_at_target(target)
	assert_almost_eq(look_at.y, 0.75, 0.001, "Debe incluir el offset de altura del torso (0.75m)")


func test_orbit_yaw_continuous_and_pitch_clamping() -> void:
	## 1. Rotación horizontal (yaw)
	_camera_core.orbit(deg_to_rad(90.0), 0.0)
	assert_almost_eq(_camera_core.yaw, deg_to_rad(90.0), 0.01, "El yaw debe girar 90 grados")

	## 2. Elevación vertical excesiva (debe clamp a max_pitch 80 grados)
	_camera_core.orbit(0.0, deg_to_rad(120.0))
	assert_almost_eq(_camera_core.pitch, deg_to_rad(80.0), 0.01, "El pitch debe estar acotado a 80 grados")

	## 3. Descenso vertical excesivo (debe clamp a min_pitch -15 grados)
	_camera_core.orbit(0.0, deg_to_rad(-200.0))
	assert_almost_eq(_camera_core.pitch, deg_to_rad(-15.0), 0.01, "El pitch debe estar acotado a -15 grados")


func test_zoom_clamping_limits() -> void:
	## 1. Zoom in excesivo (debe acotarse a min_distance 1.2m)
	_camera_core.zoom(-10.0)
	assert_almost_eq(_camera_core.distance, 1.2, 0.001, "El zoom in no debe superar min_distance 1.2m")

	## 2. Zoom out excesivo (debe acotarse a max_distance 8.0m)
	_camera_core.zoom(20.0)
	assert_almost_eq(_camera_core.distance, 8.0, 0.001, "El zoom out no debe superar max_distance 8.0m")


func test_spherical_position_calculation() -> void:
	var target := Vector3(0.0, 0.0, 0.0)
	_camera_core.yaw = 0.0
	_camera_core.pitch = 0.0
	_camera_core.distance = 2.0

	var pos: Vector3 = _camera_core.get_camera_position(target)
	# Con pitch=0 y yaw=0, x = 0, y = 0.75, z = 2.0
	assert_almost_eq(pos.x, 0.0, 0.001, "Posición X debe ser 0.0")
	assert_almost_eq(pos.y, 0.75, 0.001, "Posición Y debe ser 0.75")
	assert_almost_eq(pos.z, 2.0, 0.001, "Posición Z debe ser 2.0")


func test_camera_mode_cycling_locks_orbit_but_keeps_zoom() -> void:
	assert_true(_camera_core.is_free_mode(), "Debe iniciar en modo FREE")
	assert_eq(_camera_core.cycle_mode(1), OrbitInspectionCameraCore.CameraMode.PROFILE_RIGHT)
	assert_almost_eq(_camera_core.yaw, -PI * 0.5, 0.001, "PROFILE_RIGHT debe ubicar yaw en -PI/2")
	assert_false(_camera_core.is_free_mode(), "No debe estar en modo libre")

	# Órbita manual bloqueada en modo fijo, pero zoom sigue funcionando
	var yaw_before: float = _camera_core.yaw
	_camera_core.orbit(1.0, 0.5)
	assert_almost_eq(_camera_core.yaw, yaw_before, 0.0001, "La órbita manual debe ignorarse en modo fijo")

	var dist_before: float = _camera_core.distance
	_camera_core.zoom(-0.5)
	assert_almost_eq(_camera_core.distance, dist_before - 0.5, 0.001, "El zoom debe seguir activo en modo fijo")

	assert_eq(_camera_core.cycle_mode(1), OrbitInspectionCameraCore.CameraMode.FRONT)
	assert_almost_eq(_camera_core.yaw, 0.0, 0.001, "FRONT debe ubicar yaw en 0")
	assert_eq(_camera_core.cycle_mode(1), OrbitInspectionCameraCore.CameraMode.PROFILE_LEFT)
	assert_almost_eq(_camera_core.yaw, PI * 0.5, 0.001, "PROFILE_LEFT debe ubicar yaw en +PI/2")
	assert_eq(_camera_core.cycle_mode(1), OrbitInspectionCameraCore.CameraMode.BACK)
	assert_almost_eq(_camera_core.yaw, PI, 0.001, "BACK debe ubicar yaw en PI")
	assert_eq(_camera_core.cycle_mode(1), OrbitInspectionCameraCore.CameraMode.FREE)
	assert_eq(_camera_core.cycle_mode(-1), OrbitInspectionCameraCore.CameraMode.BACK, "Ciclo inverso desde FREE debe ir a BACK")
