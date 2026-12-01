@tool
class_name GlobalCameraProfile
extends Resource
## Perfil global de cámara compartible entre todas las escenas (Editor-First).
## Permite ajustar FOV, distancia, ángulos, inercia y comportamiento contextual
## desde un único recurso `.tres` o desde el Inspector de PlayerCharacter.

@export_group("Default Framing")
@export_range(15.0, 90.0, 0.5) var fov: float = 32.0:
	set(value):
		fov = clampf(value, 15.0, 90.0)
		emit_changed()

@export_range(2.0, 40.0, 0.25) var distance: float = 9.8:
	set(value):
		distance = maxf(2.0, value)
		emit_changed()

@export_range(20.0, 75.0, 1.0) var pitch_deg: float = 45.0:
	set(value):
		pitch_deg = clampf(value, 20.0, 75.0)
		emit_changed()

@export_range(-180.0, 180.0, 1.0) var yaw_deg: float = -35.0:
	set(value):
		yaw_deg = wrapf(value, -180.0, 180.0)
		emit_changed()

@export_range(0.0, 3.0, 0.05) var look_offset_y: float = 0.70:
	set(value):
		look_offset_y = value
		emit_changed()

@export_group("Smooth Inertia")
@export_range(1.0, 20.0, 0.1) var smooth_speed_xz: float = 6.2:
	set(value):
		smooth_speed_xz = maxf(0.1, value)
		emit_changed()

@export_range(1.0, 20.0, 0.1) var smooth_speed_y: float = 4.8:
	set(value):
		smooth_speed_y = maxf(0.1, value)
		emit_changed()

@export_range(0.0, 1.5, 0.05) var height_lift_ratio: float = 0.55:
	set(value):
		height_lift_ratio = maxf(0.0, value)
		emit_changed()

@export_group("Contextual Camera")
@export var auto_contextual_camera: bool = true:
	set(value):
		auto_contextual_camera = value
		emit_changed()

@export_range(-1.0, 3.0, 0.05) var npc_focus_height_offset: float = 0.75:
	set(value):
		npc_focus_height_offset = value
		emit_changed()

@export_range(0.0, 1.0, 0.05) var npc_focus_player_blend: float = 0.25:
	set(value):
		npc_focus_player_blend = clampf(value, 0.0, 1.0)
		emit_changed()


func to_follow_camera_config() -> FollowCameraConfig:
	var cfg := FollowCameraConfig.create_default()
	cfg.preset = FollowCameraConfig.Preset.DEFAULT
	cfg.fov = fov
	cfg.distance = distance
	cfg.pitch_deg = pitch_deg
	cfg.yaw_deg = yaw_deg
	cfg.look_offset.y = look_offset_y
	cfg.smooth_speed_xz = smooth_speed_xz
	cfg.smooth_speed_y = smooth_speed_y
	cfg.height_lift_ratio = height_lift_ratio
	return cfg
