class_name FollowCameraConfig
extends RefCounted
## Configuración pura y desacoplada de la cámara seguidora isométrica estilo FFCC NDS.
## Encapsula parámetros de encuadre, inercia orgánica y elevación vertical reactiva,
## proveyendo un catálogo de tipos de cámara agnósticos a las escenas.

enum Preset {
	DEFAULT = 0,
	PANORAMIC = 1,
	ACTION = 2,
	CUSTOM = 3,
}

var preset: Preset = Preset.DEFAULT
var fov: float = 32.0
var yaw_deg: float = -35.0
var pitch_deg: float = 45.0
var distance: float = 9.8
var look_offset: Vector3 = Vector3(0.0, 0.70, 0.0)
var smooth_speed_xz: float = 6.2
var smooth_speed_y: float = 4.8
var height_lift_ratio: float = 0.55


static func create_default() -> FollowCameraConfig:
	var cfg := FollowCameraConfig.new()
	cfg.preset = Preset.DEFAULT
	cfg.fov = 32.0
	cfg.yaw_deg = -35.0
	cfg.pitch_deg = 45.0
	cfg.distance = 9.8
	cfg.look_offset = Vector3(0.0, 0.70, 0.0)
	cfg.smooth_speed_xz = 6.2
	cfg.smooth_speed_y = 4.8
	cfg.height_lift_ratio = 0.55
	return cfg


static func create_panoramic() -> FollowCameraConfig:
	var cfg := FollowCameraConfig.new()
	cfg.preset = Preset.PANORAMIC
	cfg.fov = 38.0
	cfg.yaw_deg = -40.0
	cfg.pitch_deg = 40.0
	cfg.distance = 14.5
	cfg.look_offset = Vector3(0.0, 0.85, 0.0)
	cfg.smooth_speed_xz = 5.5
	cfg.smooth_speed_y = 4.2
	cfg.height_lift_ratio = 0.50
	return cfg


static func create_action() -> FollowCameraConfig:
	var cfg := FollowCameraConfig.new()
	cfg.preset = Preset.ACTION
	cfg.fov = 28.0
	cfg.yaw_deg = -30.0
	cfg.pitch_deg = 35.0
	cfg.distance = 6.5
	cfg.look_offset = Vector3(0.0, 0.60, 0.0)
	cfg.smooth_speed_xz = 7.5
	cfg.smooth_speed_y = 5.5
	cfg.height_lift_ratio = 0.60
	return cfg


static func for_preset(p: Preset) -> FollowCameraConfig:
	match p:
		Preset.DEFAULT:
			return create_default()
		Preset.PANORAMIC:
			return create_panoramic()
		Preset.ACTION:
			return create_action()
		Preset.CUSTOM, _:
			var cfg := create_default()
			cfg.preset = Preset.CUSTOM
			return cfg


static func get_preset_name(p: Preset) -> String:
	match p:
		Preset.DEFAULT:
			return "Default (NDS)"
		Preset.PANORAMIC:
			return "Panoramic"
		Preset.ACTION:
			return "Action (Close)"
		Preset.CUSTOM:
			return "Custom"
		_:
			return "Unknown"


func clone() -> FollowCameraConfig:
	var copy := FollowCameraConfig.new()
	copy.preset = preset
	copy.fov = fov
	copy.yaw_deg = yaw_deg
	copy.pitch_deg = pitch_deg
	copy.distance = distance
	copy.look_offset = look_offset
	copy.smooth_speed_xz = smooth_speed_xz
	copy.smooth_speed_y = smooth_speed_y
	copy.height_lift_ratio = height_lift_ratio
	return copy


func apply_custom(p_fov: float, p_dist: float, p_pitch: float, p_yaw: float, p_look_y: float) -> void:
	preset = Preset.CUSTOM
	fov = clampf(p_fov, 15.0, 90.0)
	distance = maxf(2.0, p_dist)
	pitch_deg = clampf(p_pitch, 20.0, 75.0)
	yaw_deg = wrapf(p_yaw, -180.0, 180.0)
	look_offset.y = p_look_y
