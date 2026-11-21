class_name OrbitInspectionCameraCore
extends RefCounted
## Lógica matemática pura para cámara orbital de inspección 3D (Showroom).
## Permite rotar en 360 grados alrededor de un objetivo, ajustar el ángulo vertical (pitch)
## con límites seguros y realizar zoom continuo dentro de rangos acotados.

enum CameraMode {
	FREE = 0,
	PROFILE_RIGHT = 1,
	FRONT = 2,
	PROFILE_LEFT = 3,
	BACK = 4,
}

const MODE_COUNT: int = 5

var mode: int = CameraMode.FREE
var yaw: float = 0.0
var pitch: float = 0.35
var free_default_pitch: float = 0.35
var fixed_mode_pitch: float = 0.08
var distance: float = 3.2
var min_distance: float = 1.2
var max_distance: float = 8.0
var min_pitch: float = deg_to_rad(-15.0)
var max_pitch: float = deg_to_rad(80.0)
var target_height_offset: float = 0.75


func _init(
	init_distance: float = 3.2,
	init_pitch: float = 0.35,
	init_yaw: float = 0.0
) -> void:
	distance = clampf(init_distance, min_distance, max_distance)
	pitch = clampf(init_pitch, min_pitch, max_pitch)
	yaw = init_yaw


## Modifica el ángulo horizontal (yaw) y vertical (pitch) solo en modo Libre
func orbit(delta_yaw: float, delta_pitch: float) -> void:
	if not is_free_mode():
		return
	yaw = fmod(yaw + delta_yaw, TAU)
	pitch = clampf(pitch + delta_pitch, min_pitch, max_pitch)


func is_free_mode() -> bool:
	return mode == CameraMode.FREE


func set_mode(next_mode: int) -> void:
	var wrapped: int = posmod(next_mode, MODE_COUNT)
	mode = wrapped
	match mode:
		CameraMode.FREE:
			pitch = clampf(free_default_pitch, min_pitch, max_pitch)
		CameraMode.PROFILE_RIGHT:
			yaw = -PI * 0.5
			pitch = clampf(fixed_mode_pitch, min_pitch, max_pitch)
		CameraMode.FRONT:
			yaw = 0.0
			pitch = clampf(fixed_mode_pitch, min_pitch, max_pitch)
		CameraMode.PROFILE_LEFT:
			yaw = PI * 0.5
			pitch = clampf(fixed_mode_pitch, min_pitch, max_pitch)
		CameraMode.BACK:
			yaw = PI
			pitch = clampf(fixed_mode_pitch, min_pitch, max_pitch)


func cycle_mode(step: int) -> int:
	set_mode(mode + step)
	return mode


## Modifica la distancia de la cámara al objetivo (zoom in con valor negativo, zoom out con positivo)
func zoom(delta_zoom: float) -> void:
	distance = clampf(distance + delta_zoom, min_distance, max_distance)


## Retorna el punto objetivo en el espacio al que debe apuntar la cámara (centro de masa del modelo)
func get_look_at_target(target_base: Vector3) -> Vector3:
	return target_base + Vector3(0.0, target_height_offset, 0.0)


## Calcula la posición absoluta de la cámara en coordenadas esféricas alrededor del objetivo
func get_camera_position(target_base: Vector3) -> Vector3:
	var look_target: Vector3 = get_look_at_target(target_base)
	var cos_p: float = cos(pitch)
	var x: float = look_target.x + (distance * cos_p * sin(yaw))
	var y: float = look_target.y + (distance * sin(pitch))
	var z: float = look_target.z + (distance * cos_p * cos(yaw))
	return Vector3(x, y, z)
