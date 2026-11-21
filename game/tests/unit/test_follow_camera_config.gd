extends GutTestLite
## Suite de pruebas unitarias para FollowCameraConfig y presets en FollowCameraCore (Spec 64).

var _default_cfg: FollowCameraConfig
var _camera_core: FollowCameraCore


func before_each() -> void:
	_default_cfg = FollowCameraConfig.create_default()
	_camera_core = FollowCameraCore.new()


func test_default_preset_matches_canonical_values() -> void:
	assert_eq(_default_cfg.preset, FollowCameraConfig.Preset.DEFAULT, "Preset debe ser DEFAULT")
	assert_almost_eq(_default_cfg.fov, 32.0, 0.01, "FOV DEFAULT debe ser 32.0")
	assert_almost_eq(_default_cfg.yaw_deg, -35.0, 0.01, "Yaw DEFAULT debe ser -35.0")
	assert_almost_eq(_default_cfg.pitch_deg, 45.0, 0.01, "Pitch DEFAULT debe ser 45.0")
	assert_almost_eq(_default_cfg.distance, 9.8, 0.01, "Distancia DEFAULT debe ser 9.8")
	assert_almost_eq(_default_cfg.look_offset.y, 0.70, 0.01, "Look offset Y debe ser 0.70")
	assert_almost_eq(_default_cfg.smooth_speed_xz, 6.2, 0.01, "Inercia XZ debe ser 6.2")
	assert_almost_eq(_default_cfg.smooth_speed_y, 4.8, 0.01, "Inercia Y debe ser 4.8")
	assert_almost_eq(_default_cfg.height_lift_ratio, 0.55, 0.01, "Lift ratio debe ser 0.55")


func test_panoramic_and_action_presets() -> void:
	var pano := FollowCameraConfig.create_panoramic()
	assert_eq(pano.preset, FollowCameraConfig.Preset.PANORAMIC, "Preset debe ser PANORAMIC")
	assert_almost_eq(pano.fov, 38.0, 0.01, "FOV Panorámico debe ser 38.0")
	assert_almost_eq(pano.distance, 14.5, 0.01, "Distancia Panorámica debe ser 14.5")
	assert_almost_eq(pano.pitch_deg, 40.0, 0.01, "Pitch Panorámico debe ser 40.0")

	var action := FollowCameraConfig.create_action()
	assert_eq(action.preset, FollowCameraConfig.Preset.ACTION, "Preset debe ser ACTION")
	assert_almost_eq(action.fov, 28.0, 0.01, "FOV Action debe ser 28.0")
	assert_almost_eq(action.distance, 6.5, 0.01, "Distancia Action debe ser 6.5")
	assert_almost_eq(action.pitch_deg, 35.0, 0.01, "Pitch Action debe ser 35.0")


func test_for_preset_factory_and_names() -> void:
	var cfg_def := FollowCameraConfig.for_preset(FollowCameraConfig.Preset.DEFAULT)
	assert_eq(cfg_def.preset, FollowCameraConfig.Preset.DEFAULT)

	var cfg_pano := FollowCameraConfig.for_preset(FollowCameraConfig.Preset.PANORAMIC)
	assert_eq(cfg_pano.preset, FollowCameraConfig.Preset.PANORAMIC)

	var cfg_action := FollowCameraConfig.for_preset(FollowCameraConfig.Preset.ACTION)
	assert_eq(cfg_action.preset, FollowCameraConfig.Preset.ACTION)

	var cfg_custom := FollowCameraConfig.for_preset(FollowCameraConfig.Preset.CUSTOM)
	assert_eq(cfg_custom.preset, FollowCameraConfig.Preset.CUSTOM)

	assert_true(FollowCameraConfig.get_preset_name(FollowCameraConfig.Preset.DEFAULT).length() > 0)
	assert_true(FollowCameraConfig.get_preset_name(FollowCameraConfig.Preset.PANORAMIC).length() > 0)
	assert_true(FollowCameraConfig.get_preset_name(FollowCameraConfig.Preset.ACTION).length() > 0)


func test_clone_and_custom_apply() -> void:
	var clone := _default_cfg.clone()
	assert_eq(clone.preset, _default_cfg.preset)
	clone.distance = 25.0
	assert_almost_eq(_default_cfg.distance, 9.8, 0.01, "Modificar el clon no debe afectar al original")

	clone.apply_custom(42.0, 15.0, 50.0, -10.0, 0.9)
	assert_eq(clone.preset, FollowCameraConfig.Preset.CUSTOM)
	assert_almost_eq(clone.fov, 42.0, 0.01)
	assert_almost_eq(clone.distance, 15.0, 0.01)
	assert_almost_eq(clone.pitch_deg, 50.0, 0.01)
	assert_almost_eq(clone.yaw_deg, -10.0, 0.01)
	assert_almost_eq(clone.look_offset.y, 0.9, 0.01)


func test_core_immediate_and_smooth_transitions() -> void:
	var action_cfg := FollowCameraConfig.create_action()
	_camera_core.apply_config(action_cfg, true)

	assert_almost_eq(_camera_core.distance, 6.5, 0.01, "Aplicación inmediata debe actualizar la distancia al instante")
	assert_almost_eq(_camera_core.fov, 28.0, 0.01, "Aplicación inmediata debe actualizar el FOV al instante")
	assert_false(_camera_core.is_transitioning(), "No debe estar en transición si fue inmediata")

	# Transición suave a Panorámico
	_camera_core.apply_preset(FollowCameraConfig.Preset.PANORAMIC, false)
	assert_true(_camera_core.is_transitioning(), "Debe reportar transición activa")

	var cam_pos := _camera_core.snap_to_target(Vector3.ZERO)
	var stepped := _camera_core.step_camera(cam_pos, Vector3.ZERO, 0.1)

	assert_true(_camera_core.distance > 6.5, "La distancia debe empezar a crecer suavemente hacia 14.5")
	assert_true(_camera_core.fov > 28.0, "El FOV debe empezar a crecer suavemente hacia 38.0")
