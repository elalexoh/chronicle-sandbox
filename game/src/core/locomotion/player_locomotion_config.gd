class_name PlayerLocomotionConfig
extends RefCounted
## Configuración de locomoción basada en las unidades de punto fijo FX32 de NitroSDK (Nintendo DS)
## y el tick lógico de 60 Hz de FFCC: Ring of Fates.

const FX32_ONE: int = 4096 ## 0x1000 en NitroSDK equivale a 1.0 unidad
const FX16_FULL_CIRCLE: int = 65536 ## 0x10000 equivale a 360 grados (2 * PI)
const NDS_TICK_RATE: float = 60.0

## Velocidad por frame en FX32: 0x019A (410) / 4096 * 60 Hz ≈ 6.0 m/s
var move_step_fx32: int = 410
var move_speed: float = 6.0

## Impulso inicial de salto y gravedad calibrados a 60 Hz para superar escalones de 0.5m+
var jump_velocity: float = 6.5
var gravity: float = 18.0
var max_fall_speed: float = 25.0
var dpad_deadzone: float = 0.20

## Opciones de control configurables desde el Menú START -> Opciones:
## - quantize_8_directions: true = cruceta 8 direcciones NDS (45°), false = 360° libre con Stick
## - camera_relative_axes: true = rota los controles +33.7° para que Arriba mueva exactamente en la
##   diagonal superior-derecha de la pantalla (paralelo a la rampa y hacia la Puerta Norte)
## - smooth_character_turn: true = rotación suave del modelo 3D, false = giro instantáneo (snap)
var quantize_8_directions: bool = true
var camera_relative_axes: bool = false
var camera_yaw_offset_rad: float = 0.5880026 ## +atan2(4.2, 5.8) = +33.7° (Arriba -> Diagonal Superior Derecha en pantalla)
var smooth_character_turn: bool = false
var turn_speed_rad_per_sec: float = 18.0


func _init() -> void:
	move_speed = fx32_per_frame_to_mps(move_step_fx32)


static func fx32_to_float(fx32_value: int) -> float:
	return float(fx32_value) / float(FX32_ONE)


static func fx32_per_frame_to_mps(fx32_step_per_frame: int) -> float:
	return (float(fx32_step_per_frame) / float(FX32_ONE)) * NDS_TICK_RATE


static func fx16_angle_to_rad(fx16_angle: int) -> float:
	return (float(fx16_angle) / float(FX16_FULL_CIRCLE)) * TAU


static func quantize_to_8_directions(raw_input: Vector2, deadzone: float = 0.20) -> Vector2:
	if raw_input.length() < deadzone:
		return Vector2.ZERO
	var angle: float = atan2(raw_input.y, raw_input.x)
	var step_rad: float = PI / 4.0 ## 45 grados (0x2000 en fx16 de NitroSDK)
	var snapped_angle: float = roundf(angle / step_rad) * step_rad
	var dir := Vector2(cos(snapped_angle), sin(snapped_angle))
	return dir.normalized()


static func resolve_direction_vector(
	raw_input: Vector2,
	deadzone: float = 0.20,
	quantize_8_dir: bool = true,
	camera_relative: bool = false,
	camera_yaw_rad: float = 0.0
) -> Vector2:
	if raw_input.length() < deadzone:
		return Vector2.ZERO

	var base_dir: Vector2 = (
		quantize_to_8_directions(raw_input, deadzone)
		if quantize_8_dir
		else raw_input.normalized()
	)
	if camera_relative and absf(camera_yaw_rad) > 0.0001:
		return base_dir.rotated(camera_yaw_rad).normalized()
	return base_dir
