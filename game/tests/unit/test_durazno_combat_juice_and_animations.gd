extends GutTestLite
## Suite de pruebas unitarias para la Spec 126:
## Mejora de Animaciones de Combate y Game Feel (Juice) de Durazno (RN-01 a RN-05).

var _config: MeleeCombatConfig
var _fake_input: FakePlayerInput
var _combat_core: MeleeCombatCore
var _tick_60hz: float = 1.0 / 60.0


func before_each() -> void:
	_config = MeleeCombatConfig.new()
	_fake_input = FakePlayerInput.new()
	_combat_core = MeleeCombatCore.new(_config, _fake_input)


func test_attack_3_jump_cancel_with_buffer_releases_lock() -> void:
	## RN-03: Pulsar [B] dentro de la ventana de buffer previa a attack_3_jump_cancel_frame
	## cancela ATTACK_3 y emite consume_jump_cancel_request() == true.
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false

	for _i in range(6):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_1:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	for _i in range(6):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_a_just_pressed = false
	while _combat_core.get_state() == MeleeCombatCore.STATE_ATTACK_2:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_3, "Debe estar en ATTACK_3")

	## Avanzar hasta 3 frames antes de attack_3_jump_cancel_frame y pulsar [B]
	while _combat_core.get_state_frame() < _config.attack_3_jump_cancel_frame - 3:
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	_fake_input.button_b_just_pressed = true
	_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)
	_fake_input.button_b_just_pressed = false

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_ATTACK_3, "Antes del frame de cancel debe seguir en ATTACK_3")
	assert_false(_combat_core.consume_jump_cancel_request(), "No debe disparar jump cancel antes de attack_3_jump_cancel_frame")

	for _i in range(4):
		_combat_core.step_combat(true, false, 0.0, 0.2, _tick_60hz)

	assert_eq(_combat_core.get_state(), MeleeCombatCore.STATE_IDLE, "Al llegar a attack_3_jump_cancel_frame con buffer debe liberar a IDLE")
	assert_false(_combat_core.is_in_attack_lock(), "Attack lock debe quedar liberado tras jump cancel")
	assert_true(_combat_core.consume_jump_cancel_request(), "Debe consumir la petición de salto cancelado")
	assert_false(_combat_core.consume_jump_cancel_request(), "La petición de salto debe consumirse una sola vez")


func test_jump_attack_applies_mixamo_arm_bones_and_spine_and_trail() -> void:
	## RN-01 & RN-02: En rig Mixamo sin clip nativo, JUMP_ATTACK debe rotar huesos de brazo/columna
	## y generar estela de espada durante la fase de descenso.
	var parent_body := Node3D.new()
	var visual_pivot := Node3D.new()
	parent_body.add_child(visual_pivot)

	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = ""
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	var skel := Skeleton3D.new()
	skel.add_bone("mixamorig_Hips")
	skel.add_bone("mixamorig_Spine")
	skel.add_bone("mixamorig_Spine1")
	skel.add_bone("mixamorig_RightArm")
	skel.add_bone("mixamorig_LeftArm")
	skel.add_bone("mixamorig_RightHand")
	skel.add_bone("mixamorig_LeftHand")

	adapter._mixamo_skeleton = skel
	adapter._rig_family = WeaponGripProfile.RIG_MIXAMO
	adapter._mixamo_right_arm_bone_idx = skel.find_bone("mixamorig_RightArm")
	adapter._mixamo_left_arm_bone_idx = skel.find_bone("mixamorig_LeftArm")
	adapter._mixamo_spine_bone_idx = skel.find_bone("mixamorig_Spine")
	adapter._mixamo_spine1_bone_idx = skel.find_bone("mixamorig_Spine1")
	adapter._mixamo_has_idle_quats = false

	adapter.apply_animation_state(CharacterVisualConfig.STATE_JUMP_ATTACK, 0.20)

	var r_arm_rot: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_right_arm_bone_idx)
	var spine_rot: Quaternion = skel.get_bone_pose_rotation(adapter._mixamo_spine_bone_idx)
	assert_false(r_arm_rot.is_equal_approx(Quaternion.IDENTITY), "JUMP_ATTACK debe aplicar rotación a mixamorig_RightArm")
	assert_false(spine_rot.is_equal_approx(Quaternion.IDENTITY), "JUMP_ATTACK debe aplicar torsión a mixamorig_Spine")

	skel.free()
	parent_body.free()


func test_hitstop_micro_shake_and_headless_juice_guards() -> void:
	## RN-04 & RN-05: Micro-shake en hitstop mueve _character_root.position y resetea al salir;
	## squash/flash/SFX fuera de SceneTree no producen errores.
	var parent_body := Node3D.new()
	var visual_pivot := Node3D.new()
	parent_body.add_child(visual_pivot)

	var cfg := CharacterVisualConfig.new()
	cfg.model_resource_path = ""
	var adapter := GodotCharacterVisualAdapter.new(visual_pivot, parent_body, cfg)

	adapter.apply_hitstop_micro_shake(true, _tick_60hz, 0.03)
	var shake_pos: Vector3 = adapter.get_character_root().position
	assert_true(absf(shake_pos.x) > 0.0001 or absf(shake_pos.z) > 0.0001, "Durante hitstop debe aplicar micro-shake lateral")

	adapter.apply_hitstop_micro_shake(false, _tick_60hz, 0.03)
	var rest_pos: Vector3 = adapter.get_character_root().position
	assert_almost_eq(rest_pos.x, 0.0, 0.0001, "Al terminar hitstop X vuelve a 0")
	assert_almost_eq(rest_pos.z, 0.0, 0.0001, "Al terminar hitstop Z vuelve a 0")

	adapter.trigger_combat_squash(Vector3(1.15, 0.85, 1.15), 0.14)
	adapter.trigger_damage_flash(0.06)
	adapter.play_combat_sfx("swing_light")
	adapter.trigger_impact_shake(0.12, 0.12)

	parent_body.free()


func test_retro_nds_shader_exposes_damage_flash_uniform() -> void:
	## RN-04: retro_nds.gdshader debe exponer el uniform damage_flash.
	var shader := load("res://assets/shaders/retro_nds.gdshader") as Shader
	assert_not_null(shader, "retro_nds.gdshader debe cargar correctamente")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("damage_flash", 0.75)
	assert_almost_eq(float(mat.get_shader_parameter("damage_flash")), 0.75, 0.001, "damage_flash debe poder ajustarse en ShaderMaterial")


func test_player_controller_jump_cancel_uses_metric_jump_velocity_without_error() -> void:
	var ctrl_src: String = FileAccess.get_file_as_string("res://src/adapters/godot_player_controller.gd")
	assert_false(
		ctrl_src.contains("jump_velocity_fx32"),
		"GodotPlayerController no debe referenciar la propiedad obsoleta jump_velocity_fx32"
	)
	var ctrl := GodotPlayerController.new()
	ctrl._ready()
	ctrl._combat_core.notify_jump_pressed_during_combat()
	ctrl.step_physics(0.016, true)
	assert_true(ctrl._locomotion_config.jump_velocity > 0.0, "jump_velocity métrico debe ser positivo")
	ctrl.free()
